import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';

/// S60 · Me Screen
class S60MeScreen extends StatelessWidget {
  const S60MeScreen({super.key, required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    final emoji = session.tagEmoji ?? '🦒';
    final colour = session.tagColour ?? 'apricot';
    final handle = session.tagHandle ?? '@student';
    final university = session.chosenUniversity.isNotEmpty ? session.chosenUniversity : 'UNN';

    // My published documents
    final myPubs = session.documents.where((d) => d.status != null).toList();

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // Top App Bar with Settings Cog
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Me',
                      style: PlixType.headlineLarge.copyWith(color: px.ink, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      icon: Icon(PhosphorIconsRegular.gear, color: px.ink),
                      tooltip: 'Settings',
                      onPressed: () => context.push(R.s62),
                    ),
                  ],
                ),
              ),
            ),

            // Profile Header Card
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: px.cardBg,
                  borderRadius: BorderRadius.circular(PlixRadius.card),
                  border: Border.all(color: px.hairline),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.25 : 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Tag Avatar
                    Center(
                      child: PlixTagAvatar(
                        emoji: emoji,
                        color: PlixTagColors.byId(colour),
                        handle: handle,
                        size: 72,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      handle,
                      style: PlixType.headlineSmall.copyWith(color: px.ink, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      university,
                      style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                    ),
                    const SizedBox(height: 18),

                    // Stats row: Points · Helped · Saved
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStat('Points', '${session.points}', px),
                        Container(width: 1, height: 28, color: px.hairline),
                        _buildStat('Helped', '${session.helpedCount}', px),
                        Container(width: 1, height: 28, color: px.hairline),
                        _buildStat('Library', '${session.documentCount}', px),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Edit Tag button
                    OutlinedButton.icon(
                      onPressed: () => context.push('/tag?edit=1'),
                      icon: Icon(PhosphorIconsRegular.pencilSimple, size: 16),
                      label: const Text('Edit Tag'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Earned App Icons Carousel
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Earned app icons', style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.w700)),
                    TextButton(
                      onPressed: () => context.push(R.s62),
                      child: const Text('View all'),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 86,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: session.earnedIcons.length,
                  itemBuilder: (context, index) {
                    final iconInfo = session.earnedIcons[index];
                    final earned = iconInfo['earned'] as bool? ?? false;
                    return Container(
                      width: 70,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              iconInfo['icon'] as String,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 48,
                                height: 48,
                                color: px.primaryContainer,
                                child: Icon(PhosphorIconsRegular.sparkle, color: px.primary),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            iconInfo['name'] as String,
                            style: PlixType.labelSmall.copyWith(
                              color: earned ? px.ink : px.inkMuted,
                              fontWeight: earned ? FontWeight.bold : FontWeight.normal,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // Publications Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  'Your publications',
                  style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                ),
              ),
            ),

            if (myPubs.isEmpty)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: px.cardBg,
                    borderRadius: BorderRadius.circular(PlixRadius.card),
                    border: Border.all(color: px.hairline),
                  ),
                  child: Column(
                    children: [
                      Icon(PhosphorIconsRegular.uploadSimple, size: 40, color: px.inkMuted),
                      const SizedBox(height: 12),
                      Text('No publications yet', style: PlixType.titleSmall.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(
                        'Publish notes from your Library so classmates can find them in Explore.',
                        textAlign: TextAlign.center,
                        style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 140),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final p = myPubs[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: px.cardBg,
                          borderRadius: BorderRadius.circular(PlixRadius.card),
                          border: Border.all(color: px.hairline),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 52,
                              decoration: BoxDecoration(
                                color: px.primaryContainer,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                p.courseCode.isNotEmpty ? p.courseCode : 'PUB',
                                style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: px.primary),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.title,
                                    style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${p.pages} pages · ${p.mb} MB',
                                    style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                            _buildStatusPill(p.status ?? 'live', px),
                          ],
                        ),
                      );
                    },
                    childCount: myPubs.length,
                  ),
                ),
              ),

            // Bottom padding for navigation dock
            const SliverToBoxAdapter(child: SizedBox(height: 140)),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, PlixThemeData px) {
    return Column(
      children: [
        Text(
          value,
          style: PlixType.titleLarge.copyWith(
            color: px.primary,
            fontWeight: FontWeight.w800,
            fontFeatures: PlixType.tabular,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
      ],
    );
  }

  Widget _buildStatusPill(String status, PlixThemeData px) {
    Color bg;
    Color fg;
    String text;

    switch (status) {
      case 'live':
        bg = px.primaryContainer;
        fg = px.primary;
        text = 'Live';
        break;
      case 'review':
        bg = Colors.amber.withValues(alpha: 0.2);
        fg = Colors.amber[800]!;
        text = 'In review';
        break;
      case 'needs_fix':
        bg = Colors.red.withValues(alpha: 0.15);
        fg = Colors.red[700]!;
        text = 'Needs a fix';
        break;
      default:
        bg = px.surfaceContainerLow;
        fg = px.inkMuted;
        text = 'Private';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(PlixRadius.full),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
