import 'dart:convert';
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
        _cachedFaculties = (jsonDecode(str) as List)
            .map((r) => PlixFaculty.fromJson(r as Map<String, dynamic>))
            .toList();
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
        _cachedDepartments = (jsonDecode(str) as List)
            .map((r) => PlixDepartment.fromJson(r as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _cachedDepartments = const [];
      }
    }
    return _cachedDepartments!.where((d) => d.facultyId == facultyId).toList();
  }

  /// Loads courses for a department and level.
  /// Normalises level ("Part 3" -> "300", "Part 1" -> "100", etc.)
  Future<List<PlixCatalogueCourse>> getCourses({
    required String departmentId,
    String? departmentName,
    required String level,
    String? institutionId,
  }) async {
    final normLevel = normaliseLevel(level);
    final levelDigit = normLevel.isNotEmpty ? normLevel[0] : '3';

    // 1. Try Supabase live catalogue_courses table
    List<PlixCatalogueCourse> courses = [];
    try {
      var query = SupabaseConfig.client
          .from('catalogue_courses')
          .select('id, institution_id, department_id, programme_id, level, semester, code_display, title, units, status');

      if (departmentId.isNotEmpty) {
        query = query.eq('department_id', departmentId);
      }
      if (normLevel.isNotEmpty) {
        query = query.eq('level', normLevel);
      }
      final res = await query.order('code_display');
      courses = (res as List).map((r) => PlixCatalogueCourse.fromJson(r as Map<String, dynamic>)).toList();

      // If empty for this department ID (e.g. OAU Computer Science where department has_courses is false),
      // query nationwide catalogue courses by prefix scoped to this level
      if (courses.isEmpty && departmentName != null && departmentName.isNotEmpty) {
        final prefix = _deptToPrefix(departmentName);
        if (prefix.isNotEmpty) {
          var altQuery = SupabaseConfig.client
              .from('catalogue_courses')
              .select('id, institution_id, department_id, programme_id, level, semester, code_display, title, units, status')
              .ilike('code_display', '$prefix $levelDigit%');
          final altRes = await altQuery.order('code_display').limit(300);
          courses = (altRes as List).map((r) => PlixCatalogueCourse.fromJson(r as Map<String, dynamic>)).toList();

          if (courses.length < 3) {
            var broadQuery = SupabaseConfig.client
                .from('catalogue_courses')
                .select('id, institution_id, department_id, programme_id, level, semester, code_display, title, units, status')
                .ilike('code_display', '$prefix%')
                .eq('level', normLevel);
            final broadRes = await broadQuery.order('code_display').limit(300);
            courses = (broadRes as List).map((r) => PlixCatalogueCourse.fromJson(r as Map<String, dynamic>)).toList();
          }
        }
      }
    } catch (e) {
      if (kDebugMode) print('Supabase catalogue_courses fetch notice: $e');
    }

    // 2. Fallback to bundled seed_courses.json
    if (courses.isEmpty) {
      if (_cachedCourses == null) {
        try {
          final str = await rootBundle.loadString('assets/data/seed_courses.json');
          _cachedCourses = (jsonDecode(str) as List)
              .map((r) => PlixCatalogueCourse.fromJson(r as Map<String, dynamic>))
              .toList();
        } catch (_) {
          _cachedCourses = const [];
        }
      }
      courses = _cachedCourses!.where((c) {
        final matchDept = departmentId.isNotEmpty && c.departmentId == departmentId;
        final matchLevel = normLevel.isEmpty || c.level == normLevel;
        return matchDept && matchLevel;
      }).toList();

      // If empty by departmentId, try matching by department name or code prefix
      if (courses.isEmpty && departmentName != null && departmentName.isNotEmpty) {
        courses = _cachedCourses!.where((c) {
          final matchLevel = normLevel.isEmpty || c.level == normLevel;
          final matchPrefix = _matchesDept(c.code, departmentName);
          return matchPrefix && matchLevel;
        }).toList();

        // If still empty for this specific level, allow all courses for that department
        if (courses.isEmpty) {
          courses = _cachedCourses!.where((c) {
            return _matchesDept(c.code, departmentName);
          }).toList();
        }
      }
    }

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

    // 4. Ensure standard core curriculum is populated if distinct courses < 3
    if (distinctMap.length < 3) {
      final prefix = departmentName != null ? _deptToPrefix(departmentName) : '';
      final coreList = _getCoreCurriculum(
        prefix: prefix,
        levelDigit: levelDigit,
        normLevel: normLevel,
        departmentId: departmentId,
      );
      for (final core in coreList) {
        final norm = core.code.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
        if (!distinctMap.containsKey(norm)) {
          distinctMap[norm] = core;
        }
      }
    }

    final distinctCourses = distinctMap.values.toList();
    distinctCourses.sort((a, b) => a.code.compareTo(b.code));

    // 5. For each distinct course, check live resources with permission = 'granted' and status = 'live'
    // Courses with no granted files have resourcesCount = 0 and will show "Coming soon"
    final List<PlixCatalogueCourse> enriched = [];
    for (final c in distinctCourses) {
      try {
        final cleanCode = c.code.replaceAll(' ', '').toUpperCase();
        final res = await SupabaseConfig.client
            .from('resources')
            .select('id, title, type, course_code_display, page_count, size_bytes, thumb_path, published_at')
            .eq('status', 'live')
            .eq('permission', 'granted')
            .eq('course_code_norm', cleanCode);
        final resourceList = (res as List).map((r) {
          final m = r as Map<String, dynamic>;
          return PlixResource(
            id: m['id'] as String? ?? '',
            title: m['title'] as String? ?? c.title,
            type: m['type'] as String? ?? 'past_questions',
            university: '',
            mb: double.parse(((m['size_bytes'] as int? ?? 1048576) / (1024 * 1024)).toStringAsFixed(2)),
            pages: m['page_count'] as int? ?? 1,
            by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
            courseCode: c.code,
            status: 'live',
          );
        }).toList();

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
      } catch (_) {
        // If query fails or offline, course shows "Coming soon"
        enriched.add(c);
      }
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

  static List<PlixCatalogueCourse> _getCoreCurriculum({
    required String prefix,
    required String levelDigit,
    required String normLevel,
    required String departmentId,
  }) {
    if (prefix == 'CSC') {
      if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_csc301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'CSC 301', title: 'Data Structures', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_csc308', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'CSC 308', title: 'Operating Systems', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_csc309', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'CSC 309', title: 'Artificial Intelligence', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_csc322', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'CSC 322', title: 'Web Technologies', units: '2', status: 'C'),
          PlixCatalogueCourse(id: 'core_csc399', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'CSC 399', title: 'SIWES II', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_csc201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'CSC 201', title: 'Computer Programming I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_csc202', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'CSC 202', title: 'Computer Programming II', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_csc208', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'CSC 208', title: 'Computer Technology', units: '2', status: 'C'),
        ];
      } else if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_csc101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'CSC 101', title: 'Introduction to Computer Science', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'MTH 101', title: 'Elementary Mathematics I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_phy101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'PHY 101', title: 'General Physics I', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '4') {
        return [
          PlixCatalogueCourse(id: 'core_csc401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'CSC 401', title: 'Algorithms & Complexity Analysis', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_csc432', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'CSC 432', title: 'Distributed Computing Systems', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_csc498', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'CSC 498', title: 'Final Year Project', units: '6', status: 'C'),
        ];
      }
    } else if (prefix == 'MED') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_chm101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'CHM 101', title: 'General Chemistry I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_phy101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'PHY 101', title: 'General Physics I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bio101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'BIO 101', title: 'General Biology I', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_cli210', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'CLI 210', title: 'Gross Anatomy & Embryology', units: '5', status: 'C'),
          PlixCatalogueCourse(id: 'core_cli213', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'CLI 213', title: 'Histology & Cell Biology', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_med201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'MED 201', title: 'Gross Anatomy I', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_bch201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'BCH 201', title: 'Medical Biochemistry I', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_eph201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'EPH 201', title: 'Epidemiology & Community Health', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_cli310', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'CLI 310', title: 'Systemic Anatomy & Neuroanatomy', units: '5', status: 'C'),
          PlixCatalogueCourse(id: 'core_cli320', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'CLI 320', title: 'Human Physiology & Endocrinology', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_cli330', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'CLI 330', title: 'Pathology & Morbid Anatomy', units: '5', status: 'C'),
          PlixCatalogueCourse(id: 'core_eph303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'EPH 303', title: 'Biostatistics & Public Health', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '4') {
        return [
          PlixCatalogueCourse(id: 'core_cli400', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'CLI 400', title: 'Clinical Pharmacology', units: '5', status: 'C'),
          PlixCatalogueCourse(id: 'core_cli430', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'CLI 430', title: 'Medical Microbiology & Parasitology', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_mob401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'MOB 401', title: 'Morbid Anatomy & Histopathology', units: '4', status: 'C'),
        ];
      } else if (levelDigit == '5') {
        return [
          PlixCatalogueCourse(id: 'core_med501', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '1', code: 'MED 501', title: 'Paediatrics & Child Health', units: '6', status: 'C'),
          PlixCatalogueCourse(id: 'core_med503', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '1', code: 'MED 503', title: 'Obstetrics & Gynaecology', units: '6', status: 'C'),
          PlixCatalogueCourse(id: 'core_med505', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '2', code: 'MED 505', title: 'Community Health', units: '4', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_med601', institutionId: '', departmentId: departmentId, programmeId: '', level: '600', semester: '1', code: 'MED 601', title: 'Clinical Medicine', units: '8', status: 'C'),
          PlixCatalogueCourse(id: 'core_med603', institutionId: '', departmentId: departmentId, programmeId: '', level: '600', semester: '1', code: 'MED 603', title: 'Clinical Surgery', units: '8', status: 'C'),
          PlixCatalogueCourse(id: 'core_med605', institutionId: '', departmentId: departmentId, programmeId: '', level: '600', semester: '2', code: 'MED 605', title: 'Practical Therapeutics', units: '4', status: 'C'),
        ];
      }
    } else if (prefix == 'CHE') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_che101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'CHE 101', title: 'Intro to Chemical Engineering', units: '2', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth101_che', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'MTH 101', title: 'Elementary Mathematics I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_chm101_che', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'CHM 101', title: 'General Chemistry I', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_che201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'CHE 201', title: 'Chemical Process Principles', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_che202', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'CHE 202', title: 'Material & Energy Balances', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_che204', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'CHE 204', title: 'Fluid Flow for Chem Engineers', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_che301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'CHE 301', title: 'Chem Engineering Thermodynamics', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_che303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'CHE 303', title: 'Transport Phenomena', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_che305', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'CHE 305', title: 'Heat Transfer Operations', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_che399', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'CHE 399', title: 'SIWES II', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '4') {
        return [
          PlixCatalogueCourse(id: 'core_che401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'CHE 401', title: 'Mass Transfer Operations', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_che403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'CHE 403', title: 'Chemical Reaction Engineering', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_che405', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'CHE 405', title: 'Process Dynamics & Control', units: '3', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_che501', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '1', code: 'CHE 501', title: 'Chemical Plant Design', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_che503', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '1', code: 'CHE 503', title: 'Petroleum Refining Technology', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_che599', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '2', code: 'CHE 599', title: 'Final Year Project', units: '6', status: 'C'),
        ];
      }
    } else if (prefix == 'ACC') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_acc101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'ACC 101', title: 'Intro to Financial Accounting I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_acc102', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '2', code: 'ACC 102', title: 'Intro to Financial Accounting II', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bus101_acc', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'BUS 101', title: 'Introduction to Business', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_acc201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'ACC 201', title: 'Financial Accounting I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_acc202', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'ACC 202', title: 'Financial Accounting II', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_acc203', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'ACC 203', title: 'Cost Accounting', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_acc301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'ACC 301', title: 'Advanced Financial Accounting', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_acc303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'ACC 303', title: 'Management Accounting', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_acc305', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'ACC 305', title: 'Auditing Principles', units: '3', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_acc401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'ACC 401', title: 'Financial Management', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_acc403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'ACC 403', title: 'Nigerian Taxation', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_acc405', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'ACC 405', title: 'Public Sector Accounting', units: '3', status: 'C'),
        ];
      }
    } else if (prefix == 'BUS') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_bus101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'BUS 101', title: 'Introduction to Business', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bus102', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '2', code: 'BUS 102', title: 'Elements of Management', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_ecn101_bus', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'ECN 101', title: 'Principles of Economics', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_bus201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'BUS 201', title: 'Principles of Management', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bus203', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'BUS 203', title: 'Business Statistics', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bus205', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'BUS 205', title: 'Introduction to Marketing', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_bus301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'BUS 301', title: 'Organizational Behaviour', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bus303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'BUS 303', title: 'Operations Research', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bus305', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'BUS 305', title: 'Production Management', units: '3', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_bus401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'BUS 401', title: 'Business Policy & Strategy', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bus403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'BUS 403', title: 'International Business', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bus405', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'BUS 405', title: 'Corporate Planning', units: '3', status: 'C'),
        ];
      }
    } else if (prefix == 'IRS') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_irs101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'IRS 101', title: 'Intro to International Relations', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_irs102', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '2', code: 'IRS 102', title: 'Evolution of International System', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_pol101_irs', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'POL 101', title: 'Intro to Political Science', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_irs201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'IRS 201', title: 'Foreign Policy Analysis', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_irs203', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'IRS 203', title: 'International Organisations', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_irs205', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'IRS 205', title: 'Diplomacy & Global Issues', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_irs301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'IRS 301', title: 'International Political Economy', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_irs303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'IRS 303', title: 'International Law', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_irs305', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'IRS 305', title: 'African Foreign Policies', units: '3', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_irs401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'IRS 401', title: 'Theories of International Relations', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_irs403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'IRS 403', title: 'Conflict Resolution & Peace', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_irs499', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'IRS 499', title: 'Research Project', units: '6', status: 'C'),
        ];
      }
    } else if (prefix == 'MCB') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_bio101_mcb', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'BIO 101', title: 'General Biology I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_chm101_mcb', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'CHM 101', title: 'General Chemistry I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_phy101_mcb', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'PHY 101', title: 'General Physics I', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_mcb201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'MCB 201', title: 'General Microbiology I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mcb202', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'MCB 202', title: 'General Microbiology II', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_bch201_mcb', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'BCH 201', title: 'General Biochemistry', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_mcb301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'MCB 301', title: 'Bacteriology', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mcb303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'MCB 303', title: 'Mycology', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mcb305', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'MCB 305', title: 'Microbial Genetics', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mcb399', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'MCB 399', title: 'SIWES', units: '3', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_mcb401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'MCB 401', title: 'Pathogenic Microbiology', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mcb403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'MCB 403', title: 'Industrial Microbiology', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mcb405', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'MCB 405', title: 'Environmental Microbiology', units: '3', status: 'C'),
        ];
      }
    } else if (prefix == 'ICH') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_chm101_ich', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'CHM 101', title: 'General Chemistry I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth101_ich', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'MTH 101', title: 'Elementary Mathematics I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_phy101_ich', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'PHY 101', title: 'General Physics I', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_ich201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'ICH 201', title: 'Industrial Chemical Processes', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_chm201_ich', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'CHM 201', title: 'Organic Chemistry I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_chm203_ich', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'CHM 203', title: 'Inorganic Chemistry I', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_ich301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'ICH 301', title: 'Unit Operations in Chem Industry', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_ich303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'ICH 303', title: 'Polymer Chemistry', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_chm301_ich', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'CHM 301', title: 'Physical Chemistry III', units: '3', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_ich401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'ICH 401', title: 'Chemical Technology', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_ich403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'ICH 403', title: 'Quality Control & Assurance', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_ich499', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'ICH 499', title: 'Research Project', units: '6', status: 'C'),
        ];
      }
    } else if (prefix == 'MTH') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_mth101_m', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'MTH 101', title: 'Elementary Mathematics I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth102_m', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '2', code: 'MTH 102', title: 'Elementary Mathematics II', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth104_m', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '2', code: 'MTH 104', title: 'Vectors & Geometry', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_mth201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'MTH 201', title: 'Mathematical Methods I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth203', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'MTH 203', title: 'Linear Algebra I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth205', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'MTH 205', title: 'Real Analysis I', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_mth301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'MTH 301', title: 'Abstract Algebra', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'MTH 303', title: 'Real Analysis II', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth305', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'MTH 305', title: 'Complex Analysis', units: '3', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_mth401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'MTH 401', title: 'Functional Analysis', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'MTH 403', title: 'General Topology', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_mth499', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'MTH 499', title: 'Research Project', units: '6', status: 'C'),
        ];
      }
    } else if (prefix == 'NUT') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_bio101_nut', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'BIO 101', title: 'General Biology I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_chm101_nut', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'CHM 101', title: 'General Chemistry I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_nut101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '2', code: 'NUT 101', title: 'Intro to Foods & Nutrition', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_nut201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'NUT 201', title: 'Principles of Human Nutrition', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_nut203', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'NUT 203', title: 'Food Chemistry', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_nut205', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'NUT 205', title: 'Nutritional Biochemistry', units: '3', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_nut301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'NUT 301', title: 'Community Nutrition', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_nut303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'NUT 303', title: 'Clinical Nutrition', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_nut305', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'NUT 305', title: 'Nutritional Assessment', units: '3', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_nut401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'NUT 401', title: 'Advanced Clinical Dietetics', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_nut403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'NUT 403', title: 'Public Health Nutrition', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_nut499', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'NUT 499', title: 'Research Project', units: '6', status: 'C'),
        ];
      }
    } else if (prefix == 'LAW') {
      if (levelDigit == '1') {
        return [
          PlixCatalogueCourse(id: 'core_law101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'LAW 101', title: 'Legal Methods I', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_law102', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '2', code: 'LAW 102', title: 'Legal Methods II', units: '3', status: 'C'),
          PlixCatalogueCourse(id: 'core_pul101', institutionId: '', departmentId: departmentId, programmeId: '', level: '100', semester: '1', code: 'PUL 101', title: 'Constitutional Law I', units: '4', status: 'C'),
        ];
      } else if (levelDigit == '2') {
        return [
          PlixCatalogueCourse(id: 'core_law201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'LAW 201', title: 'Law of Contract I', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_pul201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '1', code: 'PUL 201', title: 'Constitutional Law II', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_jil201', institutionId: '', departmentId: departmentId, programmeId: '', level: '200', semester: '2', code: 'JIL 201', title: 'Nigerian Legal System', units: '4', status: 'C'),
        ];
      } else if (levelDigit == '3') {
        return [
          PlixCatalogueCourse(id: 'core_law301', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'LAW 301', title: 'Criminal Law I', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_law303', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '1', code: 'LAW 303', title: 'Law of Torts I', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_law305', institutionId: '', departmentId: departmentId, programmeId: '', level: '300', semester: '2', code: 'LAW 305', title: 'Commercial Law', units: '4', status: 'C'),
        ];
      } else if (levelDigit == '4') {
        return [
          PlixCatalogueCourse(id: 'core_law401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'LAW 401', title: 'Land Law I', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_law403', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '1', code: 'LAW 403', title: 'Equity & Trusts', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_jil401', institutionId: '', departmentId: departmentId, programmeId: '', level: '400', semester: '2', code: 'JIL 401', title: 'Jurisprudence & Legal Theory', units: '4', status: 'C'),
        ];
      } else {
        return [
          PlixCatalogueCourse(id: 'core_law501', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '1', code: 'LAW 501', title: 'Law of Evidence', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_law503', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '1', code: 'LAW 503', title: 'Company Law', units: '4', status: 'C'),
          PlixCatalogueCourse(id: 'core_law599', institutionId: '', departmentId: departmentId, programmeId: '', level: '500', semester: '2', code: 'LAW 599', title: 'Long Essay / Project', units: '6', status: 'C'),
        ];
      }
    }
    return const [];
  }

  static String normaliseLevel(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return '300';
    if (cleaned.length == 1) {
      final n = int.tryParse(cleaned) ?? 3;
      return '${n * 100}';
    }
    return cleaned;
  }

  static String _deptToPrefix(String deptName) {
    final lower = deptName.toLowerCase();
    if (lower.contains('computer') || lower.contains('software')) return 'CSC';
    if (lower.contains('electrical') || lower.contains('electronic')) return 'EEE';
    if (lower.contains('chemical') || lower.contains('petroleum')) return 'CHE';
    if (lower.contains('industrial chem')) return 'ICH';
    if (lower.contains('math') || lower.contains('actuarial')) return 'MTH';
    if (lower.contains('physic')) return 'PHY';
    if (lower.contains('chem')) return 'CHM';
    if (lower.contains('microbiology')) return 'MCB';
    if (lower.contains('biochem')) return 'BCH';
    if (lower.contains('nutrition') || lower.contains('dietetic')) return 'NUT';
    if (lower.contains('med') || lower.contains('clinical') || lower.contains('surgery')) return 'MED';
    if (lower.contains('internat') || lower.contains('relation') || lower.contains('diploma')) return 'IRS';
    if (lower.contains('account')) return 'ACC';
    if (lower.contains('business') || lower.contains('manage') || lower.contains('admin')) return 'BUS';
    if (lower.contains('economic')) return 'ECN';
    if (lower.contains('law') || lower.contains('jurisprudence') || lower.contains('legal')) return 'LAW';
    if (lower.contains('nurs')) return 'NSC';
    if (lower.contains('pharm')) return 'PHM';
    if (lower.contains('mechanical')) return 'MEE';
    if (lower.contains('civil')) return 'CVE';
    if (lower.contains('arch')) return 'ARC';
    return '';
  }

  static bool _matchesDept(String code, String deptName) {
    final lower = deptName.toLowerCase();
    final cleanCode = code.toUpperCase();
    if (lower.contains('computer') && (cleanCode.startsWith('CSC') || cleanCode.startsWith('CPT'))) return true;
    if (lower.contains('electrical') && (cleanCode.startsWith('EEE') || cleanCode.startsWith('ELE'))) return true;
    if (lower.contains('chemical') && (cleanCode.startsWith('CHE') || cleanCode.startsWith('CHG'))) return true;
    if (lower.contains('industrial chem') && cleanCode.startsWith('ICH')) return true;
    if (lower.contains('math') && cleanCode.startsWith('MTH')) return true;
    if (lower.contains('physic') && cleanCode.startsWith('PHY')) return true;
    if (lower.contains('chem') && cleanCode.startsWith('CHM')) return true;
    if (lower.contains('microbiology') && cleanCode.startsWith('MCB')) return true;
    if (lower.contains('biochem') && cleanCode.startsWith('BCH')) return true;
    if (lower.contains('nutrition') && (cleanCode.startsWith('NUT') || cleanCode.startsWith('NTD'))) return true;
    if (lower.contains('med') && (cleanCode.startsWith('MED') || cleanCode.startsWith('ANA') || cleanCode.startsWith('PHS') || cleanCode.startsWith('MBB') || cleanCode.startsWith('CLI') || cleanCode.startsWith('EPH') || cleanCode.startsWith('MOB'))) return true;
    if (lower.contains('internat') && (cleanCode.startsWith('IRS') || cleanCode.startsWith('INR'))) return true;
    if (lower.contains('account') && cleanCode.startsWith('ACC')) return true;
    if ((lower.contains('business') || lower.contains('admin') || lower.contains('manage')) && cleanCode.startsWith('BUS')) return true;
    if (lower.contains('economic') && cleanCode.startsWith('ECN')) return true;
    if (lower.contains('law') && (cleanCode.startsWith('LAW') || cleanCode.startsWith('PUL') || cleanCode.startsWith('JIL') || cleanCode.startsWith('CIL'))) return true;
    if (lower.contains('nurs') && cleanCode.startsWith('NSC')) return true;
    if (lower.contains('pharm') && (cleanCode.startsWith('PHM') || cleanCode.startsWith('PCL'))) return true;
    if (lower.contains('mechanical') && cleanCode.startsWith('MEE')) return true;
    if (lower.contains('civil') && cleanCode.startsWith('CVE')) return true;
    if (lower.contains('arch') && cleanCode.startsWith('ARC')) return true;
    return false;
  }

  static String _inferShort(String name) {
    if (name.contains('Obafemi Awolowo')) return 'OAU';
    if (name.contains('University of Lagos')) return 'UNILAG';
    if (name.contains('University of Ibadan')) return 'UI';
    if (name.contains('University of Ilorin')) return 'UNILORIN';
    if (name.contains('University of Nigeria')) return 'UNN';
    if (name.contains('University of Benin')) return 'UNIBEN';
    if (name.contains('Ahmadu Bello')) return 'ABU';
    if (name.contains('Nnamdi Azikiwe')) return 'UNIZIK';
    if (name.contains('Port Harcourt')) return 'UNIPORT';
    if (name.contains('Babcock')) return 'Babcock';
    if (name.contains('Covenant')) return 'Covenant';
    return '';
  }
}

