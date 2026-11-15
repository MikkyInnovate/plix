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

      if (courses.isEmpty && departmentName != null && departmentName.isNotEmpty) {
        final prefix = _deptToPrefix(departmentName);
        if (prefix.isNotEmpty) {
          var altQuery = SupabaseConfig.client
              .from('catalogue_courses')
              .select('id, institution_id, department_id, programme_id, level, semester, code_display, title, units, status')
              .ilike('code_display', '$prefix%');
          if (normLevel.isNotEmpty) {
            altQuery = altQuery.eq('level', normLevel);
          }
          final altRes = await altQuery.order('code_display').limit(20);
          courses = (altRes as List).map((r) => PlixCatalogueCourse.fromJson(r as Map<String, dynamic>)).toList();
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

    // 3. Deduplicate by normalised course code so identical courses across programmes don't duplicate
    final Map<String, PlixCatalogueCourse> distinctMap = {};
    for (final c in courses) {
      final norm = c.code.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
      if (norm.isEmpty) continue;
      if (!distinctMap.containsKey(norm)) {
        distinctMap[norm] = c;
      } else {
        final existing = distinctMap[norm]!;
        if (existing.title.trim().isEmpty && c.title.trim().isNotEmpty) {
          distinctMap[norm] = c;
        }
      }
    }
    final distinctCourses = distinctMap.values.toList();
    distinctCourses.sort((a, b) => a.code.compareTo(b.code));

    // 4. For each distinct course, check live resources with permission = 'granted' and status = 'live'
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

