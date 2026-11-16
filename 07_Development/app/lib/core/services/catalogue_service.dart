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
            mb: ((m['size_bytes'] as int? ?? 1048576) / (1024 * 1024)),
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
    if (lower.contains('math')) return 'MTH';
    if (lower.contains('physic')) return 'PHY';
    if (lower.contains('chem')) return 'CHM';
    if (lower.contains('microbiology')) return 'MCB';
    if (lower.contains('biochem')) return 'BCH';
    if (lower.contains('economic')) return 'ECN';
    if (lower.contains('account')) return 'ACC';
    if (lower.contains('law')) return 'LAW';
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
    if (lower.contains('math') && cleanCode.startsWith('MTH')) return true;
    if (lower.contains('physic') && cleanCode.startsWith('PHY')) return true;
    if (lower.contains('chem') && cleanCode.startsWith('CHM')) return true;
    if (lower.contains('microbiology') && cleanCode.startsWith('MCB')) return true;
    if (lower.contains('biochem') && cleanCode.startsWith('BCH')) return true;
    if (lower.contains('economic') && cleanCode.startsWith('ECN')) return true;
    if (lower.contains('account') && cleanCode.startsWith('ACC')) return true;
    if (lower.contains('law') && (cleanCode.startsWith('LAW') || cleanCode.startsWith('PUL') || cleanCode.startsWith('JIL'))) return true;
    if (lower.contains('med') && (cleanCode.startsWith('MED') || cleanCode.startsWith('ANA') || cleanCode.startsWith('PHS'))) return true;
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

