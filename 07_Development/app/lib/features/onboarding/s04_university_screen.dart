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
/// "Search first" with alphabet fast-scroll rail, crests, and near-black selected card.
class S04UniversityScreen extends StatefulWidget {
  const S04UniversityScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S04UniversityScreen> createState() => _S04UniversityScreenState();
}

class _S04UniversityScreenState extends State<S04UniversityScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<PlixUniversity> _allUnis = [];
  PlixUniversity? _selectedUni;
  String _searchQuery = '';

  static const Map<String, String> _crestMap = {
    'Addis Ababa University': 'aau',
    'Ahmadu Bello University, Zaria': 'abu',
    'Ain Shams University': 'asu',
    'Ashesi University': 'ashesi',
    'Babcock University': 'babcock',
    'Cairo University': 'cairo',
    'University of Cape Coast': 'ucc',
    'University of Cape Town': 'uct',
    'University of Dar es Salaam': 'udsm',
    'University of Delhi': 'du',
    'University of Ghana': 'ug',
    'University of Ibadan': 'ui',
    'University of Ilorin': 'unilorin',
    'University of Lagos': 'unilag',
    'University of Nairobi': 'uon',
    'University of Nigeria, Nsukka': 'unn',
    'Nnamdi Azikiwe University': 'unizik',
    'Obafemi Awolowo University, Ile-Ife': 'oau',
    'Peking University': 'pku',
    'University of Port Harcourt': 'uniport',
    'University of Pretoria': 'up',
    'University of Rwanda': 'ur',
    'Stellenbosch University': 'su',
    'Strathmore University': 'strathmore',
    'University of Toronto': 'uoft',
    'University of the Witwatersrand, Johannesburg': 'wits',
    'University of Zambia': 'unza',
    'Kenyatta University': 'ku',
    'Kwame Nkrumah University of Science and Technology': 'knust',
    'Lagos State University': 'lasu',
    'Lagos Business School': 'lbs',
    'Makerere University': 'mak',
  };

  static const List<String> _alphabet = [
    'A', 'B', 'C', 'D', 'F', 'G', 'I', 'K', 'L', 'M', 'N', 'O', 'P', 'R', 'S', 'T', 'U', 'W', 'Z'
  ];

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

      // Sort alphabetically by name
      unis.sort((a, b) => a.name.compareTo(b.name));

      setState(() {
        _allUnis = unis;
        final current = widget.session.chosenUniversity;
        if (current.isNotEmpty) {
          _selectedUni = unis.firstWhere(
            (u) => u.name == current || u.short == current,
            orElse: () => unis.first,
          );
        } else {
          _selectedUni = unis.firstWhere(
            (u) => u.name.contains('Obafemi Awolowo'),
            orElse: () => unis.first,
          );
        }
      });
    } catch (_) {
      // Fallback
      setState(() {
        _allUnis = [
          const PlixUniversity(name: 'Addis Ababa University', short: 'AAU', city: 'Addis Ababa', country: 'Ethiopia'),
          const PlixUniversity(name: 'Ahmadu Bello University, Zaria', short: 'ABU', city: 'Zaria', country: 'Nigeria'),
          const PlixUniversity(name: 'Ain Shams University', short: 'ASU', city: 'Cairo', country: 'Egypt'),
          const PlixUniversity(name: 'Ashesi University', short: 'Ashesi', city: 'Berekuso', country: 'Ghana'),
          const PlixUniversity(name: 'Babcock University', short: 'Babcock', city: 'Ilishan-Remo', country: 'Nigeria'),
          const PlixUniversity(name: 'University of Benin', short: 'UNIBEN', city: 'Benin City', country: 'Nigeria'),
          const PlixUniversity(name: 'Cairo University', short: 'Cairo', city: 'Giza', country: 'Egypt'),
          const PlixUniversity(name: 'University of Cape Coast', short: 'UCC', city: 'Cape Coast', country: 'Ghana'),
          const PlixUniversity(name: 'Nnamdi Azikiwe University', short: 'UNIZIK', city: 'Awka', country: 'Nigeria'),
          const PlixUniversity(name: 'Obafemi Awolowo University, Ile-Ife', short: 'OAU', city: 'Ile-Ife', country: 'Nigeria'),
          const PlixUniversity(name: 'Peking University', short: 'PKU', city: 'Beijing', country: 'China'),
          const PlixUniversity(name: 'University of Port Harcourt', short: 'UNIPORT', city: 'Port Harcourt', country: 'Nigeria'),
          const PlixUniversity(name: 'University of Pretoria', short: 'UP', city: 'Pretoria', country: 'South Africa'),
          const PlixUniversity(name: 'University of Rwanda', short: 'UR', city: 'Kigali', country: 'Rwanda'),
          const PlixUniversity(name: 'Stellenbosch University', short: 'SU', city: 'Stellenbosch', country: 'South Africa'),
          const PlixUniversity(name: 'Strathmore University', short: 'Strathmore', city: 'Nairobi', country: 'Kenya'),
          const PlixUniversity(name: 'University of Toronto', short: 'U of T', city: 'Toronto', country: 'Canada'),
          const PlixUniversity(name: 'University of Lagos', short: 'UNILAG', city: 'Lagos', country: 'Nigeria'),
          const PlixUniversity(name: 'University of Nigeria, Nsukka', short: 'UNN', city: 'Nsukka', country: 'Nigeria'),
        ];
        _selectedUni = _allUnis.firstWhere((u) => u.short == 'OAU', orElse: () => _allUnis.first);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToLetter(String letter) {
    HapticFeedback.selectionClick();
    final idx = _allUnis.indexWhere((u) => u.name.toUpperCase().startsWith(letter));
    if (idx != -1 && _scrollController.hasClients) {
      // Approximate height per row ~68dp
      final offset = (idx * 68.0).clamp(0.0, _scrollController.position.maxScrollExtent);
      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onSave() {
    final picked = _selectedUni?.name ?? 'Obafemi Awolowo University, Ile-Ife';
    widget.session.setChosenUniversity(picked);
    if (widget.isEdit) {
      context.pop();
    } else {
      context.go(widget.session.documentCount > 0 ? R.s10 : R.s30);
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    final filtered = _allUnis.where((u) {
      if (_searchQuery.isEmpty) return true;
      return u.name.toLowerCase().contains(_searchQuery) ||
          u.short.toLowerCase().contains(_searchQuery) ||
          u.city.toLowerCase().contains(_searchQuery) ||
          u.country.toLowerCase().contains(_searchQuery);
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
                    'Which university?',
                    style: PlixType.headlineLarge.copyWith(
                      color: px.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Used to rank results, never to hide any.',
                    style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontSize: 14),
                  ),
                  const SizedBox(height: 16),

                  // Search Field
                  TextField(
                    controller: _searchController,
                    style: PlixType.bodyMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Search universities',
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
                  const SizedBox(height: 8),
                  Text(
                    'Try UNILAG or a city',
                    style: TextStyle(color: px.inkMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),

            // Universities List + Alphabet Rail
            Expanded(
              child: Stack(
                children: [
                  ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 0, 36, 90),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final uni = filtered[index];
                      final isSelected = _selectedUni?.name == uni.name;
                      final crestKey = _crestMap[uni.name];

                      final meta = [
                        if (uni.short.isNotEmpty) uni.short,
                        if (uni.city.isNotEmpty) uni.city,
                        if (uni.country.isNotEmpty) uni.country,
                      ].join(' · ');

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedUni = uni),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF1C1B1F) : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                // Crest or Monogram Squircle
                                _buildCrest(crestKey, uni.name, isSelected, px),
                                const SizedBox(width: 14),

                                // Name & Meta
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        uni.name,
                                        style: TextStyle(
                                          color: isSelected ? Colors.white : px.ink,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        meta,
                                        style: TextStyle(
                                          color: isSelected ? Colors.white70 : px.inkMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Checkmark icon if selected
                                if (isSelected)
                                  const Icon(
                                    PhosphorIconsFill.checkCircle,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // Alphabet Fast-Scroll Rail along right edge
                  if (_searchQuery.isEmpty)
                    Positioned(
                      top: 0,
                      bottom: 80,
                      right: 4,
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: _alphabet.map((letter) {
                              return GestureDetector(
                                onTap: () => _scrollToLetter(letter),
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  child: Text(
                                    letter,
                                    style: TextStyle(
                                      color: px.inkMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Bottom Bar: Save Button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: _selectedUni != null ? _onSave : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCrest(String? crestKey, String name, bool isSelected, PlixThemeData px) {
    if (crestKey != null) {
      final assetPath = 'assets/images/crests/$crestKey.png';
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: isSelected ? const EdgeInsets.all(4) : EdgeInsets.zero,
        child: Image.asset(
          assetPath,
          width: 40,
          height: 40,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _buildMonogram(name, isSelected, px),
        ),
      );
    }
    return _buildMonogram(name, isSelected, px);
  }

  Widget _buildMonogram(String name, bool isSelected, PlixThemeData px) {
    final initials = name.split(' ').take(2).map((w) => w.isNotEmpty ? w[0] : '').join();
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isSelected ? Colors.white24 : px.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isSelected ? Colors.white30 : px.hairline),
      ),
      alignment: Alignment.center,
      child: Text(
        initials.isNotEmpty ? initials : 'U',
        style: TextStyle(
          color: isSelected ? Colors.white : px.ink,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }
}
