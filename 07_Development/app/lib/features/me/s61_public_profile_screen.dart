import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/mock_data.dart';
import '../../data/models/models.dart';

/// S61 · Public Profile
class S61PublicProfileScreen extends StatelessWidget {
  const S61PublicProfileScreen({super.key, required this.session, required this.profileId});

  final AppSession session;
  final String profileId;

  PlixProfile _resolveProfile() {
    final cleanId = profileId.replaceAll('@', '');
    if (cleanId == 'ifeoma' || cleanId == 'me') {
      return session.userProfile;
    }
    return MockData.people[cleanId] ??
        PlixProfile(
          handle: '@$cleanId',
          emoji: '📚',
          colorId: 'iris',
          university: 'UNILAG',
          points: 12,
          helpedCount: 60,
        );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final profile = _resolveProfile();

    // Resources by this profile
    final allResources = MockData.exploreShelves.values.expand((list) => list).toList();
    final profileResources = allResources.where((r) => r.by.handle.replaceAll('@', '') == profile.handle.replaceAll('@', '')).toList();

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Center(
              child: PlixTagAvatar(
                emoji: profile.emoji,
                color: PlixTagColors.byId(profile.colorId),
                handle: profile.handle,
                size: 80,
              ),
            ),
            const SizedBox(height: 14),

            Text(
              profile.handle,
              textAlign: TextAlign.center,
              style: PlixType.headlineMedium.copyWith(color: px.ink, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              profile.university.isNotEmpty ? profile.university : 'University Student',
              textAlign: TextAlign.center,
              style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
            ),
            const SizedBox(height: 20),

            // Stats Card
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: px.cardBg,
                borderRadius: BorderRadius.circular(PlixRadius.card),
                border: Border.all(color: px.hairline),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStat('Points', '${profile.points}', px),
                  Container(width: 1, height: 28, color: px.hairline),
                  _buildStat('Students helped', '${profile.helpedCount}', px),
                ],
              ),
            ),
            const SizedBox(height: 28),

            Text(
              'Shared notes (${profileResources.length})',
              style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),

            if (profileResources.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: px.cardBg,
                  borderRadius: BorderRadius.circular(PlixRadius.card),
                  border: Border.all(color: px.hairline),
                ),
                child: Center(
                  child: Text('No published notes yet', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                ),
              )
            else
              ...profileResources.map((res) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => context.push('/explore/r/${res.id}'),
                    borderRadius: BorderRadius.circular(PlixRadius.card),
                    child: Container(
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
                              res.courseCode.isNotEmpty ? res.courseCode : res.type.split(' ').first,
                              style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: px.primary),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  res.title,
                                  style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${res.type} · ${res.pages} pages · ${res.mb} MB',
                                  style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                                ),
                              ],
                            ),
                          ),
                          Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                        ],
                      ),
                    ),
                  ),
                );
              }),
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
          style: PlixType.titleLarge.copyWith(color: px.primary, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(label, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
      ],
    );
  }
}
