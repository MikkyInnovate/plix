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
import 'widgets/academic_picker_sheet.dart';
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
  bool _showAllCourses = false;
  String _lastDeptId = '';
  String _lastLevel = '';

  @override
  void initState() {
    super.initState();
    _loadLiveCatalogue();
    _loadLiveShelves();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (widget.session.chosenDepartmentId != _lastDeptId ||
        widget.session.chosenLevel != _lastLevel) {
      _loadLiveCatalogue();
    }
  }

  Future<void> _loadLiveCatalogue() async {
    _lastDeptId = widget.session.chosenDepartmentId;
    _lastLevel = widget.session.chosenLevel;
    setState(() => _loadingCourses = true);

    try {
      final catalogueCourses = await CatalogueService.instance.getCourses(
        departmentId: widget.session.chosenDepartmentId,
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
  }

  Future<void> _loadLiveShelves() async {
    try {
      final res = await SupabaseConfig.client
          .from('resources')
          .select('id, title, type, course_code_display, page_count, size_bytes, thumb_path, published_at')
          .eq('status', 'live')
          .eq('permission', 'granted')
          .order('published_at', ascending: false)
          .limit(10);

      final liveList = (res as List).map((row) {
        final r = row as Map<String, dynamic>;
        return PlixResource(
          id: r['id'] as String? ?? '',
          title: r['title'] as String? ?? 'Study Document',
          type: r['type'] as String? ?? 'past_questions',
          university: widget.session.chosenUniversity,
          mb: ((r['size_bytes'] as int? ?? 1048576) / (1024 * 1024)),
          pages: r['page_count'] as int? ?? 1,
          by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
          courseCode: r['course_code_display'] as String? ?? '',
          status: 'live',
        );
      }).toList();

      if (mounted) {
        setState(() {
          _forYouResources = liveList;
          _popularResources = liveList;
          _newResources = liveList;
        });
      }
    } catch (_) {
      // Offline or table not ready: live shelves stay empty (no mock data)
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

  void _openAcademicPicker() {
    AcademicPickerSheet.show(context, widget.session);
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
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Explore',
                      style: PlixType.headlineLarge.copyWith(
                        color: px.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 32,
                        letterSpacing: -0.8,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(PhosphorIconsRegular.slidersHorizontal, size: 22),
                      onPressed: _openAcademicPicker,
                      tooltip: 'Change University / Department / Level',
                    ),
                  ],
                ),
              ),
            ),

            // Academic Context Badge: University · Department · Level
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: GestureDetector(
                  onTap: _openAcademicPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF242424) : const Color(0xFFF0F0F0),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: dark ? Colors.white12 : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(PhosphorIconsFill.graduationCap, size: 18, color: Color(0xFFA13C98)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${widget.session.chosenDepartment} · ${widget.session.chosenLevel}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: px.ink,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(PhosphorIconsRegular.caretDown, size: 14, color: px.inkMuted),
                      ],
                    ),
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
                    if (_courses.length > 3)
                      TextButton(
                        onPressed: () {
                          setState(() => _showAllCourses = !_showAllCourses);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: px.ink,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: Text(
                          _showAllCourses ? 'Show less' : 'See all',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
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
    final rest = _courses.length > 3 ? _courses.sublist(3) : <CourseClusterItem>[];

    return Column(
      children: [
        // Primary 3-course layout
        SizedBox(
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
        ),

        // Extended courses when "See all" is expanded
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 300),
          crossFadeState: _showAllCourses && rest.isNotEmpty
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: rest.map((item) {
                final width = (MediaQuery.of(context).size.width - 52) / 2;
                return SizedBox(
                  width: width,
                  height: 112,
                  child: CourseClusterCard(
                    item: item,
                    height: 112,
                    isSelected: _selectedCourseCode == item.code,
                    onTap: () => _onToggleCourse(item.code),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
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
              'Pick a different department or level to view courses.',
              textAlign: TextAlign.center,
              style: PlixType.bodySmall.copyWith(color: px.inkMuted),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _openAcademicPicker,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFA13C98),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Change Department / Level'),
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
