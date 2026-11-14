import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/session.dart';
import '../../data/mock_data.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';

/// S50 · Top Contributors Leaderboard (Image 4 from prototype)
/// Features the deep purple stage, spotlight beam, 3D animated podium steps
/// that shoot out with rapid spring bounce (1 first, then 2, then 3),
/// avatar drop & settle, and the white sheet with ranks 4 & 5.
class S50LeaderboardScreen extends StatefulWidget {
  const S50LeaderboardScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S50LeaderboardScreen> createState() => _S50LeaderboardScreenState();
}

class _S50LeaderboardScreenState extends State<S50LeaderboardScreen> with SingleTickerProviderStateMixin {
  int _activePeriod = 0; // 0 = This month, 1 = All time
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _animController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _animController.dispose();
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
    final list = _activePeriod == 0 ? MockData.monthLeaderboard : MockData.allTimeLeaderboard;
    final top1 = list.firstWhere((r) => r['rank'] == 1, orElse: () => list[0]);
    final top2 = list.firstWhere((r) => r['rank'] == 2, orElse: () => list[1]);
    final top3 = list.firstWhere((r) => r['rank'] == 3, orElse: () => list[2]);
    final rank4 = list.firstWhere((r) => r['rank'] == 4, orElse: () => list[3]);
    final rank5 = list.firstWhere((r) => r['rank'] == 5, orElse: () => list[4]);

    return Scaffold(
      backgroundColor: const Color(0xFF240A28), // Deep purple Orchid 900
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 110),
          child: Column(
            children: [
              // 1. The Stage: Conical Spotlight Beam, App Bar, Segmented Period, & Animated 3D Podium
              Stack(
                children: [
                  // Conical Spotlight Beam
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SpotlightBeamPainter(),
                    ),
                  ),

                  // Stage Content
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),
                        // Title bar: Top contributors + ⓘ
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
                        const SizedBox(height: 12),

                        // Segmented Period Switch: [ This month ] | [ All time ]
                        Center(
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF38123E),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildPeriodPill(0, 'This month'),
                                const SizedBox(width: 4),
                                _buildPeriodPill(1, 'All time'),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // The 3D Animated Podium with Staggered Spring Bounce
                        AnimatedBuilder(
                          animation: _animController,
                          builder: (context, _) {
                            return _buildAnimatedPodium(top1, top2, top3);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // 2. The White Sheet with Ranks 4 & 5 matching Image 4
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  children: [
                    // Handle Bar
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0E0E0),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Rank 4 Contributor Tile
                    _buildRankRow(rank4, 4),
                    const SizedBox(height: 8),

                    // Rank 5 Contributor Tile
                    _buildRankRow(rank5, 5),
                    const SizedBox(height: 16),

                    // Thank-You Wall Banner Card
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F7F8),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Text('📚', style: TextStyle(fontSize: 24)),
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodPill(int index, String label) {
    final isSelected = _activePeriod == index;
    return GestureDetector(
      onTap: () => _switchPeriod(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.black : const Color(0xFFD3B7D7),
          ),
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
    Map<String, dynamic> top1,
    Map<String, dynamic> top2,
    Map<String, dynamic> top3,
  ) {
    // Staggered shoot-out animations for blocks:
    // 1 starts at 0.0, 2 at 0.08, 3 at 0.16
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

    // Avatar drop & settle animation: starts at 0.35
    final avatarAnim = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.35, 0.95, curve: Curves.easeOutBack),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // 2nd Place (Left)
        Expanded(
          child: _buildPodiumColumn(
            item: top2,
            rank: 2,
            blockHeight: 150,
            topColor: const Color(0xFF8E3B95),
            faceColor: const Color(0xFF5E1B63),
            topPolygon: _PolygonType.left,
            blockAnimValue: anim2.value,
            avatarAnimValue: avatarAnim.value,
          ),
        ),
        const SizedBox(width: 4),

        // 1st Place (Center - Tallest)
        Expanded(
          child: _buildPodiumColumn(
            item: top1,
            rank: 1,
            blockHeight: 190,
            topColor: const Color(0xFFB565BD),
            faceColor: const Color(0xFF7A2580),
            topPolygon: _PolygonType.center,
            blockAnimValue: anim1.value,
            avatarAnimValue: avatarAnim.value,
          ),
        ),
        const SizedBox(width: 4),

        // 3rd Place (Right - Shortest)
        Expanded(
          child: _buildPodiumColumn(
            item: top3,
            rank: 3,
            blockHeight: 120,
            topColor: const Color(0xFF8E3B95),
            faceColor: const Color(0xFF5E1B63),
            topPolygon: _PolygonType.right,
            blockAnimValue: anim3.value,
            avatarAnimValue: avatarAnim.value,
          ),
        ),
      ],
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

    // Translation for block shoot-out from bottom
    final blockTranslateY = (1.0 - blockAnimValue) * 160.0;
    // Avatar drop from above with bounce
    final avatarTranslateY = (1.0 - avatarAnimValue) * -35.0;
    final avatarScale = 0.6 + 0.4 * avatarAnimValue;
    final avatarOpacity = avatarAnimValue.clamp(0.0, 1.0);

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
                    // Avatar Sticker
                    _buildAvatarSticker(person, size: rank == 1 ? 68 : 54),
                    const SizedBox(height: 6),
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
                    const SizedBox(height: 8),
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

                // Front Block Face
                Container(
                  height: blockHeight,
                  width: double.infinity,
                  color: faceColor,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Column(
                    children: [
                      // Large Rank Numeral
                      Text(
                        '$rank',
                        style: TextStyle(
                          fontSize: rank == 1 ? 46 : 34,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // University
                      Text(
                        uni,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE8C8EE),
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Helped count
                      Text(
                        'Helped $helped students',
                        textAlign: TextAlign.center,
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

  /// Builds sticker avatar with fruit/item emoji and styled background
  Widget _buildAvatarSticker(PlixProfile person, {required double size}) {
    Color bg;
    switch (person.colorId) {
      case 'coral':
      case 'apricot':
        bg = const Color(0xFFF87171); // Soft coral
        break;
      case 'teal':
        bg = const Color(0xFF2DD4BF); // Teal
        break;
      case 'sand':
        bg = const Color(0xFFD6C7A1); // Sand
        break;
      case 'butter':
        bg = const Color(0xFFFBBF24); // Butter
        break;
      case 'iris':
        bg = const Color(0xFF818CF8); // Iris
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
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
            // Rank Number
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

            // Contributor Avatar
            _buildAvatarSticker(person, size: 40),
            const SizedBox(width: 12),

            // Contributor Info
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

            // Points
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

/// Painter for the angled 3D top face of the podium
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
        // polygon(0 100%, 100% 100%, 90% 0, 10% 0)
        path.moveTo(0, size.height);
        path.lineTo(size.width, size.height);
        path.lineTo(size.width * 0.90, 0);
        path.lineTo(size.width * 0.10, 0);
        break;
      case _PolygonType.left:
        // polygon(0 100%, 100% 100%, 100% 0, 12% 0)
        path.moveTo(0, size.height);
        path.lineTo(size.width, size.height);
        path.lineTo(size.width, 0);
        path.lineTo(size.width * 0.12, 0);
        break;
      case _PolygonType.right:
        // polygon(0 100%, 100% 100%, 88% 0, 0 0)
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

/// Painter for the conical spotlight beam from top center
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

    // polygon(44% 0, 56% 0, 100% 100%, 0 100%)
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
