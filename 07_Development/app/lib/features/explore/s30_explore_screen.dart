import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/config/supabase_config.dart';
import '../../core/services/catalogue_service.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import 'widgets/course_cluster_card.dart';
import 'widgets/plix_material_card.dart';

/// S30 · Explore Home Screen.
/// Loads live courses from the course catalogue based on the student's chosen
/// University → Faculty → Department → Level.
/// Courses without public files show "Coming soon".
class S30ExploreScreen extends StatefulWidget {
  const S30ExploreScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S30ExploreScreen> createState() => _S30ExploreScreenState();
}

class _S30ExploreScreenState extends State<S30ExploreScreen> {
  List<CourseClusterItem> _courses = [];
  bool _loadingCourses = true;

  List<PlixResource> _forYouResources = [];
  List<PlixResource> _popularResources = [];
  List<PlixResource> _newResources = [];

  String? _selectedCourseCode;
  String _lastInstId = '';
  String _lastDeptId = '';
  String _lastDept = '';
  String _lastLevel = '';

  @override
  void initState() {
    super.initState();
    _loadLiveCatalogue();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (widget.session.chosenInstitutionId != _lastInstId ||
        widget.session.chosenDepartmentId != _lastDeptId ||
        widget.session.chosenDepartment != _lastDept ||
        widget.session.chosenLevel != _lastLevel) {
      _loadLiveCatalogue();
    }
  }

  Future<void> _loadLiveCatalogue() async {
    _lastInstId = widget.session.chosenInstitutionId;
    _lastDeptId = widget.session.chosenDepartmentId;
    _lastDept = widget.session.chosenDepartment;
    _lastLevel = widget.session.chosenLevel;
    setState(() => _loadingCourses = true);

    try {
      final catalogueCourses = await CatalogueService.instance.getCourses(
        departmentId: widget.session.chosenDepartmentId,
        departmentName: widget.session.chosenDepartment,
        level: widget.session.chosenLevel,
        institutionId: widget.session.chosenInstitutionId,
      );

      final items = catalogueCourses.map((c) => c.toClusterItem()).toList();

      if (mounted) {
        setState(() {
          _courses = items;
          _loadingCourses = false;
          if (_courses.isNotEmpty) {
            _selectedCourseCode = _courses.first.code;
          } else {
            _selectedCourseCode = null;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingCourses = false);
      }
    }

    // Load live shelves tailored to the student's selected university and courses
    await _loadLiveShelves();
  }

  Future<void> _loadLiveShelves() async {
    final instId = widget.session.chosenInstitutionId;
    if (instId.isEmpty) return;

    try {
      // Query live granted resources strictly for the student's chosen university
      final res = await SupabaseConfig.client
          .from('resources')
          .select('id, title, type, course_code_display, level, page_count, size_bytes, thumb_path, published_at')
          .eq('status', 'live')
          .eq('permission', 'granted')
          .eq('institution_id', instId)
          .order('published_at', ascending: false)
          .limit(40);

      final rawList = (res as List).map((row) {
        final r = row as Map<String, dynamic>;
        final rawType = r['type'] as String? ?? 'lecture_notes';
        final sizeBytes = r['size_bytes'] as int? ?? 1048576;
        final rawTitle = r['title'] as String? ?? 'Study Document';
        final courseCode = r['course_code_display'] as String? ?? '';
        final level = r['level'] as String? ?? '100';

        return PlixResource(
          id: r['id'] as String? ?? '',
          title: rawTitle,
          type: rawType,
          university: widget.session.chosenUniversity,
          mb: double.parse((sizeBytes / (1024 * 1024)).toStringAsFixed(2)),
          pages: r['page_count'] as int? ?? 1,
          by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
          courseCode: courseCode,
          level: level,
          status: 'live',
        );
      }).where((res) {
        // Exclude unsorted or unknown items
        final c = res.courseCode.toUpperCase();
        final t = res.title.toUpperCase();
        return !c.contains('UNSORTED') && !t.contains('UNSORTED') && !t.contains('UNKNOWN') && c.isNotEmpty;
      }).toList();

      if (rawList.isEmpty) {
        if (mounted) {
          setState(() {
            _forYouResources = [];
            _popularResources = [];
            _newResources = [];
          });
        }
        return;
      }

      // Identify student's active course codes and level digit
      final userCourseCodes = _courses.map((c) => c.code.replaceAll(' ', '').toUpperCase()).toSet();
      final userLevel = widget.session.chosenLevel.replaceAll(RegExp(r'[^0-9]'), '');

      // "For you": prioritize resources that belong to student's courses or level at their university
      final matchingCourses = rawList.where((r) {
        final norm = r.courseCode.replaceAll(' ', '').toUpperCase();
        return userCourseCodes.contains(norm);
      }).toList();

      final matchingLevel = rawList.where((r) {
        final norm = r.courseCode.replaceAll(' ', '').toUpperCase();
        if (userCourseCodes.contains(norm)) return false;
        return userLevel.isNotEmpty && r.level.startsWith(userLevel[0]);
      }).toList();

      final otherUniResources = rawList.where((r) {
        final norm = r.courseCode.replaceAll(' ', '').toUpperCase();
        final levelMatch = userLevel.isNotEmpty && r.level.startsWith(userLevel[0]);
        return !userCourseCodes.contains(norm) && !levelMatch;
      }).toList();

      final forYou = [...matchingCourses, ...matchingLevel, ...otherUniResources].take(10).toList();

      // "Popular this week": top materials from the student's university
      final popular = List<PlixResource>.from(rawList);
      final popularList = popular.take(10).toList();

      // "New": most recently published materials at student's university
      final newList = rawList.take(10).toList();

      if (mounted) {
        setState(() {
          _forYouResources = forYou;
          _popularResources = popularList;
          _newResources = newList;
        });
      }
    } catch (_) {
      // Offline or query failed: live shelves stay empty (no mock data)
    }
  }

  void _onToggleCourse(String code) {
    setState(() {
      if (_selectedCourseCode == code) {
        _selectedCourseCode = null;
      } else {
        _selectedCourseCode = code;
      }
    });
  }

  void _onSelectMaterial(PlixResource resource) {
    context.push('/explore/r/${resource.id}');
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    final selectedCourse = _selectedCourseCode != null
        ? _courses.cast<CourseClusterItem?>().firstWhere(
            (c) => c?.code == _selectedCourseCode,
            orElse: () => null,
          )
        : null;

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // Top App Bar Title: "Explore"
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Text(
                  'Explore',
                  style: PlixType.headlineLarge.copyWith(
                    color: px.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 32,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
            ),

            // Search Bar: "Course code or topic"
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                child: GestureDetector(
                  onTap: () => context.push(R.s31),
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(PlixRadius.card),
                      border: Border.all(
                        color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(
                          PhosphorIconsRegular.magnifyingGlass,
                          color: Color(0xFF767676),
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Course code or topic',
                          style: TextStyle(
                            fontSize: 16,
                            color: Color(0xFF767676),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Section Header: "Your courses"
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      'assets/images/illustrations/books-shelf-sticker.svg',
                      width: 52,
                      height: 32,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your courses',
                            style: PlixType.titleLarge.copyWith(
                              color: px.ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.session.chosenLevel} courses · ${widget.session.chosenUniversity}',
                            style: PlixType.bodySmall.copyWith(
                              color: px.inkMuted,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final query = _selectedCourseCode ?? widget.session.chosenDepartment;
                        context.push('${R.s31}?q=${Uri.encodeComponent(query)}');
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: px.ink,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'See all',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // The Course Cluster
            SliverToBoxAdapter(
              child: _loadingCourses
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _courses.isEmpty
                      ? _buildEmptyCoursesState(px)
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _buildCourseCluster(),
                        ),
            ),

            // Sub-courses transition (under selected course)
            SliverToBoxAdapter(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeInOutCubic,
                alignment: Alignment.topCenter,
                child: selectedCourse != null
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  selectedCourse.code,
                                  style: PlixType.headlineSmall.copyWith(
                                    color: px.ink,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 22,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                Text(
                                  selectedCourse.resourcesCount > 0
                                      ? '${selectedCourse.resources.length} resources'
                                      : 'Coming soon',
                                  style: PlixType.bodyMedium.copyWith(
                                    color: px.inkMuted,
                                    fontSize: 14,
                                    fontWeight: selectedCourse.resourcesCount > 0 ? FontWeight.normal : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            if (selectedCourse.resources.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: dark ? const Color(0xFF262626) : const Color(0xFFF9F9F9),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: dark ? Colors.white12 : Colors.black12),
                                ),
                                child: Column(
                                  children: [
                                    const Icon(PhosphorIconsRegular.clockAfternoon, size: 36, color: Color(0xFFA13C98)),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Coming soon',
                                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: px.ink),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'No public study materials published yet for ${selectedCourse.code}. Be the first to upload and share!',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 13, color: px.inkMuted),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ...selectedCourse.resources.map(
                                (res) => PlixMaterialCard(
                                  resource: res,
                                  onTap: () => _onSelectMaterial(res),
                                ),
                              ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),

            // Section: "For you"
            _buildShelfSection(
              title: 'For you',
              resources: _forYouResources,
              px: px,
            ),

            // Section: "Popular this week"
            _buildShelfSection(
              title: 'Popular this week',
              resources: _popularResources,
              px: px,
            ),

            // Section: "New"
            _buildShelfSection(
              title: 'New',
              resources: _newResources,
              px: px,
            ),

            // Bottom spacer for liquid glass dock
            const SliverToBoxAdapter(
              child: SizedBox(height: 130),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseCluster() {
    if (_courses.isEmpty) return const SizedBox.shrink();

    final c1 = _courses[0];
    final c2 = _courses.length > 1 ? _courses[1] : null;
    final c3 = _courses.length > 2 ? _courses[2] : null;

    return SizedBox(
      height: 236,
      child: Row(
        children: [
          // Left Tall Card
          Expanded(
            child: CourseClusterCard(
              item: c1,
              isTall: true,
              height: 236,
              isSelected: _selectedCourseCode == c1.code,
              onTap: () => _onToggleCourse(c1.code),
            ),
          ),
          if (c2 != null) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: CourseClusterCard(
                      item: c2,
                      height: 112,
                      isSelected: _selectedCourseCode == c2.code,
                      onTap: () => _onToggleCourse(c2.code),
                    ),
                  ),
                  if (c3 != null) ...[
                    const SizedBox(height: 12),
                    Expanded(
                      child: CourseClusterCard(
                        item: c3,
                        height: 112,
                        isSelected: _selectedCourseCode == c3.code,
                        onTap: () => _onToggleCourse(c3.code),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyCoursesState(PlixThemeData px) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        ),
        child: Column(
          children: [
            const Icon(PhosphorIconsRegular.bookOpen, size: 40, color: Color(0xFFA13C98)),
            const SizedBox(height: 12),
            Text(
              'No courses found for this level',
              style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'You can update your course or university anytime in the Me tab.',
              textAlign: TextAlign.center,
              style: PlixType.bodySmall.copyWith(color: px.inkMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShelfSection({
    required String title,
    required List<PlixResource> resources,
    required PlixThemeData px,
  }) {
    if (resources.isEmpty) return const SliverToBoxAdapter();

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: PlixType.titleLarge.copyWith(
                    color: px.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    letterSpacing: -0.4,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(R.s31),
                  style: TextButton.styleFrom(
                    foregroundColor: px.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'See all',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...resources.map(
              (res) => PlixMaterialCard(
                resource: res,
                onTap: () => _onSelectMaterial(res),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
