import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/mock_data.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import 'widgets/course_cluster_card.dart';
import 'widgets/plix_material_card.dart';

/// S30 · Explore Home Screen (matching prototype Images 1, 2, 3, 4).
class S30ExploreScreen extends StatefulWidget {
  const S30ExploreScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S30ExploreScreen> createState() => _S30ExploreScreenState();
}

class _S30ExploreScreenState extends State<S30ExploreScreen> {
  // Currently selected course code from the cluster (null if none selected)
  String? _selectedCourseCode = 'STA 301'; // Default selected to showcase the sub-courses per Image 1
  bool _showAllCourses = false;

  void _onToggleCourse(String code) {
    setState(() {
      if (_selectedCourseCode == code) {
        _selectedCourseCode = null; // Toggle off if clicked again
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

    final courses = MockData.yourCourses;
    final csc = courses.firstWhere((c) => c.code == 'CSC 301');
    final sta = courses.firstWhere((c) => c.code == 'STA 301');
    final eco = courses.firstWhere((c) => c.code == 'ECO 301');
    final mcb = courses.firstWhere((c) => c.code == 'MCB 301');
    final chm = courses.firstWhere((c) => c.code == 'CHM 301');

    final selectedCourse = _selectedCourseCode != null
        ? courses.cast<CourseClusterItem?>().firstWhere(
            (c) => c?.code == _selectedCourseCode,
            orElse: () => null,
          )
        : null;

    final forYouResources = MockData.exploreShelves['foryou'] ?? [];
    final popularResources = MockData.exploreShelves['popular'] ?? [];
    final newResources = MockData.exploreShelves['newest'] ?? [];

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // Top App Bar Title: "Explore" (matching Images 1, 2, 3, 4)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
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
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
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
                        Icon(
                          PhosphorIconsRegular.magnifyingGlass,
                          color: const Color(0xFF767676),
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Course code or topic',
                          style: TextStyle(
                            fontSize: 16,
                            color: const Color(0xFF767676),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Section Header: "Your courses" with books illustration
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    // Books illustration sticker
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
                            'Part 3 courses, shared by students',
                            style: PlixType.bodySmall.copyWith(
                              color: px.inkMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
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

            // The Course Cluster (Images 1, 4)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    // Main 3-course cluster (CSC tall left, STA/ECO stacked right)
                    SizedBox(
                      height: 236,
                      child: Row(
                        children: [
                          // Left Tall Card: CSC 301
                          Expanded(
                            child: CourseClusterCard(
                              item: csc,
                              isTall: true,
                              height: 236,
                              isSelected: _selectedCourseCode == csc.code,
                              onTap: () => _onToggleCourse(csc.code),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Right Column: STA 301 (top) & ECO 301 (bottom)
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(
                                  child: CourseClusterCard(
                                    item: sta,
                                    height: 112,
                                    isSelected: _selectedCourseCode == sta.code,
                                    onTap: () => _onToggleCourse(sta.code),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: CourseClusterCard(
                                    item: eco,
                                    height: 112,
                                    isSelected: _selectedCourseCode == eco.code,
                                    onTap: () => _onToggleCourse(eco.code),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Additional courses when "See all" is expanded (Image 4)
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 300),
                      crossFadeState: _showAllCourses
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      firstChild: const SizedBox.shrink(),
                      secondChild: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: CourseClusterCard(
                                item: mcb,
                                height: 112,
                                isSelected: _selectedCourseCode == mcb.code,
                                onTap: () => _onToggleCourse(mcb.code),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: CourseClusterCard(
                                item: chm,
                                height: 112,
                                isSelected: _selectedCourseCode == chm.code,
                                onTap: () => _onToggleCourse(chm.code),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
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
                            // Header: Course code + resources count (Image 1)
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
                                  '${selectedCourse.resources.length} resources',
                                  style: PlixType.bodyMedium.copyWith(
                                    color: px.inkMuted,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Material cards list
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

            // Section: "For you" (Images 3, 4)
            _buildShelfSection(
              title: 'For you',
              resources: forYouResources,
              px: px,
            ),

            // Section: "Popular this week" (Images 2, 3)
            _buildShelfSection(
              title: 'Popular this week',
              resources: popularResources,
              px: px,
            ),

            // Section: "New" (Image 2)
            _buildShelfSection(
              title: 'New',
              resources: newResources,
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

  Widget _buildShelfSection({
    required String title,
    required List<PlixResource> resources,
    required PlixThemeData px,
  }) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Shelf title + See all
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

            // List of materials in vertical sequence (Images 2, 3)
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
