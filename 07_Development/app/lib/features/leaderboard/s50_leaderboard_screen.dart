import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// S50 · Top Contributors Leaderboard (Image 1, 2, 4, 7 from prototype)
/// - Surrounding area of bottom app bar is pure white.
/// - Tab toggle fills horizontal width, styled with white selected pill & greyish-white background.
/// - 3D animated podium shoots out (1 first, then 2, then 3) with rapid spring bounce.
/// - Bottom sheet is draggable/scrollable to fill the whole viewport (Image 7).
/// - "Share your notes" thank-you wall banner is pinned/fixed above the bottom app bar.
class S50LeaderboardScreen extends StatefulWidget {
  const S50LeaderboardScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S50LeaderboardScreen> createState() => _S50LeaderboardScreenState();
}

class _S50LeaderboardScreenState extends State<S50LeaderboardScreen> with SingleTickerProviderStateMixin {
  int _activePeriod = 0; // 0 = This month, 1 = All time
  late final AnimationController _animController;
  final DraggableScrollableController _sheetController = DraggableScrollableController();

  List<Map<String, dynamic>> _liveLeaderboard = [];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _animController.forward(from: 0.0);
    _loadLiveLeaderboard();
  }

  Future<void> _loadLiveLeaderboard() async {
    try {
      final res = await Supabase.instance.client
          .from('profiles')
          .select()
          .order('points', ascending: false)
          .limit(50);

      final items = <Map<String, dynamic>>[];
      int rank = 1;
      for (final row in (res as List)) {
        final map = row as Map<String, dynamic>;
        final handle = (map['tag'] ?? map['handle'] ?? '@contributor').toString();
        final emoji = (map['emoji'] ?? '🐝').toString();
        final colorId = (map['colour_id'] ?? map['color_id'] ?? 'butter').toString();
        final uni = (map['university'] ?? '').toString();
        final points = (map['points'] as num?)?.toInt() ?? 0;
        final helped = (map['helped_count'] as num?)?.toInt() ?? 0;

        items.add({
          'person': PlixProfile(
            handle: handle.startsWith('@') ? handle : '@$handle',
            emoji: emoji,
            colorId: colorId,
            university: uni,
            points: points,
            helpedCount: helped,
          ),
          'university': uni,
          'points': points,
          'helped': helped,
          'rank': rank++,
        });
      }

      if (mounted) {
        setState(() {
          _liveLeaderboard = items;
        });
        _animController.forward(from: 0.0);
      }
    } catch (_) {
      // Fallback
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void _switchPeriod(int index) {
    if (_activePeriod == index) return;
    setState(() {
      _activePeriod = index;
    });
    _animController.forward(from: 0.0);
  }

  void _openProfile(String handle) {
    final clean = handle.replaceAll('@', '');
    context.push('/leaderboard/profile/$clean');
  }

  @override
  Widget build(BuildContext context) {
    final list = _liveLeaderboard;
    final top1 = list.isNotEmpty ? list[0] : null;
    final top2 = list.length >= 2 ? list[1] : null;
    final top3 = list.length >= 3 ? list[2] : null;
    final restRanks = list.length >= 4 ? list.sublist(3) : <Map<String, dynamic>>[];

    // Calculate dynamic safe clearance above the floating Liquid Glass Navigation Dock:
    // PlixNavDock has bottom padding: (gestureBand + 12.0) and capsule height: 68.0 dp.
    // navBarTop = gestureBand + 80.0.
    final viewPaddingBottom = MediaQuery.viewPaddingOf(context).bottom;
    final gestureBand = viewPaddingBottom > 16.0 ? viewPaddingBottom : 16.0;
    final navBarTop = gestureBand + 80.0;
    final bannerBottom = navBarTop + 12.0;
    final listBottomPadding = bannerBottom + 74.0;

    return Scaffold(
      backgroundColor: Colors.white, // Blends white around and behind bottom app bar
      body: Stack(
        children: [
          // 1. Top Background: Deep Purple Stage (Orchid 900)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: MediaQuery.of(context).size.height * 0.36,
            child: Container(
              color: const Color(0xFF240A28),
              child: Stack(
                children: [
                  // Conical Spotlight Beam
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SpotlightBeamPainter(),
                    ),
                  ),

                  // Stage Content: App Bar, Full-Width Toggle, & 3D Podium
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 8),
                          // App Bar: Top contributors + ⓘ (navigates to S51)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Top contributors',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  PhosphorIconsRegular.info,
                                  color: Colors.white,
                                  size: 22,
                                ),
                                tooltip: 'How points work',
                                onPressed: () => context.push(R.s51),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Full-Width Segmented Period Toggle (Image 2)
                          Container(
                            height: 46,
                            padding: const EdgeInsets.all(3.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8E8ED), // Greyish-white
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                Expanded(child: _buildFullWidthPeriodPill(0, 'This month')),
                                Expanded(child: _buildFullWidthPeriodPill(1, 'All time')),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 3D Animated Podium or Clean Zero-State
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 24),
                              child: list.isEmpty
                                  ? _buildEmptyLeaderboardState()
                                  : AnimatedBuilder(
                                      animation: _animController,
                                      builder: (context, _) {
                                        return _buildAnimatedPodium(top1, top2, top3);
                                      },
                                    ),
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

          // 2. Expandable / Scrollable White Bottom Sheet (Image 1, 7)
          // Fills the whole viewport when dragged/scrolled up!
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.38,
            minChildSize: 0.36,
            maxChildSize: 1.0,
            snap: true,
            snapSizes: const [0.38, 1.0],
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 10,
                      offset: Offset(0, -3),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Scrollable List of Ranks (4, 5, 6, 7, 8, 9, 10, 11...)
                    ListView.builder(
                      controller: scrollController,
                      // Bottom padding keeps items from being obscured by sticky banner & bottom dock
                      padding: EdgeInsets.fromLTRB(16, 12, 16, listBottomPadding),
                      itemCount: restRanks.isEmpty ? 2 : restRanks.length + 1, // +1 for the handle bar
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          // Handle Bar
                          return Center(
                            child: Container(
                              width: 44,
                              height: 4.5,
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCDCDC),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          );
                        }
                        if (restRanks.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                            child: Center(
                              child: Text(
                                'Be the first to share notes and join the thank-you wall!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        }
                        final item = restRanks[index - 1];
                        final rank = item['rank'] as int;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildRankRow(item, rank),
                        );
                      },
                    ),

                    // Fixed "Share your notes to join the thank-you wall" Banner (Image 1, 7)
                    // Sticky above the bottom navigation app bar!
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: bannerBottom,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F7F8),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFEEEEEE)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0A000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              'assets/images/illustrations/s50-guest.svg',
                              width: 36,
                              height: 28,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Share your notes to join the thank-you wall.',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1F1F1F),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => context.go(R.s10),
                              child: const Text(
                                'Go to Library',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF9A4B9F),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Full-width period pill matching Image 2:
  /// - Fills its horizontal axis
  /// - White active pill with bold dark text
  /// - Greyish-white unselected tab
  Widget _buildFullWidthPeriodPill(int index, String label) {
    final isSelected = _activePeriod == index;
    return GestureDetector(
      onTap: () => _switchPeriod(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(21),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 4,
                    offset: Offset(0, 1.5),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? const Color(0xFF1E1E1E) : const Color(0xFF555555),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyLeaderboardState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                PhosphorIconsFill.trophy,
                color: Color(0xFFFFD54F),
                size: 32,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No contributors yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Share your notes and study materials to earn points and claim the #1 spot on the podium!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the 3-column podium with rapid staggered spring bounce:
  /// - 1 shoots out first
  /// - 2 shoots out second
  /// - 3 shoots out third
  /// with visible bounce (Curves.easeOutBack), then avatars drop and settle!
  Widget _buildAnimatedPodium(
    Map<String, dynamic>? top1,
    Map<String, dynamic>? top2,
    Map<String, dynamic>? top3,
  ) {
    final anim1 = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.60, curve: Curves.easeOutBack),
    );
    final anim2 = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.08, 0.68, curve: Curves.easeOutBack),
    );
    final anim3 = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.16, 0.76, curve: Curves.easeOutBack),
    );

    final avatarAnim = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.35, 0.95, curve: Curves.easeOutBack),
    );

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: MediaQuery.of(context).size.width - 32,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // 2nd Place (Left)
            Expanded(
              child: top2 != null
                  ? _buildPodiumColumn(
                      item: top2,
                      rank: 2,
                      blockHeight: 110,
                      topColor: const Color(0xFF8E3B95),
                      faceColor: const Color(0xFF5E1B63),
                      topPolygon: _PolygonType.left,
                      blockAnimValue: anim2.value,
                      avatarAnimValue: avatarAnim.value,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 4),

            // 1st Place (Center - Tallest)
            Expanded(
              child: top1 != null
                  ? _buildPodiumColumn(
                      item: top1,
                      rank: 1,
                      blockHeight: 145,
                      topColor: const Color(0xFFB565BD),
                      faceColor: const Color(0xFF7A2580),
                      topPolygon: _PolygonType.center,
                      blockAnimValue: anim1.value,
                      avatarAnimValue: avatarAnim.value,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 4),

            // 3rd Place (Right - Shortest)
            Expanded(
              child: top3 != null
                  ? _buildPodiumColumn(
                      item: top3,
                      rank: 3,
                      blockHeight: 85,
                      topColor: const Color(0xFF8E3B95),
                      faceColor: const Color(0xFF5E1B63),
                      topPolygon: _PolygonType.right,
                      blockAnimValue: anim3.value,
                      avatarAnimValue: avatarAnim.value,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPodiumColumn({
    required Map<String, dynamic> item,
    required int rank,
    required double blockHeight,
    required Color topColor,
    required Color faceColor,
    required _PolygonType topPolygon,
    required double blockAnimValue,
    required double avatarAnimValue,
  }) {
    final person = item['person'] as PlixProfile;
    final uni = item['university'] as String;
    final pts = item['points'] as int;
    final helped = item['helped'] as int;

    final blockTranslateY = (1.0 - blockAnimValue) * 160.0;
    final avatarTranslateY = (1.0 - avatarAnimValue) * -35.0;
    final avatarScale = 0.6 + 0.4 * avatarAnimValue;
    final avatarOpacity = avatarAnimValue.clamp(0.0, 1.0);

    // Illustrated icon slant/tilt a bit to the left (counter-clockwise)
    final tiltAngle = rank == 1
        ? -9.0 * math.pi / 180
        : (rank == 2 ? -7.5 * math.pi / 180 : -6.5 * math.pi / 180);

    return GestureDetector(
      onTap: () => _openProfile(person.handle),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Floating Avatar & Info above podium
          Transform.translate(
            offset: Offset(0, avatarTranslateY),
            child: Transform.scale(
              scale: avatarScale,
              child: Opacity(
                opacity: avatarOpacity,
                child: Column(
                  children: [
                    // Illustrated icon tilted slightly to the left
                    Transform.rotate(
                      angle: tiltAngle,
                      child: _buildAvatarSticker(person, size: rank == 1 ? 66 : 52),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Thank you,',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFE8C8EE),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      person.handle,
                      style: TextStyle(
                        fontSize: rank == 1 ? 16 : 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '$pts pts',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
          ),

          // 3D Podium Block that shoots up
          Transform.translate(
            offset: Offset(0, blockTranslateY),
            child: Column(
              children: [
                // Angled Bevel Top Face
                CustomPaint(
                  size: const Size(double.infinity, 16),
                  painter: _PodiumTopFacePainter(
                    color: topColor,
                    type: topPolygon,
                  ),
                ),

                // Front Block Face (centered text so rank, uni, and helped are fully visible)
                Container(
                  height: blockHeight,
                  width: double.infinity,
                  color: faceColor,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Large Rank Numeral
                      Text(
                        '$rank',
                        style: TextStyle(
                          fontSize: rank == 1 ? 38 : 30,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        uni,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE8C8EE),
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Helped $helped students',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFFE8C8EE),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarSticker(PlixProfile person, {required double size}) {
    Color bg;
    switch (person.colorId) {
      case 'coral':
      case 'apricot':
        bg = const Color(0xFFF87171);
        break;
      case 'teal':
        bg = const Color(0xFF2DD4BF);
        break;
      case 'sand':
        bg = const Color(0xFFD6C7A1);
        break;
      case 'butter':
        bg = const Color(0xFFFBBF24);
        break;
      case 'iris':
        bg = const Color(0xFF818CF8);
        break;
      default:
        bg = const Color(0xFFF87171);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        person.emoji,
        style: TextStyle(fontSize: size * 0.52),
      ),
    );
  }

  Widget _buildRankRow(Map<String, dynamic> item, int rank) {
    final person = item['person'] as PlixProfile;
    final uni = item['university'] as String;
    final pts = item['points'] as int;
    final helped = item['helped'] as int;

    return GestureDetector(
      onTap: () => _openProfile(person.handle),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF757575),
                ),
              ),
            ),
            const SizedBox(width: 8),

            _buildAvatarSticker(person, size: 40),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      text: 'Thank you, ',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF757575),
                      ),
                      children: [
                        TextSpan(
                          text: person.handle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$uni · Helped $helped students',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF757575),
                    ),
                  ),
                ],
              ),
            ),

            Text(
              '$pts pts',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _PolygonType { left, center, right }

class _PodiumTopFacePainter extends CustomPainter {
  _PodiumTopFacePainter({required this.color, required this.type});

  final Color color;
  final _PolygonType type;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    switch (type) {
      case _PolygonType.center:
        path.moveTo(0, size.height);
        path.lineTo(size.width, size.height);
        path.lineTo(size.width * 0.90, 0);
        path.lineTo(size.width * 0.10, 0);
        break;
      case _PolygonType.left:
        path.moveTo(0, size.height);
        path.lineTo(size.width, size.height);
        path.lineTo(size.width, 0);
        path.lineTo(size.width * 0.12, 0);
        break;
      case _PolygonType.right:
        path.moveTo(0, size.height);
        path.lineTo(size.width, size.height);
        path.lineTo(size.width * 0.88, 0);
        path.lineTo(0, 0);
        break;
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SpotlightBeamPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x1FFFFFFF),
          Color(0x05FFFFFF),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(size.width * 0.44, 0);
    path.lineTo(size.width * 0.56, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
