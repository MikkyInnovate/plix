import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/mock_data.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';

/// S50 · Top Contributors Leaderboard
class S50LeaderboardScreen extends StatefulWidget {
  const S50LeaderboardScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S50LeaderboardScreen> createState() => _S50LeaderboardScreenState();
}

class _S50LeaderboardScreenState extends State<S50LeaderboardScreen> {
  int _activeTab = 0; // 0 = This month, 1 = All time

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    final list = _activeTab == 0 ? MockData.monthLeaderboard : MockData.allTimeLeaderboard;
    final topThree = list.take(3).toList();
    final rest = list.skip(3).toList();

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // Title & Points Info
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Top contributors',
                      style: PlixType.headlineLarge.copyWith(color: px.ink, fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      icon: Icon(PhosphorIconsRegular.question, color: px.ink),
                      tooltip: 'How points work',
                      onPressed: () => context.push(R.s51),
                    ),
                  ],
                ),
              ),
            ),

            // Tab switch: This month / All time
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('This month'),
                      selected: _activeTab == 0,
                      onSelected: (_) => setState(() => _activeTab = 0),
                      selectedColor: px.primaryContainer,
                      labelStyle: TextStyle(
                        color: _activeTab == 0 ? px.primary : px.ink,
                        fontWeight: _activeTab == 0 ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('All time'),
                      selected: _activeTab == 1,
                      onSelected: (_) => setState(() => _activeTab = 1),
                      selectedColor: px.primaryContainer,
                      labelStyle: TextStyle(
                        color: _activeTab == 1 ? px.primary : px.ink,
                        fontWeight: _activeTab == 1 ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Podium for Top 3
            if (topThree.length >= 3)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
                  decoration: BoxDecoration(
                    color: px.cardBg,
                    borderRadius: BorderRadius.circular(PlixRadius.card),
                    border: Border.all(color: px.hairline),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // 2nd Place (Silver)
                      _buildPodiumStep(
                        item: topThree[1],
                        rank: 2,
                        height: 110,
                        rankColor: Colors.grey[400]!,
                        px: px,
                      ),
                      // 1st Place (Gold - Tallest)
                      _buildPodiumStep(
                        item: topThree[0],
                        rank: 1,
                        height: 145,
                        rankColor: Colors.amber,
                        px: px,
                      ),
                      // 3rd Place (Bronze)
                      _buildPodiumStep(
                        item: topThree[2],
                        rank: 3,
                        height: 90,
                        rankColor: Colors.brown[300]!,
                        px: px,
                      ),
                    ],
                  ),
                ),
              ),

            // Contributor List Rows (Rank 4+)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 140),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = rest[index];
                    final person = item['person'] as PlixProfile;
                    final rank = item['rank'] as int;
                    final pts = item['points'] as int;
                    final helped = item['helped'] as int;
                    final uni = item['university'] as String;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: px.cardBg,
                        borderRadius: BorderRadius.circular(PlixRadius.card),
                        border: Border.all(color: px.hairline),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '$rank',
                              style: PlixType.titleSmall.copyWith(
                                color: px.inkMuted,
                                fontWeight: FontWeight.bold,
                                fontFeatures: PlixType.tabular,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PlixTagAvatar(
                            emoji: person.emoji,
                            color: PlixTagColors.byId(person.colorId),
                            handle: person.handle,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  person.handle,
                                  style: PlixType.titleSmall.copyWith(
                                    color: px.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '$uni · $helped helped',
                                  style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$pts pts',
                                style: PlixType.titleSmall.copyWith(
                                  color: px.primary,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: PlixType.tabular,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                  childCount: rest.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPodiumStep({
    required Map<String, dynamic> item,
    required int rank,
    required double height,
    required Color rankColor,
    required PlixThemeData px,
  }) {
    final person = item['person'] as PlixProfile;
    final pts = item['points'] as int;

    return GestureDetector(
      onTap: () => context.push('/explore/profile/${person.handle.replaceAll("@", "")}'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tag Avatar with Rank Badge
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              PlixTagAvatar(
                emoji: person.emoji,
                color: PlixTagColors.byId(person.colorId),
                handle: person.handle,
                size: rank == 1 ? 48 : 40,
              ),
              Positioned(
                top: -6,
                right: -6,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: rankColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$rank',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Text(
            person.handle,
            style: PlixType.labelMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
          ),
          Text(
            '$pts pts',
            style: PlixType.labelSmall.copyWith(color: px.primary, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Podium Pedestal
          Container(
            width: 80,
            height: height,
            decoration: BoxDecoration(
              color: px.surfaceContainerLow,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border.all(color: px.hairline),
            ),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '$rank',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: px.inkMuted.withValues(alpha: 0.4)),
            ),
          ),
        ],
      ),
    );
  }
}

