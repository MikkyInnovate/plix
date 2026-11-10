import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/mock_data.dart';
import '../../router/routes.dart';

/// S02 · What are you studying?
/// B+ "Grid with art", 2-column grid with authentic subject stickers.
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

  void _onContinue() {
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

    final filteredSubjects = MockData.popularSubjects.where((s) {
      if (_searchQuery.isEmpty) return true;
      return s['name']!.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final isMaxReached = _selected.length >= 3;

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top App Bar / Back row for edit
            if (widget.isEdit)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 8),
                    Text('Interests', style: PlixType.titleLarge.copyWith(color: px.ink)),
                  ],
                ),
              )
            else
              const SizedBox(height: 16),

            // Question Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What are you studying?',
                    style: PlixType.headlineMedium.copyWith(
                      color: px.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Picks your freshers shelf and tunes search. You can pick up to 3.',
                    style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                  ),
                  const SizedBox(height: 16),

                  // Search Field
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: px.cardBg,
                      borderRadius: BorderRadius.circular(PlixRadius.card),
                      border: Border.all(color: px.searchBorder, width: 1),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Icon(PhosphorIconsRegular.magnifyingGlass, color: px.inkMuted, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: PlixType.bodyMedium.copyWith(color: px.ink),
                            decoration: InputDecoration(
                              hintText: 'Search subjects',
                              hintStyle: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          GestureDetector(
                            onTap: () => _searchController.clear(),
                            child: Icon(PhosphorIconsFill.xCircle, color: px.inkMuted, size: 18),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Sub-header: Popular / That's 3 / Results
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _searchQuery.isNotEmpty
                            ? 'Results for “$_searchQuery”'
                            : isMaxReached
                                ? 'That’s 3. Remove one to pick another.'
                                : 'Popular',
                        style: PlixType.labelMedium.copyWith(
                          color: isMaxReached ? px.primary : px.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${_selected.length} of 3',
                        style: PlixType.labelMedium.copyWith(
                          color: px.inkMuted,
                          fontFeatures: PlixType.tabular,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Subject Cards Grid
            Expanded(
              child: filteredSubjects.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(PhosphorIconsRegular.magnifyingGlass, size: 36, color: px.inkMuted),
                          const SizedBox(height: 12),
                          Text(
                            'No subject matches “$_searchQuery”',
                            style: PlixType.titleMedium.copyWith(color: px.ink),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Try a shorter word or pick a close field.',
                            style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 1.25,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: filteredSubjects.length,
                      itemBuilder: (context, index) {
                        final subject = filteredSubjects[index];
                        final name = subject['name']!;
                        final slug = subject['slug']!;
                        final isSelected = _selected.contains(name);
                        final isDisabled = !isSelected && isMaxReached;

                        final artPath = 'assets/images/illustrations/subjects/$slug${dark ? "-dark" : ""}.svg';

                        return GestureDetector(
                          onTap: isDisabled ? null : () => _toggleSubject(name),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            decoration: BoxDecoration(
                              color: px.cardBg,
                              borderRadius: BorderRadius.circular(PlixRadius.card),
                              border: Border.all(
                                color: isSelected ? px.primary : px.lineStrong,
                                width: isSelected ? 2.0 : 1.0,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: px.primary.withValues(alpha: 0.12),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Stack(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    SvgPicture.asset(
                                      artPath,
                                      width: 44,
                                      height: 44,
                                      placeholderBuilder: (_) => Icon(
                                        PhosphorIconsRegular.bookOpen,
                                        size: 36,
                                        color: px.primary,
                                      ),
                                    ),
                                    Text(
                                      name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: PlixType.titleSmall.copyWith(
                                        color: isDisabled ? px.inkMuted.withValues(alpha: 0.5) : px.ink,
                                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                if (isSelected)
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Icon(
                                      PhosphorIconsFill.checkCircle,
                                      color: px.primary,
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

            // Bottom action bar (Skip & Continue)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              decoration: BoxDecoration(
                color: px.ground,
                border: Border(top: BorderSide(color: px.hairline, width: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (!widget.isEdit)
                    TextButton(
                      onPressed: _onSkip,
                      child: Text(
                        'Skip',
                        style: PlixType.titleMedium.copyWith(color: px.inkMuted),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  ElevatedButton(
                    onPressed: _selected.isNotEmpty ? _onContinue : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: px.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: px.surfaceContainerLow,
                      disabledForegroundColor: px.inkMuted,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(PlixRadius.full),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      widget.isEdit ? 'Save' : 'Continue',
                      style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.w600),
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
