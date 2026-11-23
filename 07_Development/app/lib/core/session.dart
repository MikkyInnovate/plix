import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'services/capture_draft.dart';
import 'services/document_files.dart';
import 'services/library_store.dart';
import '../data/models/models.dart';

/// Why the sign-in sheet (S05) is showing. FR-ONB-06: publish, back up,
/// report or send. Everything else works as a guest.
enum SignInReason { publish, backup, report, send }

/// The core session and state of the Plix app.
/// Reactive ChangeNotifier wired directly into GoRouter and all screens.
class AppSession extends ChangeNotifier {
  AppSession() {
    _initFromStorage();
  }

  // --- Onboarding & Identity ---
  bool _onboardingSeen = const bool.fromEnvironment('SKIP_ONBOARDING', defaultValue: false);
  bool get onboardingSeen => _onboardingSeen;

  List<String> _chosenSubjects = ['Computer Science'];
  List<String> get chosenSubjects => _chosenSubjects;

  List<String> _chosenLookingFor = [];
  List<String> get chosenLookingFor => _chosenLookingFor;

  String _chosenUniversity = 'Obafemi Awolowo University';
  String get chosenUniversity => _chosenUniversity;

  String _chosenInstitutionId = '1866e60a-bbaa-545f-b905-d0d32c651d45';
  String get chosenInstitutionId => _chosenInstitutionId;

  String _chosenFaculty = 'Faculty of Technology';
  String get chosenFaculty => _chosenFaculty;

  String _chosenFacultyId = 'b092a05d-4c74-5235-ba94-c900aaa9523e';
  String get chosenFacultyId => _chosenFacultyId;

  String _chosenDepartment = 'Computer Science';
  String get chosenDepartment => _chosenDepartment;

  String _chosenDepartmentId = '8703a63c-09a8-5a24-971b-0747a2d9d05a';
  String get chosenDepartmentId => _chosenDepartmentId;

  String _chosenLevel = 'Part 3';
  String get chosenLevel => _chosenLevel;

  bool _signedIn = false;
  bool get signedIn => _signedIn;

  bool _isAdmin = false;
  bool get isAdmin => _isAdmin;
  void setAdmin(bool val) {
    _isAdmin = val;
    notifyListeners();
  }

  String? pendingLink;

  String? _tagEmoji;
  String? get tagEmoji => _tagEmoji;

  String? _tagColour; // e.g. 'apricot', 'butter', 'coral', 'teal', 'aqua', 'cocoa', 'sky', 'iris', 'night', 'sand'
  String? get tagColour => _tagColour;

  String? _tagHandle;
  String? get tagHandle => _tagHandle;

  // --- Documents & Library ---
  List<PlixDocument> _documents = [];
  List<PlixDocument> get documents => _documents;
  int get documentCount => _documents.length;

  List<PlixFolder> _folders = [];
  List<PlixFolder> get folders => _folders;

  /// A scan or import waiting for the Save sheet (S20/S22 → S21).
  CaptureDraft? pendingCapture;

  /// Documents and folders live on the phone (FR-DOC-06, local-first).
  void _persistLibrary() => LibraryStore.save(_documents, _folders);

  List<PlixResource> _savedResources = [];
  List<PlixResource> get savedResources => _savedResources;

  List<PlixResource> _downloadedResources = [];
  List<PlixResource> get downloadedResources => _downloadedResources;

  List<PlixSharedItem> _sharedItems = [];
  List<PlixSharedItem> get sharedItems => _sharedItems;

  int _libraryBadge = 0;
  int get libraryBadge => _libraryBadge;

  bool _hasStatusChange = false;
  bool get hasStatusChange => _hasStatusChange;

  int _points = 0;
  int get points => _points;
  void addPoints(int delta) {
    _points += delta;
    notifyListeners();
  }

  int _helpedCount = 0;
  int get helpedCount => _helpedCount;
  void incrementHelped() {
    _helpedCount++;
    notifyListeners();
  }

  List<Map<String, dynamic>> _earnedIcons = [];
  List<Map<String, dynamic>> get earnedIcons => _earnedIcons;

  PlixProfile get userProfile => PlixProfile(
        handle: _tagHandle ?? '@student',
        emoji: _tagEmoji ?? '🦒',
        colorId: _tagColour ?? 'apricot',
        university: _chosenUniversity.isNotEmpty ? _chosenUniversity : 'Obafemi Awolowo University',
        points: _points,
        helpedCount: _helpedCount,
        downloadsCount: _downloadedResources.length,
        subjects: _chosenSubjects,
      );

  Future<void> _initFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _onboardingSeen = prefs.getBool('onboarding_seen') ?? const bool.fromEnvironment('SKIP_ONBOARDING', defaultValue: false);
      _chosenSubjects = prefs.getStringList('chosen_subjects') ?? ['Computer Science'];
      _chosenLookingFor = prefs.getStringList('chosen_looking_for') ?? ['Lecture notes', 'Past questions'];
      _chosenUniversity = prefs.getString('chosen_university') ?? 'Obafemi Awolowo University';
      _chosenInstitutionId = prefs.getString('chosen_institution_id') ?? '1866e60a-bbaa-545f-b905-d0d32c651d45';
      _chosenFaculty = prefs.getString('chosen_faculty') ?? 'Faculty of Technology';
      _chosenFacultyId = prefs.getString('chosen_faculty_id') ?? 'b092a05d-4c74-5235-ba94-c900aaa9523e';
      _chosenDepartment = prefs.getString('chosen_department') ?? 'Computer Science';
      _chosenDepartmentId = prefs.getString('chosen_department_id') ?? '8703a63c-09a8-5a24-971b-0747a2d9d05a';
      _chosenLevel = prefs.getString('chosen_level') ?? 'Part 3';
      _signedIn = prefs.getBool('signed_in') ?? false; // Default to signed-out / guest for S60
      _tagEmoji = prefs.getString('tag_emoji') ?? '🐝';
      _tagColour = prefs.getString('tag_colour') ?? 'coral';
      _tagHandle = prefs.getString('tag_handle') ?? '@davidsokeye';

      // The person's own documents and folders come back from the phone.
      final (docs, folders) = await LibraryStore.load();
      _documents = docs;
      _folders = folders;
      _savedResources = [];
      _downloadedResources = [];
      _sharedItems = [];
      _earnedIcons = [];

      // Listen to live Supabase Auth state changes (OAuth callbacks, token refreshes, sign in / sign out)
      try {
        SupabaseConfig.client.auth.onAuthStateChange.listen((data) async {
          final AuthChangeEvent event = data.event;
          final Session? sbSession = data.session;
          if (sbSession != null) {
            _signedIn = true;
            try {
              final user = sbSession.user;
              final profile = await SupabaseConfig.client
                  .from('profiles')
                  .select()
                  .eq('id', user.id)
                  .maybeSingle();
              if (profile != null && profile['handle'] != null) {
                final raw = profile['handle'] as String;
                _tagHandle = raw.startsWith('@') ? raw : '@$raw';
                _tagEmoji = profile['emoji'] ?? _tagEmoji;
                _tagColour = profile['avatar_colour'] ?? _tagColour;
                final uni = profile['university'] as String?;
                if (uni != null && uni.isNotEmpty && uni != 'UNN') {
                  _chosenUniversity = uni;
                }
                final lvl = profile['level'] as String?;
                if (lvl != null && lvl.isNotEmpty) {
                  _chosenLevel = lvl;
                }
              } else if (user.userMetadata != null && user.userMetadata!['handle'] != null) {
                final raw = user.userMetadata!['handle'] as String;
                _tagHandle = raw.startsWith('@') ? raw : '@$raw';
                _tagEmoji = user.userMetadata!['emoji'] ?? _tagEmoji;
                _tagColour = user.userMetadata!['avatar_colour'] ?? _tagColour;
              }
            } catch (_) {
              try {
                final user = sbSession.user;
                if (user.userMetadata != null && user.userMetadata!['handle'] != null) {
                  final raw = user.userMetadata!['handle'] as String;
                  _tagHandle = raw.startsWith('@') ? raw : '@$raw';
                  _tagEmoji = user.userMetadata!['emoji'] ?? _tagEmoji;
                  _tagColour = user.userMetadata!['avatar_colour'] ?? _tagColour;
                }
              } catch (_) {}
            }
            notifyListeners();
          } else if (event == AuthChangeEvent.signedOut) {
            _signedIn = false;
            notifyListeners();
          }
        });
      } catch (_) {}

      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading preferences: $e');
      }
    }
  }

  void setChosenSubjects(List<String> list) async {
    _chosenSubjects = List.from(list);
    if (list.isNotEmpty) {
      _chosenDepartment = list.first;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('chosen_subjects', _chosenSubjects);
    if (list.isNotEmpty) {
      await prefs.setString('chosen_department', _chosenDepartment);
    }
    notifyListeners();
  }

  void setChosenLookingFor(List<String> list) {
    _chosenLookingFor = List.from(list);
    notifyListeners();
  }

  void setChosenUniversity(String uni, {String? institutionId}) async {
    _chosenUniversity = uni;
    if (institutionId != null) _chosenInstitutionId = institutionId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chosen_university', uni);
    if (institutionId != null) await prefs.setString('chosen_institution_id', institutionId);
    notifyListeners();
  }

  void setChosenFaculty(String faculty, {String? facultyId}) async {
    _chosenFaculty = faculty;
    if (facultyId != null) _chosenFacultyId = facultyId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chosen_faculty', faculty);
    if (facultyId != null) await prefs.setString('chosen_faculty_id', facultyId);
    notifyListeners();
  }

  void setChosenDepartment(String department, {String? departmentId}) async {
    _chosenDepartment = department;
    if (departmentId != null) _chosenDepartmentId = departmentId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chosen_department', department);
    if (departmentId != null) await prefs.setString('chosen_department_id', departmentId);
    notifyListeners();
  }

  void setAcademicSelection({
    required String university,
    required String institutionId,
    required String faculty,
    required String facultyId,
    required String department,
    required String departmentId,
    required String level,
  }) async {
    _chosenUniversity = university;
    _chosenInstitutionId = institutionId;
    _chosenFaculty = faculty;
    _chosenFacultyId = facultyId;
    _chosenDepartment = department;
    _chosenDepartmentId = departmentId;
    _chosenLevel = level;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chosen_university', university);
    await prefs.setString('chosen_institution_id', institutionId);
    await prefs.setString('chosen_faculty', faculty);
    await prefs.setString('chosen_faculty_id', facultyId);
    await prefs.setString('chosen_department', department);
    await prefs.setString('chosen_department_id', departmentId);
    await prefs.setString('chosen_level', level);
    notifyListeners();
  }

  void setChosenLevel(String lvl) async {
    _chosenLevel = lvl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chosen_level', lvl);
    notifyListeners();
  }

  void completeOnboarding({
    required List<String> subjects,
    required List<String> lookingFor,
    required String university,
  }) async {
    _onboardingSeen = true;
    _chosenSubjects = subjects;
    _chosenLookingFor = lookingFor;
    _chosenUniversity = university;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    await prefs.setStringList('chosen_subjects', subjects);
    await prefs.setStringList('chosen_looking_for', lookingFor);
    await prefs.setString('chosen_university', university);

    notifyListeners();
  }

  void setTag({
    required String emoji,
    required String colour,
    required String handle,
  }) async {
    _tagEmoji = emoji;
    _tagColour = colour;
    _tagHandle = handle.startsWith('@') ? handle : '@$handle';
    _signedIn = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('signed_in', true);
    await prefs.setString('tag_emoji', emoji);
    await prefs.setString('tag_colour', colour);
    await prefs.setString('tag_handle', _tagHandle!);

    notifyListeners();
  }

  void signOut() async {
    _signedIn = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('signed_in', false);
    try {
      await SupabaseConfig.client.auth.signOut();
    } catch (_) {}
    notifyListeners();
  }

  void addDocument(PlixDocument doc) {
    _documents.insert(0, doc);
    _persistLibrary();
    notifyListeners();
  }

  /// Replaces a document after its PDF changed (pages added, S21).
  void updateDocument(PlixDocument doc) {
    final index = _documents.indexWhere((d) => d.id == doc.id);
    if (index == -1) return;
    _documents[index] = doc;
    // Most recently edited first, so S21 preselects it next time (AC-DOC-02).
    _documents.insert(0, _documents.removeAt(index));
    _persistLibrary();
    notifyListeners();
  }

  void addPagesToDocument(String docId, int newPageCount) {
    final index = _documents.indexWhere((d) => d.id == docId);
    if (index != -1) {
      final doc = _documents[index];
      final newSessions = [
        ClassSession(date: DateTime.now(), pageCount: newPageCount),
        ...doc.sessions,
      ];
      final updated = doc.copyWith(
        pages: doc.pages + newPageCount,
        mb: double.parse((doc.mb + (newPageCount * 0.18)).toStringAsFixed(1)),
        updatedAt: DateTime.now(),
        sessions: newSessions,
      );
      _documents[index] = updated;
      notifyListeners();
    }
  }

  void renameDocument(String docId, String newTitle) {
    final index = _documents.indexWhere((d) => d.id == docId);
    if (index != -1) {
      _documents[index] = _documents[index].copyWith(title: newTitle);
      _persistLibrary();
      notifyListeners();
    }
  }

  void moveDocumentToFolder(String docId, String? folderName) {
    final index = _documents.indexWhere((d) => d.id == docId);
    if (index != -1) {
      _documents[index] = _documents[index].copyWith(folder: folderName);
      _persistLibrary();
      notifyListeners();
    }
  }

  void deleteDocument(String docId) {
    final removed = _documents.where((d) => d.id == docId).toList();
    _documents.removeWhere((d) => d.id == docId);
    if (removed.any(LibraryStore.isOwn)) DocumentFiles.deleteDoc(docId);
    _persistLibrary();
    notifyListeners();
  }

  /// After publish_resource: 'live' or 'review' (FR-PUB-08 shows the status).
  void publishDocument(
    String docId, {
    required String type,
    required String courseCode,
    String status = 'live',
    String? resourceId,
  }) {
    final index = _documents.indexWhere((d) => d.id == docId);
    if (index != -1) {
      _documents[index] = _documents[index].copyWith(
        status: status,
        courseCode: courseCode.isNotEmpty ? courseCode : null,
      );
      _hasStatusChange = true;
      _persistLibrary();
      notifyListeners();
    }
  }

  void toggleSaveResource(PlixResource res) {
    final index = _savedResources.indexWhere((r) => r.id == res.id);
    if (index != -1) {
      _savedResources.removeAt(index);
    } else {
      _savedResources.insert(0, res.copyWith(isSaved: true));
    }
    notifyListeners();
  }

  void toggleDownloadResource(PlixResource res, {String? localPath}) {
    final index = _downloadedResources.indexWhere((r) => r.id == res.id);
    if (index != -1) {
      _downloadedResources.removeAt(index);
      _documents.removeWhere((d) => d.id == res.id);
    } else {
      _downloadedResources.insert(0, res.copyWith(isDownloaded: true));
      final rawCourse = res.courseCode.isNotEmpty
          ? res.courseCode.trim()
          : (RegExp(r'\b([A-Z]{3}\s*\d{3})\b', caseSensitive: false).firstMatch(res.title)?.group(1) ?? '');
      final course = rawCourse.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
      if (!_documents.any((d) => d.id == res.id)) {
        _documents.add(
          PlixDocument(
            id: res.id,
            title: res.title,
            pages: res.pages,
            mb: res.mb,
            updatedAt: DateTime.now(),
            status: 'private',
            subject: res.subject,
            courseCode: course,
            folder: course.isNotEmpty ? course : null,
            pageImages: localPath != null ? [localPath] : const [],
            sessions: [
              ClassSession(date: DateTime.now(), pageCount: res.pages),
            ],
          ),
        );
      }
    }
    notifyListeners();
  }

  void addFolder(String name) {
    final id = name.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    _folders.add(PlixFolder(id: id, name: name, count: 0));
    _persistLibrary();
    notifyListeners();
  }

  void renameFolder(String folderId, String newName) {
    final idx = _folders.indexWhere((f) => f.id == folderId || f.name == folderId);
    if (idx != -1) {
      final oldName = _folders[idx].name;
      _folders[idx] = _folders[idx].copyWith(name: newName);
      for (int i = 0; i < _documents.length; i++) {
        if (_documents[i].folder == oldName) {
          _documents[i] = _documents[i].copyWith(folder: newName);
        }
      }
      _persistLibrary();
      notifyListeners();
    }
  }

  void deleteFolder(String folderName) {
    _folders.removeWhere((f) => f.id == folderName || f.name == folderName);
    // Move any documents in this folder back to root
    for (int i = 0; i < _documents.length; i++) {
      if (_documents[i].folder == folderName) {
        _documents[i] = _documents[i].copyWith(folder: null);
      }
    }
    _persistLibrary();
    notifyListeners();
  }

  void markBadgeRead() {
    _libraryBadge = 0;
    notifyListeners();
  }

  void update(void Function(AppSession s) change) {
    change(this);
    notifyListeners();
  }
}
