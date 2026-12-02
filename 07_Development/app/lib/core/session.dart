import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'services/activity_log.dart';
import 'services/capture_draft.dart';
import 'services/doc_history.dart';
import 'services/document_files.dart';
import 'services/library_store.dart';
import 'services/publish_fingerprint.dart';
import 'services/push_service.dart';
import 'services/send_service.dart';
import 'services/trash.dart';
import '../data/models/models.dart';

/// Why the sign-in sheet (S05) is showing. FR-ONB-06: publish, back up,
/// report or send. Everything else works as a guest.
enum SignInReason { publish, backup, report, send }

/// The core session and state of the Plix app.
/// Reactive ChangeNotifier wired directly into GoRouter and all screens.
class AppSession extends ChangeNotifier {
  AppSession() {
    ready = _initFromStorage();
  }

  /// Done when the phone's own answers, sign-in and documents are loaded. Awaited before runApp, so the first route is
  /// decided once, on the real state. Nothing in it waits for the network.
  late final Future<void> ready;

  // --- Appearance (S62) ---
  /// Its own notifier, so a theme change rebuilds MaterialApp and other session
  /// changes don't.
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.system);

  /// Awaited before runApp, so the first frame already has the saved theme.
  Future<void> loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      themeMode.value = ThemeMode.values.asNameMap()[prefs.getString('theme_mode')] ?? ThemeMode.system;
    } catch (_) {}
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.name);
  }

  // --- Onboarding & Identity ---
  bool _onboardingSeen = const bool.fromEnvironment('SKIP_ONBOARDING', defaultValue: false);
  bool get onboardingSeen => _onboardingSeen;

  /// The question a first run had reached (a screen ID, S01b to S08), or null outside a first run.
  String? _onboardingStep;
  String? get onboardingStep => _onboardingStep;

  /// S07 plays once, ever.
  bool _welcomeSeen = false;
  bool get welcomeSeen => _welcomeSeen;

  /// True when this install holds answers from before the first run was wired (or an edit in Me).
  bool _hasSavedAnswers = false;

  /// A new student: no sign-in, no documents, and nothing answered before. Quitting half way leaves a step behind, so the
  /// saved answers of an unfinished first run don't count as finished.
  bool get needsOnboarding {
    if (_onboardingSeen || _signedIn || _documents.isNotEmpty) return false;
    return _onboardingStep != null || !_hasSavedAnswers;
  }

  /// Test builds only (Settings → Replay onboarding): walk the first run again without losing documents or sign-in.
  Future<void> replayOnboarding() async {
    _onboardingSeen = false;
    _welcomeSeen = false;
    _onboardingStep = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('onboarding_seen');
    await prefs.remove('welcome_seen');
    await prefs.remove('onboarding_step');
    notifyListeners();
  }

  Future<void> setOnboardingStep(String step) async {
    if (_onboardingSeen || _onboardingStep == step) return;
    _onboardingStep = step;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('onboarding_step', step);
  }

  /// The end of the questions, from Continue or Skip: only the flag. Each question saved its own answer.
  Future<void> finishOnboarding() async {
    _onboardingSeen = true;
    _onboardingStep = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    await prefs.remove('onboarding_step');
  }

  /// The Peek moment plays once, on the first publish that is really live.
  bool _peekMomentSeen = false;
  bool get peekMomentSeen => _peekMomentSeen;

  Future<void> setPeekMomentSeen() async {
    _peekMomentSeen = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('peek_moment_seen', true);
  }

  Future<void> setWelcomeSeen() async {
    _welcomeSeen = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('welcome_seen', true);
  }

  List<String> _chosenSubjects = [];
  List<String> get chosenSubjects => _chosenSubjects;

  List<String> _chosenLookingFor = [];
  List<String> get chosenLookingFor => _chosenLookingFor;

  String _chosenUniversity = '';
  String get chosenUniversity => _chosenUniversity;

  String _chosenInstitutionId = '';
  String get chosenInstitutionId => _chosenInstitutionId;

  String _chosenFaculty = '';
  String get chosenFaculty => _chosenFaculty;

  String _chosenFacultyId = '';
  String get chosenFacultyId => _chosenFacultyId;

  String _chosenDepartment = '';
  String get chosenDepartment => _chosenDepartment;

  String _chosenDepartmentId = '';
  String get chosenDepartmentId => _chosenDepartmentId;

  String _chosenLevel = '';
  String get chosenLevel => _chosenLevel;

  /// '' = both semesters, '1' first, '2' second (Mikky, 2026-11-30).
  String _chosenSemester = '';
  String get chosenSemester => _chosenSemester;

  void setChosenSemester(String sem) async {
    _chosenSemester = sem;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chosen_semester', sem);
    notifyListeners();
  }

  bool _signedIn = false;
  bool get signedIn => _signedIn;

  bool _isAdmin = false;
  bool get isAdmin => _isAdmin;
  void setAdmin(bool val) {
    _isAdmin = val;
    notifyListeners();
  }

  String? pendingLink;

  /// A link that arrived before the app could show it; asked for once.
  String? takePendingLink() {
    final link = pendingLink;
    pendingLink = null;
    return link;
  }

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

  /// Set with [pendingCapture] when it came from a Google Drive link, so Activity can say so.
  bool pendingCaptureFromDrive = false;

  // --- Recently deleted (soft delete, 30 days) ---
  List<TrashItem> _trash = [];

  /// Newest first.
  List<TrashItem> get trash => _trash;

  /// Documents and folders live on the phone (FR-DOC-06, local-first).
  void _persistLibrary() => LibraryStore.save(_documents, _folders);

  /// How S10 orders the shelf: 'updated', 'name', 'size' or 'custom' (the stored order of [documents]).
  String _librarySort = 'updated';
  String get librarySort => _librarySort;

  void setLibrarySort(String sort) {
    if (sort == _librarySort) return;
    _librarySort = sort;
    SharedPreferences.getInstance().then((p) => p.setString('library_sort', sort)).ignore();
    notifyListeners();
  }

  /// The person's own shelf order (S10 Arrange): [ids] first, in that order; anything not named keeps its place after.
  void setDocumentOrder(List<String> ids) {
    final rank = {for (final (i, id) in ids.indexed) id: i};
    final named = _documents.where((d) => rank.containsKey(d.id)).toList()..sort((a, b) => rank[a.id]!.compareTo(rank[b.id]!));
    _documents = [...named, ..._documents.where((d) => !rank.containsKey(d.id))];
    _persistLibrary();
    if (_librarySort != 'custom') return setLibrarySort('custom');
    notifyListeners();
  }

  /// FR-PUB-06: what each published document was published as (resource, S40 answers, file fingerprint).
  Map<String, PublishRecord> _publishRecords = {};
  PublishRecord? publishRecord(String docId) => _publishRecords[docId];

  void _savePublishRecords() => SharedPreferences.getInstance()
      .then((p) => p.setString(PublishFingerprint.prefsKey, PublishRecord.encodeAll(_publishRecords)))
      .ignore();

  /// "Not now" on the update prompt, or the last hash worked out for the file (no rebuild for the latter).
  void updatePublishRecord(String docId, PublishRecord record, {bool notify = true}) {
    if (!_publishRecords.containsKey(docId)) return;
    _publishRecords[docId] = record;
    _savePublishRecords();
    if (notify) notifyListeners();
  }

  List<PlixResource> _savedResources = [];
  List<PlixResource> get savedResources => _savedResources;

  List<PlixResource> _downloadedResources = [];
  List<PlixResource> get downloadedResources => _downloadedResources;

  List<PlixSharedItem> _sharedItems = [];
  List<PlixSharedItem> get sharedItems => _sharedItems;

  /// Send to a handle (sends live patch 2026-12-01): requests and delivered items addressed to me, read from `sends`
  /// under RLS (the recipient only). S10 Shared, S16 and S17 read [sharedItems]; this fills it.
  Future<void> refreshShared() async {
    if (!_signedIn) return;
    try {
      final rows = await const SendService().inbox();
      _sharedItems = [for (final r in rows) r.toItem()];
      for (final i in _sharedItems) {
        // Each send once, at the time it arrived (Activity, "Received"). Requests are asks, not files.
        if (i.isRequest || ActivityLog.has(ActivityKind.received, i.id)) continue;
        ActivityLog.add(ActivityKind.received, '${i.sender.handle} sent you ${i.title}', target: i.id, route: '/library?tab=shared', at: i.date);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('refreshShared: ${e.runtimeType}');
    }
  }

  /// Takes an answered request (declined, blocked) or an unavailable item out of the list straight away.
  void dropSharedItem(String id) {
    _sharedItems = [for (final i in _sharedItems) if (i.id != id) i];
    notifyListeners();
  }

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
        university: _chosenUniversity,
        points: _points,
        helpedCount: _helpedCount,
        downloadsCount: _downloadedResources.length,
        subjects: _chosenSubjects,
      );

  Future<void> _initFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _onboardingSeen = prefs.getBool('onboarding_seen') ?? const bool.fromEnvironment('SKIP_ONBOARDING', defaultValue: false);
      _onboardingStep = prefs.getString('onboarding_step');
      _welcomeSeen = prefs.getBool('welcome_seen') ?? false;
      _peekMomentSeen = prefs.getBool('peek_moment_seen') ?? false;
      _librarySort = prefs.getString('library_sort') ?? 'updated';
      _publishRecords = PublishRecord.decodeAll(prefs.getString(PublishFingerprint.prefsKey));
      _hasSavedAnswers = const ['chosen_subjects', 'chosen_looking_for', 'chosen_university', 'chosen_department', 'chosen_level', 'tag_handle']
          .any(prefs.containsKey);
      _chosenSubjects = prefs.getStringList('chosen_subjects') ?? [];
      _chosenLookingFor = prefs.getStringList('chosen_looking_for') ?? ['Lecture notes', 'Past questions'];
      _chosenUniversity = prefs.getString('chosen_university') ?? '';
      _chosenInstitutionId = prefs.getString('chosen_institution_id') ?? '';
      _chosenFaculty = prefs.getString('chosen_faculty') ?? '';
      _chosenFacultyId = prefs.getString('chosen_faculty_id') ?? '';
      _chosenDepartment = prefs.getString('chosen_department') ?? '';
      _chosenDepartmentId = prefs.getString('chosen_department_id') ?? '';
      _chosenLevel = prefs.getString('chosen_level') ?? '';
      _chosenSemester = prefs.getString('chosen_semester') ?? '';
      _signedIn = prefs.getBool('signed_in') ?? false; // Default to signed-out / guest for S60
      // a live Supabase session counts even if the flag was never saved (a sheet that closed mid sign-in)
      try {
        if (SupabaseConfig.client.auth.currentSession != null) _signedIn = true;
      } catch (_) {}
      _tagEmoji = prefs.getString('tag_emoji') ?? '🐝';
      _tagColour = prefs.getString('tag_colour') ?? 'coral';
      _tagHandle = prefs.getString('tag_handle') ?? '@davidsokeye';

      // The person's own documents and folders come back from the phone.
      final (docs, folders) = await LibraryStore.load();
      _documents = docs;
      _folders = folders;
      unawaited(_initTrashAndLog());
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
            SharedPreferences.getInstance().then((p) => p.setBool('signed_in', true));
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
                // Server-kept score (points live patch 2026-12-01): written only by svc_record_open / the ledger.
                _points = (profile['points'] as num?)?.toInt() ?? _points;
                _helpedCount = (profile['helped_count'] as num?)?.toInt() ?? _helpedCount;
                unawaited(_noteScore(_points, _helpedCount));
                final uni = profile['university'] as String?;
                if (uni != null && uni.isNotEmpty && uni != 'UNN') {
                  // A different school from the server: the saved id (and the department ids that belong to it) must change
                  // with the name, or courses load from the old school (Mikky, 2026-12-01: name OAU, id still AFUSTA).
                  if (uni != _chosenUniversity) {
                    _chosenUniversity = uni;
                    _chosenInstitutionId = '';
                    _chosenFacultyId = '';
                    _chosenDepartmentId = '';
                    repairInstitutionId();
                  }
                } else if (_chosenUniversity.isNotEmpty) {
                  // the phone knows the school but the profile doesn't (or has the old 'UNN' default): Top shows the
                  // profile's school, so send the phone's (Mikky, 2026-12-01: Top said UNN, they're at OAU)
                  _syncProfileUniversity();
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
            if (event == AuthChangeEvent.signedIn) {
              ActivityLog.add(ActivityKind.signedIn, 'Signed in${_tagHandle == null ? '' : ' as $_tagHandle'}', route: '/me', dedupeWithin: const Duration(minutes: 5), target: 'auth');
            }
            notifyListeners();
            if (event == AuthChangeEvent.initialSession || event == AuthChangeEvent.signedIn) {
              unawaited(refreshShared());
              // Returning members who already have a Tag get prompted once on a fresh install
              // (iOS shows the OS prompt only when status is notDetermined; never at guest launch).
              // New members without a Tag yet are prompted right after Tag creation in S06.
              if (_tagHandle != null && _tagHandle!.isNotEmpty) {
                unawaited(PushService.requestAndRegister());
              } else {
                unawaited(PushService.syncTokenIfAuthorized());
              }
            }
          } else if (event == AuthChangeEvent.signedOut) {
            _signedIn = false;
            _sharedItems = [];
            SharedPreferences.getInstance().then((p) => p.setBool('signed_in', false));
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

  /// Activity and Recently deleted, after the Library: the log is read, items deleted over 30 days ago are erased.
  Future<void> _initTrashAndLog() async {
    await ActivityLog.load();
    try {
      final gone = await Trash.purge();
      final listed = await Trash.list();
      final known = {for (final t in _trash) t.doc.id};
      _trash = [..._trash, ...listed.where((t) => !known.contains(t.doc.id) && !gone.contains(t.doc.id))]
        ..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
      notifyListeners();
    } catch (e) {
      debugPrint('trash init: $e');
    }
  }

  /// Server-kept score went up since this phone last looked: one line each in Activity. The first look only remembers.
  Future<void> _noteScore(int points, int helped) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final seenHelped = prefs.getInt('activity_seen_helped');
      final seenPoints = prefs.getInt('activity_seen_points');
      if (seenHelped != null && helped > seenHelped) {
        final n = helped - seenHelped;
        ActivityLog.add(
          ActivityKind.helped,
          n == 1 ? 'Your notes helped someone (+1 helped)' : 'Your notes helped $n more students (+$n helped)',
          route: '/me',
        );
      }
      if (seenPoints != null && points > seenPoints) {
        final n = points - seenPoints;
        ActivityLog.add(ActivityKind.points, 'You earned ${n == 1 ? '1 point' : '$n points'}', route: '/leaderboard');
      }
      await prefs.setInt('activity_seen_helped', helped);
      await prefs.setInt('activity_seen_points', points);
    } catch (_) {}
  }

  void setChosenSubjects(List<String> list) async {
    _chosenSubjects = List.from(list);
    final prefs = await SharedPreferences.getInstance();
    if (list.isNotEmpty && list.first != _chosenDepartment) {
      // A new course name: the old department id belongs to the old course, so drop it (it is looked up again).
      _chosenDepartment = list.first;
      _chosenDepartmentId = '';
      await prefs.setString('chosen_department', _chosenDepartment);
      await prefs.remove('chosen_department_id');
    }
    await prefs.setStringList('chosen_subjects', _chosenSubjects);
    notifyListeners();
  }

  void setChosenLookingFor(List<String> list) async {
    _chosenLookingFor = List.from(list);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('chosen_looking_for', _chosenLookingFor);
    notifyListeners();
  }

  /// Keeps the signed-in profile's school (shown on Top and to people you send to) the same as the phone's choice.
  /// The school id must always match the school name. Called at start: if the saved id is missing or belongs to a
  /// different school than the name, look the id up by name (and drop department ids from the old school).
  Future<void> repairInstitutionId() async {
    final name = _chosenUniversity.trim();
    if (name.isEmpty) return;
    try {
      final db = Supabase.instance.client;
      if (_chosenInstitutionId.isNotEmpty) {
        final row = await db.from('institutions').select('name').eq('id', _chosenInstitutionId).maybeSingle();
        if (row != null && (row['name'] as String?)?.trim() == name) return; // id and name agree
      }
      final hit = await db.from('institutions').select('id').eq('name', name).limit(1).maybeSingle();
      final id = (hit?['id'] as String?) ?? '';
      if (id.isEmpty || id == _chosenInstitutionId) return;
      _chosenInstitutionId = id;
      _chosenFacultyId = '';
      _chosenDepartmentId = '';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('chosen_institution_id', id);
      await prefs.remove('chosen_faculty_id');
      await prefs.remove('chosen_department_id');
      notifyListeners();
    } catch (e) {
      debugPrint('repair institution id: $e');
    }
  }

  Future<void> _syncProfileUniversity() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || _chosenUniversity.isEmpty) return;
    try {
      await Supabase.instance.client.from('profiles').update({'university': _chosenUniversity}).eq('id', user.id);
    } catch (e) {
      debugPrint('profile university sync: $e');
    }
  }

  void setChosenUniversity(String uni, {String? institutionId}) async {
    final changed = (institutionId ?? '') != _chosenInstitutionId;
    _chosenUniversity = uni;
    _syncProfileUniversity();
    _chosenInstitutionId = institutionId ?? ''; // "Not listed" has no id: never keep the old school's
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chosen_university', uni);
    if (institutionId != null) {
      await prefs.setString('chosen_institution_id', institutionId);
    } else {
      await prefs.remove('chosen_institution_id');
    }
    if (changed) {
      // Department ids belong to one school; the course name stays and is looked up at the new one.
      _chosenFacultyId = '';
      _chosenDepartmentId = '';
      await prefs.remove('chosen_faculty_id');
      await prefs.remove('chosen_department_id');
    }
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
      await PushService.unregisterDevice();
    } catch (_) {}
    try {
      await SupabaseConfig.client.auth.signOut();
    } catch (_) {}
    notifyListeners();
  }

  /// S63 · FR-ONB-09. Deletes the account on the server (delete_account Edge Function), then clears the Tag and signs
  /// out so the app carries on as a guest (AC-ONB-09b). Returns false if the server didn't confirm; nothing local changes then.
  Future<bool> deleteAccount({required bool keepPublic}) async {
    try {
      final res = await SupabaseConfig.client.functions.invoke('delete_account', body: {
        'public_resources': keepPublic ? 'keep' : 'remove',
        'confirm': 'DELETE',
      });
      final data = res.data;
      if (data is! Map || data['ok'] != true) return false;
    } catch (e) {
      debugPrint('delete_account failed: ${e.runtimeType}');
      return false;
    }
    _tagEmoji = null;
    _tagColour = null;
    _tagHandle = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('tag_emoji');
    await prefs.remove('tag_colour');
    await prefs.remove('tag_handle');
    signOut();
    return true;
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
    // Most recently edited first, so S21 preselects it next time (AC-DOC-02); never over the person's own order.
    if (_librarySort != 'custom') _documents.insert(0, _documents.removeAt(index));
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
      final before = _documents[index];
      if (before.title == newTitle) return;
      _documents[index] = before.copyWith(title: newTitle);
      _persistLibrary();
      notifyListeners();
      void log(String? entryId) => ActivityLog.add(ActivityKind.renamed, 'Renamed ${before.title} to $newTitle',
          target: docId, route: '/library/doc/$docId', undo: entryId == null ? null : ActivityUndo.history(docId, entryId));
      if (!LibraryStore.isOwn(before)) return log(null);
      // The old name is kept as a version (History), so the rename can be undone.
      DocHistory.snapshot(docId, HistoryNote(action: 'rename', label: 'Renamed from ${before.title}', before: before), files: false)
          .then((e) => log(e.id), onError: (Object _) => log(null));
    }
  }

  /// A version from History was written back into [docId]'s files ([HistoryEntry.applyTo] says what changes).
  void applyVersion(String docId, HistoryEntry version, {int bytes = 0}) {
    final index = _documents.indexWhere((d) => d.id == docId);
    if (index == -1) return;
    var doc = version.applyTo(_documents[index]);
    if (bytes > 0) doc = doc.copyWith(mb: double.parse((bytes / 1000000).toStringAsFixed(2)));
    _documents[index] = doc;
    _persistLibrary();
    notifyListeners();
  }

  void moveDocumentToFolder(String docId, String? folderName) {
    final index = _documents.indexWhere((d) => d.id == docId);
    if (index != -1) {
      _documents[index] = _documents[index].copyWith(folder: folderName);
      _persistLibrary();
      notifyListeners();
    }
  }

  /// Deleting one of the student's own documents moves it to Recently deleted for 30 days (its files, history and
  /// metadata, its place in the Library and its publish record). [permanent] erases at once: only for a document the
  /// student just made and took back with Undo (S21's T1). A published version stays public either way.
  void deleteDocument(String docId, {bool permanent = false}) {
    final at = _documents.indexWhere((d) => d.id == docId);
    if (at == -1) return;
    final doc = _documents.removeAt(at);
    final record = _publishRecords.remove(docId);
    if (record != null) _savePublishRecords();
    if (LibraryStore.isOwn(doc)) {
      if (permanent) {
        DocumentFiles.deleteDoc(docId).catchError((Object e) => debugPrint('delete document files: $e'));
      } else {
        final item = TrashItem(
          doc: doc,
          deletedAt: DateTime.now(),
          position: at,
          publishRecord: record == null ? null : PublishRecord.encodeAll({docId: record}),
        );
        _trash = [item, ..._trash.where((t) => t.doc.id != docId)];
        Trash.moveIn(item).catchError((Object e) => debugPrint('move to Recently deleted: $e'));
        ActivityLog.add(ActivityKind.deletedDoc, 'Deleted ${doc.title}', target: docId, route: '/me/activity/deleted', undo: ActivityUndo.trash(docId));
      }
    }
    _persistLibrary();
    notifyListeners();
  }

  /// Recently deleted → Restore: the same document (id, metadata, publish record) back where it stood. False when it
  /// couldn't come back (already erased, or its files are missing).
  Future<bool> restoreFromTrash(String docId) async {
    try {
      final item = await Trash.restore(docId);
      if (item == null) {
        _trash = [for (final t in _trash) if (t.doc.id != docId) t];
        notifyListeners();
        return false;
      }
      _trash = [for (final t in _trash) if (t.doc.id != docId) t];
      if (!_documents.any((d) => d.id == docId)) {
        _documents.insert(item.position.clamp(0, _documents.length), item.doc);
      }
      final record = PublishRecord.decodeAll(item.publishRecord)[docId];
      if (record != null) {
        _publishRecords[docId] = record;
        _savePublishRecords();
      }
      _persistLibrary();
      ActivityLog.markUndoneWhere((u) => u.kind == 'trash' && u.docId == docId);
      ActivityLog.add(ActivityKind.restored, 'Restored ${item.doc.title}', target: docId, route: '/library/doc/$docId');
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('restore from Recently deleted: $e');
      return false;
    }
  }

  /// Recently deleted → Delete now: gone for good.
  Future<void> eraseFromTrash(String docId) async {
    final item = _trash.where((t) => t.doc.id == docId).firstOrNull;
    _trash = [for (final t in _trash) if (t.doc.id != docId) t];
    notifyListeners();
    await Trash.erase(docId);
    if (item != null) ActivityLog.add(ActivityKind.erasedDoc, 'Deleted ${item.doc.title} for good', target: docId);
  }

  /// After publish_resource: 'live' or 'review' (FR-PUB-08 shows the status). [record] (FR-PUB-06) keeps the resource
  /// and the file's fingerprint, so a later change can offer "Update the published version"; a new one clears "Not now".
  void publishDocument(
    String docId, {
    required String type,
    required String courseCode,
    String status = 'live',
    String? resourceId,
    PublishRecord? record,
  }) {
    final index = _documents.indexWhere((d) => d.id == docId);
    if (index != -1) {
      final title = _documents[index].title;
      final again = _publishRecords.containsKey(docId);
      ActivityLog.add(
        again ? ActivityKind.updatedPublished : ActivityKind.published,
        again ? 'Updated the published $title' : (status == 'review' ? 'Sent $title for review' : 'Published $title'),
        target: docId,
        route: resourceId == null ? '/library/doc/$docId' : '/explore/r/$resourceId',
      );
      if (record != null) {
        _publishRecords[docId] = record;
        _savePublishRecords();
      }
      _documents[index] = _documents[index].copyWith(
        status: status,
        courseCode: courseCode.isNotEmpty ? courseCode : null,
      );
      _hasStatusChange = true;
      _persistLibrary();
      notifyListeners();
    }
  }

  /// Resources this run has bookmarked or un-bookmarked, so Activity can reverse the change (bookmarks aren't kept
  /// across restarts yet, so neither is this).
  final Map<String, PlixResource> _bookmarkMemo = {};

  /// Activity's Undo for a bookmark change: possible while this run still has the resource.
  bool canToggleBookmark(String resourceId) => _bookmarkMemo.containsKey(resourceId);
  bool isBookmarked(String resourceId) => _savedResources.any((r) => r.id == resourceId);

  void toggleBookmarkById(String resourceId) {
    final res = _bookmarkMemo[resourceId];
    if (res != null) toggleSaveResource(res);
  }

  void toggleSaveResource(PlixResource res) {
    final index = _savedResources.indexWhere((r) => r.id == res.id);
    _bookmarkMemo[res.id] = res;
    if (index != -1) {
      _savedResources.removeAt(index);
      ActivityLog.add(ActivityKind.unbookmarked, 'Removed the bookmark on ${res.title}', target: res.id, route: '/explore/r/${res.id}', undo: ActivityUndo.bookmark(res.id));
    } else {
      _savedResources.insert(0, res.copyWith(isSaved: true));
      ActivityLog.add(ActivityKind.bookmarked, 'Bookmarked ${res.title}', target: res.id, route: '/explore/r/${res.id}', undo: ActivityUndo.bookmark(res.id));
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
      ActivityLog.add(ActivityKind.downloaded, 'Downloaded ${res.title}', target: res.id, route: '/library/doc/${res.id}', dedupeWithin: const Duration(hours: 1));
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
