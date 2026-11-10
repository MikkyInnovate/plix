import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// S51 · How points work
class S51HowPointsWorkScreen extends StatelessWidget {
  const S51HowPointsWorkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('How points work', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Rule 1 Card: 1 point = 5 students
            _buildCard(
              icon: PhosphorIconsRegular.users,
              title: '1 point for every 5 students helped',
              body: 'When 5 distinct students open and read your published notes, you earn 1 point on the campus leaderboard.',
              px: px,
            ),
            const SizedBox(height: 14),

            // Rule 2 Card: Fair Play
            _buildCard(
              icon: PhosphorIconsRegular.shieldCheck,
              title: 'Fair play & zero AI manipulation',
              body: 'Self-opens don’t count, and open farms are detected. Points are server-calculated and cannot be bought or faked.',
              px: px,
            ),
            const SizedBox(height: 14),

            // Rule 3 Card: Free Community Library
            _buildCard(
              icon: PhosphorIconsRegular.heart,
              title: 'No paywalls, no ads',
              body: 'All study material is free forever. No student is ever locked out of exam materials or forced to subscribe.',
              px: px,
            ),
            const SizedBox(height: 14),

            // Rule 4 Card: Earned app icons
            _buildCard(
              icon: PhosphorIconsRegular.trophy,
              title: 'Earned app icons',
              body: 'Milestones unlock alternate app launcher icons (Peek, Blep, Wink, Dog ear, Chill, Aww). Icons are earned through real contribution, never bought.',
              px: px,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String title,
    required String body,
    required PlixThemeData px,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: px.cardBg,
        borderRadius: BorderRadius.circular(PlixRadius.card),
        border: Border.all(color: px.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: px.primaryContainer,
              borderRadius: BorderRadius.circular(PlixRadius.small),
            ),
            child: Icon(icon, color: px.primary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: PlixType.bodySmall.copyWith(color: px.inkMuted, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

