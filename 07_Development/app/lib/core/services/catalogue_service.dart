import 'dart:math' as math;
import 'dart:convert';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../config/supabase_config.dart';
import '../../data/models/models.dart';

/// Service managing the course catalogue (Institutions, Faculties, Departments, Courses).
/// Implements live Supabase querying with graceful offline fallback to bundled metadata.
class CatalogueService {
  static final CatalogueService instance = CatalogueService._();
  CatalogueService._();

  List<PlixUniversity>? _cachedInstitutions;
  List<PlixFaculty>? _cachedFaculties;
  List<PlixDepartment>? _cachedDepartments;
  List<PlixCatalogueCourse>? _cachedCourses;

  /// Loads institutions (Universities) from Supabase or bundled asset
  Future<List<PlixUniversity>> getInstitutions() async {
    if (_cachedInstitutions != null && _cachedInstitutions!.isNotEmpty) {
      return _cachedInstitutions!;
    }

    try {
      final res = await SupabaseConfig.client
          .from('institutions')
          .select('id, name, slug, country')
          .order('name');
      final list = (res as List).map((row) {
        final r = row as Map<String, dynamic>;
        return PlixUniversity(
          id: r['id'] as String? ?? '',
          name: r['name'] as String? ?? '',
          short: _inferShort(r['name'] as String? ?? ''),
          city: '',
          country: r['country'] as String? ?? 'NG',
          slug: r['slug'] as String? ?? '',
        );
      }).toList();
      if (list.isNotEmpty) {
        _cachedInstitutions = list;
        return list;
      }
    } catch (e) {
      if (kDebugMode) print('Supabase institutions fetch notice: $e');
    }

    // Fallback to bundled catalogue institutions
    try {
      final str = await rootBundle.loadString('assets/data/catalogue_institutions.json');
      final list = (jsonDecode(str) as List).map((r) {
        final name = r['name'] as String? ?? '';
        return PlixUniversity(
          id: r['id'] as String? ?? '',
          name: name,
          short: _inferShort(name),
          city: '',
          country: r['country'] as String? ?? 'NG',
          slug: r['slug'] as String? ?? '',
        );
      }).toList();
      _cachedInstitutions = list;
      return list;
    } catch (_) {
      return const [];
    }
  }

  /// Loads faculties for an institution
  Future<List<PlixFaculty>> getFaculties(String institutionId) async {
    try {
      final res = await SupabaseConfig.client
          .from('faculties')
          .select('id, institution_id, name')
          .eq('institution_id', institutionId)
          .order('name');
      final list = (res as List).map((r) => PlixFaculty.fromJson(r as Map<String, dynamic>)).toList();
      if (list.isNotEmpty) return list;
    } catch (e) {
      if (kDebugMode) print('Supabase faculties fetch notice: $e');
    }

    // Fallback to bundled faculties
    if (_cachedFaculties == null) {
      try {
        final str = await rootBundle.loadString('assets/data/catalogue_faculties.json');
        // parsed off the UI isolate: the bundled catalogues are 0.2–1.8 MB of JSON (a dropped frame or several)
        _cachedFaculties = await Isolate.run(_ParseBundled(str).faculties);
      } catch (_) {
        _cachedFaculties = const [];
      }
    }
    return _cachedFaculties!.where((f) => f.institutionId == institutionId).toList();
  }

  /// Loads departments for a faculty
  Future<List<PlixDepartment>> getDepartments(String facultyId) async {
    try {
      final res = await SupabaseConfig.client
          .from('departments')
          .select('id, institution_id, faculty_id, name, has_courses')
          .eq('faculty_id', facultyId)
          .order('name');
      final list = (res as List).map((r) => PlixDepartment.fromJson(r as Map<String, dynamic>)).toList();
      if (list.isNotEmpty) return list;
    } catch (e) {
      if (kDebugMode) print('Supabase departments fetch notice: $e');
    }

    // Fallback to bundled departments
    if (_cachedDepartments == null) {
      try {
        final str = await rootBundle.loadString('assets/data/catalogue_departments.json');
        _cachedDepartments = await Isolate.run(_ParseBundled(str).departments);
      } catch (_) {
        _cachedDepartments = const [];
      }
    }
    return _cachedDepartments!.where((d) => d.facultyId == facultyId).toList();
  }

  static const Map<String, List<String>> _programmeAliases = {
    'medicine and surgery': ['MBChB', 'MBBS', 'Medicine and Surgery'],
    'medicine': ['MBChB', 'MBBS', 'Medicine'],
    'dentistry': ['BChD', 'BDS', 'Dentistry', 'Dental Surgery'],
    'dental surgery': ['BChD', 'BDS', 'Dental Surgery'],
    'nursing': ['Nursing', 'B.N.Sc', 'BNSc'],
    'nursing science': ['Nursing', 'B.N.Sc', 'BNSc'],
  };

  /// Courses of the programmes at [institutionId] named like [name] (or a known alias), at [level].
  Future<List<PlixCatalogueCourse>> _programmeCourses({required String institutionId, required String name, String? level}) async {
    final key = name.trim().toLowerCase();
    final words = _programmeAliases[key] ?? [name.trim()];
    try {
      final progs = await SupabaseConfig.client
          .from('programmes')
          .select('id, departments!inner(institution_id)')
          .eq('departments.institution_id', institutionId)
          .or(words.map((w) => 'name.ilike.*${w.replaceAll(RegExp(r'[,()*]'), '')}*').join(','));
      final ids = (progs as List).map((r) => (r as Map<String, dynamic>)['id'] as String).toList();
      if (ids.isEmpty) return const [];
      final res = await SupabaseConfig.client
          .from('catalogue_courses')
          .select('id, institution_id, department_id, programme_id, level, semester, code_display, title, units, status')
          .inFilter('programme_id', ids)
          .order('code_display')
          .limit(400);
      final all = (res as List).map((r) => PlixCatalogueCourse.fromJson(r as Map<String, dynamic>)).toList();
      return level == null ? all : all.where((c) => c.level == level).toList();
    } catch (e) {
      if (kDebugMode) print('Programme lookup notice: $e');
      return const [];
    }
  }

  /// The department id at [institutionId] whose name matches the course the person picked, if the catalogue has it.
  Future<String?> resolveDepartmentId({required String institutionId, required String departmentName}) async {
    final want = departmentName.trim().toLowerCase();
    try {
      final res = await SupabaseConfig.client
          .from('departments')
          .select('id, name')
          .eq('institution_id', institutionId)
          .ilike('name', '%${departmentName.trim()}%');
      final rows = (res as List).cast<Map<String, dynamic>>();
      for (final r in rows) {
        if ((r['name'] as String? ?? '').trim().toLowerCase() == want) return r['id'] as String?;
      }
      // One loose match is safe ("Biochemistry" → "Department of Biochemistry"); several are not ("Medical Biochemistry").
      return rows.length == 1 ? rows.first['id'] as String? : null;
    } catch (e) {
      if (kDebugMode) print('Department lookup notice: $e');
      return null;
    }
  }

  // The first-run hand-off: S07's setting-up moment loads the wall before Explore opens, and Explore's first ask for the
  // same choices takes that one result (or the load still in flight) instead of asking again. Used once, kept 2 min.
  String? _handoffKey;
  Future<List<PlixCatalogueCourse>>? _handoff;
  DateTime _handoffAt = DateTime(0);

  /// [getCourses], kept for the next identical [getCourses] call.
  Future<List<PlixCatalogueCourse>> prefetchCourses({
    required String departmentId,
    String? departmentName,
    required String level,
    String? institutionId,
    String semester = '',
  }) {
    _handoff = null;
    final f = getCourses(departmentId: departmentId, departmentName: departmentName, level: level, institutionId: institutionId, semester: semester);
    _handoffKey = '$departmentId|$departmentName|$level|$institutionId|$semester';
    _handoffAt = DateTime.now();
    return _handoff = f;
  }

  /// Loads courses for a department and level.
  /// Normalises level ("Part 3" -> "300", "Part 1" -> "100", etc.)
  Future<List<PlixCatalogueCourse>> getCourses({
    required String departmentId,
    String? departmentName,
    required String level,
    String? institutionId,
    String semester = '',
  }) async {
    final handoff = _handoff;
    _handoff = null;
    if (handoff != null &&
        _handoffKey == '$departmentId|$departmentName|$level|$institutionId|$semester' &&
        DateTime.now().difference(_handoffAt) < const Duration(minutes: 2)) {
      try {
        return await handoff;
      } catch (_) {} // failed: ask again below
    }
    // Only what the person picked: no school, course or level means nothing to show (Explore asks instead).
    final inst = institutionId ?? '';
    if (inst.isEmpty || level.trim().isEmpty) return const [];
    final normLevel = normaliseLevel(level);

    // 1. The department at the person's own school: the saved id, or looked up by the course name they picked.
    var deptId = departmentId;
    if (deptId.isEmpty && departmentName != null && departmentName.trim().isNotEmpty) {
      deptId = await resolveDepartmentId(institutionId: inst, departmentName: departmentName) ?? '';
    }

    // 2. The course's own courses at that level, gathered three ways (Mikky, 2026-11-30: OAU's "Biochemistry" department
    // lists no 200-level courses; BCH 201–204 sit under "Biochemistry and Molecular Biology" and the faculty core):
    //  a. the department's courses,  b. the programme's (a degree like Medicine and Surgery = MBChB, spread over departments),
    //  c. every course at this school and level with the subject's own code (BCH), learned from a and b at any level.
    // Nothing from other schools, nothing invented.
    if (departmentName == null || departmentName.trim().isEmpty) {
      if (deptId.isEmpty) return const [];
    }
    const cols = 'id, institution_id, department_id, programme_id, level, semester, code_display, title, units, status';
    List<PlixCatalogueCourse> parse(dynamic res) => (res as List).map((r) => PlixCatalogueCourse.fromJson(r as Map<String, dynamic>)).toList();
    final List<PlixCatalogueCourse> courses = [];
    final List<PlixCatalogueCourse> anyLevel = [];
    try {
      // the department's and the programme's courses, fetched at the same time
      final both = await Future.wait<List<PlixCatalogueCourse>>([
        deptId.isNotEmpty
            ? SupabaseConfig.client.from('catalogue_courses').select(cols).eq('department_id', deptId).limit(400).then(parse)
            : Future.value(const <PlixCatalogueCourse>[]),
        departmentName != null && departmentName.trim().isNotEmpty
            ? _programmeCourses(institutionId: inst, name: departmentName)
            : Future.value(const <PlixCatalogueCourse>[]),
      ]);
      for (final list in both) {
        anyLevel.addAll(list);
        courses.addAll(list.where((c) => c.level == normLevel));
      }
      // d. Freshers take a mix (Mikky, 2026-11-30: "it should mix the courses"): at 100 level add the faculty's other
      //    first-year courses (CHM, MTH, PHY, BIO…) and the school's GST courses.
      if (normLevel.startsWith('1') && deptId.isNotEmpty) {
        final fac = await SupabaseConfig.client.from('departments').select('faculty_id').eq('id', deptId).maybeSingle();
        final facId = fac?['faculty_id'] as String?;
        if (facId != null) {
          final sibs = (await SupabaseConfig.client.from('departments').select('id').eq('faculty_id', facId) as List)
              .map((r) => (r as Map<String, dynamic>)['id'] as String)
              .toList();
          if (sibs.isNotEmpty) {
            courses.addAll(parse(await SupabaseConfig.client
                .from('catalogue_courses')
                .select(cols)
                .inFilter('department_id', sibs)
                .eq('level', normLevel)
                .limit(120)));
          }
        }
        courses.addAll(parse(await SupabaseConfig.client
            .from('catalogue_courses')
            .select(cols)
            .eq('institution_id', inst)
            .eq('level', normLevel)
            .ilike('code_display', 'GST*')
            .limit(20)));
      }
      // c. the subject codes that make up most of this course's own list (BCH for Biochemistry), at this school and level
      final counts = <String, int>{};
      for (final c in anyLevel) {
        final pfx = RegExp(r'^[A-Za-z]{2,4}').firstMatch(c.code.trim())?.group(0)?.toUpperCase();
        if (pfx != null) counts[pfx] = (counts[pfx] ?? 0) + 1;
      }
      final total = counts.values.fold<int>(0, (a, b) => a + b);
      final own = counts.entries.where((e) => total > 0 && e.value / total >= 0.3).map((e) => e.key).take(2).toList();
      if (own.isNotEmpty) {
        courses.addAll(parse(await SupabaseConfig.client
            .from('catalogue_courses')
            .select(cols)
            .eq('institution_id', inst)
            .eq('level', normLevel)
            .or(own.map((p) => 'code_display.ilike.$p*').join(','))
            .limit(60)));
      }
    } catch (e) {
      if (kDebugMode) print('Supabase catalogue_courses fetch notice: $e');
      if (_cachedCourses == null) {
        try {
          final str = await rootBundle.loadString('assets/data/seed_courses.json');
          _cachedCourses = await Isolate.run(_ParseBundled(str).courses);
        } catch (_) {
          _cachedCourses = const [];
        }
      }
      courses.addAll(_cachedCourses!.where((c) => deptId.isNotEmpty && c.departmentId == deptId && c.level == normLevel));
    }

    // a chosen semester keeps that semester's courses (and any the catalogue hasn't placed)
    final inSemester = semester.isEmpty ? courses : courses.where((c) => c.semester == null || c.semester == semester).toList();
    final finished = await _finish(inSemester);
    return _mixBySubject(finished, ownFirst: anyLevel);
  }

  /// One of each subject in turn, the course's own subject first, so a fresher's wall shows CHM, MTH, PHY… not five CHMs.
  static List<PlixCatalogueCourse> _mixBySubject(List<PlixCatalogueCourse> list, {required List<PlixCatalogueCourse> ownFirst}) {
    String pfx(String code) => RegExp(r'^[A-Za-z]{2,4}').firstMatch(code.trim())?.group(0)?.toUpperCase() ?? '';
    final counts = <String, int>{};
    for (final c in ownFirst) {
      final p = pfx(c.code);
      if (p.isNotEmpty) counts[p] = (counts[p] ?? 0) + 1;
    }
    final groups = <String, List<PlixCatalogueCourse>>{};
    for (final c in list) {
      groups.putIfAbsent(pfx(c.code), () => []).add(c);
    }
    if (groups.length < 2) return list;
    final order = groups.keys.toList()
      ..sort((a, b) {
        final byOwn = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
        if (byOwn != 0) return byOwn;
        final bySize = groups[b]!.length.compareTo(groups[a]!.length); // the big first-year subjects lead
        return bySize != 0 ? bySize : a.compareTo(b);
      });
    final out = <PlixCatalogueCourse>[];
    for (var i = 0; out.length < list.length; i++) {
      for (final k in order) {
        final g = groups[k]!;
        if (i < g.length) out.add(g[i]);
      }
    }
    return out;
  }

  /// Dedupe by course code, clean titles and attach each course's live files (none = "Coming soon").
  Future<List<PlixCatalogueCourse>> _finish(List<PlixCatalogueCourse> courses) async {
    // 3. Deduplicate by normalised course code and clean titles
    final Map<String, PlixCatalogueCourse> distinctMap = {};
    for (final c in courses) {
      final norm = c.code.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
      if (norm.isEmpty) continue;
      final cleanTitle = _cleanCourseTitle(c.code, c.title);
      final item = PlixCatalogueCourse(
        id: c.id,
        institutionId: c.institutionId,
        departmentId: c.departmentId,
        programmeId: c.programmeId,
        level: c.level,
        semester: c.semester,
        code: c.code,
        title: cleanTitle,
        units: c.units,
        status: c.status,
        resourcesCount: c.resourcesCount,
        resources: c.resources,
      );

      if (!distinctMap.containsKey(norm)) {
        distinctMap[norm] = item;
      } else {
        final existing = distinctMap[norm]!;
        if (existing.title.trim().isEmpty && cleanTitle.trim().isNotEmpty) {
          distinctMap[norm] = item;
        }
      }
    }

    final distinctCourses = distinctMap.values.toList();
    distinctCourses.sort((a, b) => a.code.compareTo(b.code));

    // 5. For each distinct course, check live resources with permission = 'granted' and status = 'live'
    // Courses with no granted files have resourcesCount = 0 and will show "Coming soon"
    // One request for every course's files (was one per course, one after another: seconds on a slow link).
    // Chunks of 60 codes keep the URL short; chunks run in parallel.
    final codes = [for (final c in distinctCourses) c.code.replaceAll(' ', '').toUpperCase()];
    final byCode = <String, List<Map<String, dynamic>>>{};
    var failed = false;
    try {
      final chunks = [for (var i = 0; i < codes.length; i += 60) codes.sublist(i, math.min(i + 60, codes.length))];
      final results = await Future.wait(chunks.map((chunk) => SupabaseConfig.client
          .from('resources')
          .select('id, title, type, course_code_display, course_code_norm, page_count, size_bytes, thumb_path, published_at, pdf_path')
          .eq('status', 'live')
          .eq('permission', 'granted')
          .inFilter('course_code_norm', chunk)
          .order('published_at', ascending: false)));
      for (final res in results) {
        for (final r in (res as List)) {
          final m = r as Map<String, dynamic>;
          byCode.putIfAbsent((m['course_code_norm'] as String? ?? '').toUpperCase(), () => []).add(m);
        }
      }
    } catch (_) {
      failed = true; // offline: every course shows "Coming soon"
    }
    final List<PlixCatalogueCourse> enriched = [];
    for (final c in distinctCourses) {
      if (failed) {
        enriched.add(c);
        continue;
      }
      final rows = byCode[c.code.replaceAll(' ', '').toUpperCase()] ?? const [];
      final resourceList = [
        for (final m in rows)
          PlixResource(
            id: m['id'] as String? ?? '',
            title: m['title'] as String? ?? c.title,
            type: m['type'] as String? ?? 'past_questions',
            university: '',
            mb: double.parse(((m['size_bytes'] as int? ?? 1048576) / (1024 * 1024)).toStringAsFixed(2)),
            pages: m['page_count'] as int? ?? 1,
            by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
            courseCode: c.code,
            status: 'live',
            filePath: m['pdf_path'] as String? ?? '',
          ),
      ];
      enriched.add(PlixCatalogueCourse(
        id: c.id,
        institutionId: c.institutionId,
        departmentId: c.departmentId,
        programmeId: c.programmeId,
        level: c.level,
        semester: c.semester,
        code: c.code,
        title: c.title,
        units: c.units,
        status: c.status,
        resourcesCount: resourceList.length,
        resources: resourceList,
      ));
    }

    return enriched;
  }

  static String _cleanCourseTitle(String code, String rawTitle) {
    var t = rawTitle.trim();
    if (t.isEmpty) return code;
    if (t.contains('Artificial Intelligence Computer Science')) {
      return 'Artificial Intelligence';
    }
    if (t.contains('SIWES II Introduction to')) {
      return 'SIWES II';
    }
    if (t.contains('Computer Application (one of the')) {
      return 'Computer Applications';
    }
    if (code.toUpperCase().replaceAll(' ', '') == 'CSC322' && t.toLowerCase() == 'technologies') {
      return 'Web Technologies';
    }
    t = t.replaceAll(RegExp(r'\s+\d{3}$'), '');
    return t;
  }

  static String normaliseLevel(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return '';
    if (cleaned.length == 1) {
      final n = int.tryParse(cleaned) ?? 0;
      return '${n * 100}';
    }
    return cleaned;
  }

  static String _inferShort(String name) {
    if (name.contains('Obafemi Awolowo')) return 'OAU';
    if (name.contains('University of Lagos')) return 'UNILAG';
    if (name.contains('University of Ibadan')) return 'UI';
    if (name.contains('University of Ilorin')) return 'UNILORIN';
    // only UNN itself, not "Maryam Abacha American University of Nigeria" (Mikky, 2026-11-30)
    if (RegExp(r'^University of Nigeria\b').hasMatch(name.trim())) return 'UNN';
    if (name.contains('University of Benin')) return 'UNIBEN';
    if (name.contains('Ahmadu Bello')) return 'ABU';
    if (name.contains('Nnamdi Azikiwe')) return 'UNIZIK';
    if (name.contains('Port Harcourt')) return 'UNIPORT';
    if (name.contains('Babcock')) return 'Babcock';
    if (name.contains('Covenant')) return 'Covenant';
    return '';
  }
}

/// The bundled catalogues, parsed on a background isolate. A tear-off of this small object is all that's sent there
/// (a closure inside [CatalogueService] could carry the service's own state with it).
class _ParseBundled {
  const _ParseBundled(this.json);
  final String json;

  List<PlixFaculty> faculties() => [for (final r in jsonDecode(json) as List) PlixFaculty.fromJson(r as Map<String, dynamic>)];
  List<PlixDepartment> departments() => [for (final r in jsonDecode(json) as List) PlixDepartment.fromJson(r as Map<String, dynamic>)];
  List<PlixCatalogueCourse> courses() => [for (final r in jsonDecode(json) as List) PlixCatalogueCourse.fromJson(r as Map<String, dynamic>)];
}
