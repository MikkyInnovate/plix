import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';

/// S04 · Which university?
/// Version C "Search first" with university crests, monograms, and quick filter.
class S04UniversityScreen extends StatefulWidget {
  const S04UniversityScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S04UniversityScreen> createState() => _S04UniversityScreenState();
}

class _S04UniversityScreenState extends State<S04UniversityScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<PlixUniversity> _allUnis = [];
  PlixUniversity? _selectedUni;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadUniversities();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  Future<void> _loadUniversities() async {
    try {
      final jsonString = await rootBundle.loadString('assets/data/universities.json');
      final List<dynamic> list = jsonDecode(jsonString) as List<dynamic>;
      final unis = list.map((item) {
        return PlixUniversity(
          name: item['name'] as String,
          short: item['short'] as String? ?? '',
          city: item['city'] as String? ?? '',
          country: item['country'] as String? ?? '',
          aliases: (item['aliases'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
        );
      }).toList();

      setState(() {
        _allUnis = unis;
        final current = widget.session.chosenUniversity;
        if (current.isNotEmpty) {
          _selectedUni = unis.firstWhere(
            (u) => u.name == current || u.short == current,
            orElse: () => unis.first,
          );
        } else {
          _selectedUni = unis.firstWhere((u) => u.short == 'UNILAG', orElse: () => unis.first);
        }
      });
    } catch (e) {
      // Fallback in case of asset read delay
      setState(() {
        _allUnis = const [
          PlixUniversity(name: 'University of Lagos', short: 'UNILAG', city: 'Lagos', country: 'Nigeria', aliases: ['akoka']),
          PlixUniversity(name: 'University of Ibadan', short: 'UI', city: 'Ibadan', country: 'Nigeria'),
          PlixUniversity(name: 'Obafemi Awolowo University, Ile-Ife', short: 'OAU', city: 'Ile-Ife', country: 'Nigeria', aliases: ['ife']),
          PlixUniversity(name: 'University of Nigeria, Nsukka', short: 'UNN', city: 'Nsukka', country: 'Nigeria'),
          PlixUniversity(name: 'Ahmadu Bello University, Zaria', short: 'ABU', city: 'Zaria', country: 'Nigeria'),
          PlixUniversity(name: 'Covenant University', short: 'CU', city: 'Ota', country: 'Nigeria'),
          PlixUniversity(name: 'University of Ghana', short: 'UG', city: 'Accra', country: 'Ghana', aliases: ['legon']),
          PlixUniversity(name: 'University of Nairobi', short: 'UoN', city: 'Nairobi', country: 'Kenya'),
          PlixUniversity(name: 'University of the Witwatersrand, Johannesburg', short: 'Wits', city: 'Johannesburg', country: 'South Africa'),
        ];
        _selectedUni = _allUnis.first;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onContinue() {
    final pickedName = _selectedUni?.name ?? 'University of Lagos';
    widget.session.completeOnboarding(
      subjects: widget.session.chosenSubjects,
      lookingFor: widget.session.chosenLookingFor,
      university: pickedName,
    );

    if (widget.isEdit) {
      context.pop();
    } else {
      // Per landing rule: First launch -> S02-S04 -> Explore (S30) if no documents, or Library (S10)
      context.go(widget.session.documentCount > 0 ? R.s10 : R.s30);
    }
  }

  void _onSkip() {
    widget.session.completeOnboarding(
      subjects: widget.session.chosenSubjects,
      lookingFor: widget.session.chosenLookingFor,
      university: 'UNILAG',
    );
    context.go(R.s30);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    final filteredUnis = _allUnis.where((u) {
      if (_searchQuery.isEmpty) return true;
      final matchName = u.name.toLowerCase().contains(_searchQuery);
      final matchShort = u.short.toLowerCase().contains(_searchQuery);
      final matchCity = u.city.toLowerCase().contains(_searchQuery);
      final matchCountry = u.country.toLowerCase().contains(_searchQuery);
      final matchAliases = u.aliases.any((a) => a.toLowerCase().contains(_searchQuery));
      return matchName || matchShort || matchCity || matchCountry || matchAliases;
    }).toList();

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top navigation row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
                    onPressed: () => context.pop(),
                  ),
                  if (widget.isEdit) ...[
                    const SizedBox(width: 8),
                    Text('Interests', style: PlixType.titleLarge.copyWith(color: px.ink)),
                  ],
                ],
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Which university?',
                    style: PlixType.headlineMedium.copyWith(
                      color: px.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Used to rank results, never to hide any. You can change this any time in Me.',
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
                              hintText: 'Search universities',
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
                  if (_searchQuery.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text(
                        'Try UNILAG or a city',
                        style: PlixType.labelSmall.copyWith(color: px.inkMuted),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // University List
            Expanded(
              child: filteredUnis.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(PhosphorIconsRegular.graduationCap, size: 36, color: px.inkMuted),
                          const SizedBox(height: 12),
                          Text(
                            'No university matches “$_searchQuery”',
                            style: PlixType.titleMedium.copyWith(color: px.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Not listed? You can still use “$_searchQuery”.',
                            style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _selectedUni = PlixUniversity(
                                  name: _searchController.text.trim(),
                                  short: '',
                                  city: 'Custom',
                                  country: 'Campus',
                                );
                              });
                            },
                            child: Text('Use “${_searchController.text.trim()}”'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredUnis.length,
                      itemBuilder: (context, index) {
                        final uni = filteredUnis[index];
                        final isSelected = _selectedUni?.name == uni.name;

                        // Crest or Monogram
                        final initials = uni.short.isNotEmpty
                            ? uni.short
                            : uni.name.split(' ').take(2).map((w) => w.isNotEmpty ? w[0] : '').join();

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _selectedUni = uni;
                              });
                            },
                            borderRadius: BorderRadius.circular(PlixRadius.card),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: px.cardBg,
                                borderRadius: BorderRadius.circular(PlixRadius.card),
                                border: Border.all(
                                  color: isSelected ? px.primary : px.hairline,
                                  width: isSelected ? 2.0 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Monogram / Crest Tile
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? px.primaryContainer
                                          : px.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(PlixRadius.small),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      initials,
                                      style: PlixType.titleSmall.copyWith(
                                        color: isSelected ? px.primary : px.ink,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          uni.name,
                                          style: PlixType.titleSmall.copyWith(
                                            color: px.ink,
                                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          uni.subtitle,
                                          style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(
                                      PhosphorIconsFill.checkCircle,
                                      color: px.primary,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Confirm selection row if selected
            if (_selectedUni != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: px.primaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(PlixRadius.card),
                  border: Border.all(color: px.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(PhosphorIconsRegular.graduationCap, color: px.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your university: ${_selectedUni!.displayName}',
                        style: PlixType.labelMedium.copyWith(
                          color: px.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(PhosphorIconsRegular.x, size: 16, color: px.primary),
                      onPressed: () => setState(() => _selectedUni = null),
                      tooltip: 'Clear',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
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
                    onPressed: _selectedUni != null ? _onContinue : null,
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
