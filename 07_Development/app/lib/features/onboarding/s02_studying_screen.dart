import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';

/// S02 · What are you studying?
/// Grid with art, 10 popular cards, instant search, near-black selected card.
class S02StudyingScreen extends StatefulWidget {
  const S02StudyingScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S02StudyingScreen> createState() => _S02StudyingScreenState();
}

class _S02StudyingScreenState extends State<S02StudyingScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _selected = [];
  String _searchQuery = '';

  static const List<Map<String, String>> _popularCourses = [
    {'name': 'Computer Science', 'slug': 'computer-science'},
    {'name': 'Medicine and Surgery', 'slug': 'medicine-and-surgery'},
    {'name': 'Law', 'slug': 'law'},
    {'name': 'Economics', 'slug': 'economics'},
    {'name': 'Accounting', 'slug': 'accounting'},
    {'name': 'Nursing', 'slug': 'nursing'},
    {'name': 'Pharmacy', 'slug': 'pharmacy'},
    {'name': 'Biochemistry', 'slug': 'biochemistry'},
    {'name': 'Mass Communication', 'slug': 'mass-communication'},
    {'name': 'Mechanical Engineering', 'slug': 'mechanical-engineering'},
    {'name': 'Electrical Engineering', 'slug': 'electrical-engineering'},
    {'name': 'Civil Engineering', 'slug': 'civil-engineering'},
    {'name': 'Architecture', 'slug': 'architecture'},
    {'name': 'Microbiology', 'slug': 'microbiology'},
    {'name': 'Political Science', 'slug': 'political-science'},
    {'name': 'Philosophy', 'slug': 'philosophy'},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.session.chosenSubjects.isNotEmpty) {
      _selected.addAll(widget.session.chosenSubjects.take(3));
    }
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSubject(String name) {
    setState(() {
      if (_selected.contains(name)) {
        _selected.remove(name);
      } else {
        if (_selected.length < 3) {
          _selected.add(name);
        }
      }
    });
  }

  void _onSave() {
    widget.session.setChosenSubjects(_selected.isNotEmpty ? _selected : ['Computer Science']);
    if (widget.isEdit) {
      context.pop();
    } else {
      context.push(R.s03);
    }
  }

  void _onSkip() {
    context.push(R.s03);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    final filtered = _popularCourses.where((c) {
      if (_searchQuery.isEmpty) return true;
      return c['name']!.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Interests',
                    style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),

            // Header Section
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What are you studying?',
                    style: PlixType.headlineLarge.copyWith(
                      color: px.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pick your course. We’ll show matching notes first.',
                    style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontSize: 14),
                  ),
                  const SizedBox(height: 16),

                  // Search Field
                  TextField(
                    controller: _searchController,
                    style: PlixType.bodyMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Search courses',
                      hintStyle: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                      prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass, color: px.inkMuted, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? GestureDetector(
                              onTap: () => _searchController.clear(),
                              child: Icon(PhosphorIconsFill.xCircle, color: px.inkMuted, size: 18),
                            )
                          : null,
                      filled: true,
                      fillColor: px.cardBg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: px.hairline, width: 1.2),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: px.hairline, width: 1.2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: px.ink, width: 1.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section Title: "Popular"
                  Text(
                    _searchQuery.isNotEmpty ? 'Results' : 'Popular',
                    style: TextStyle(
                      color: px.inkMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),

            // Grid of Course Cards
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(PhosphorIconsRegular.magnifyingGlass, size: 36, color: px.inkMuted),
                          const SizedBox(height: 12),
                          Text(
                            'No course matches “$_searchQuery”',
                            style: PlixType.titleMedium.copyWith(color: px.ink),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 1.62,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final course = filtered[index];
                        final name = course['name']!;
                        final slug = course['slug']!;
                        final isSelected = _selected.contains(name);

                        final artPath = 'assets/images/illustrations/subjects/$slug${dark ? "-dark" : ""}.svg';

                        return GestureDetector(
                          onTap: () => _toggleSubject(name),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF1C1B1F) : px.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(16),
                              border: isSelected ? null : Border.all(color: px.hairline),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.15),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : null,
                            ),
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                            child: Stack(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SvgPicture.asset(
                                      artPath,
                                      width: 36,
                                      height: 36,
                                      placeholderBuilder: (_) => Icon(
                                        PhosphorIconsRegular.bookOpen,
                                        size: 30,
                                        color: isSelected ? Colors.white : px.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isSelected ? Colors.white : px.ink,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                                if (isSelected)
                                  const Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Icon(
                                      PhosphorIconsFill.checkCircle,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Bottom Bar: Save Button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: widget.isEdit ? MainAxisAlignment.end : MainAxisAlignment.spaceBetween,
                children: [
                  if (!widget.isEdit)
                    TextButton(
                      onPressed: _onSkip,
                      child: Text('Skip', style: TextStyle(color: px.inkMuted, fontSize: 15)),
                    ),
                  ElevatedButton(
                    onPressed: _selected.isNotEmpty ? _onSave : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: px.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                    ),
                    child: Text(
                      widget.isEdit ? 'Save' : 'Continue',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
