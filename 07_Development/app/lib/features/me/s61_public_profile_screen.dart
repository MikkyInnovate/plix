import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/mock_data.dart';
import '../../data/models/models.dart';
import '../explore/widgets/plix_document_thumbnail.dart';

/// S61 · Public Profile Screen (Image 5 from prototype)
/// Features the large sticker avatar, handle, university and contributor badge,
/// 4 key stats (Rank, Points, Students helped, Downloads), and the list of
/// shared resources with thumbnails that open S32 Material Preview (Image 6).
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
          emoji: '🍊',
          colorId: 'coral',
          university: 'UNILAG',
          points: 42,
          helpedCount: 312,
          downloadsCount: 1204,
        );
  }

  List<PlixResource> _getProfileResources(PlixProfile profile) {
    // Specifically matching @ade's resources from Image 5 and data-s3.js
    if (profile.handle.contains('ade')) {
      return [
        PlixResource(
          id: 'p1',
          title: 'MTH 101 past questions 2015–2023',
          type: 'Past questions',
          university: 'UNILAG',
          mb: 2.1,
          pages: 18,
          by: profile,
          courseCode: 'MTH 101',
          helped: 312,
          subject: 'Mathematics',
        ),
        PlixResource(
          id: 'p2',
          title: 'GST 111 Use of English summary',
          type: 'Lecture notes',
          university: 'UNILAG',
          mb: 0.9,
          pages: 12,
          by: profile,
          courseCode: 'GST 111',
          helped: 96,
          subject: 'English',
        ),
        PlixResource(
          id: 'p3',
          title: 'PHY 101 formula sheet',
          type: 'Study materials',
          university: 'UNILAG',
          mb: 0.3,
          pages: 2,
          by: profile,
          courseCode: 'PHY 101',
          helped: 74,
          subject: 'Physics',
        ),
      ];
    }

    // Fallback for other profiles
    final allResources = MockData.exploreShelves.values.expand((list) => list).toList();
    final matches = allResources
        .where((r) => r.by.handle.replaceAll('@', '') == profile.handle.replaceAll('@', ''))
        .toList();

    if (matches.isNotEmpty) return matches;

    return [
      PlixResource(
        id: 'res-default-1',
        title: '${profile.handle} notes and summaries',
        type: 'Lecture notes',
        university: profile.university,
        mb: 1.5,
        pages: 14,
        by: profile,
        courseCode: 'MTH 101',
        helped: profile.helpedCount,
        subject: 'Mathematics',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final profile = _resolveProfile();
    final resources = _getProfileResources(profile);

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink, size: 24),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
          children: [
            // 1. Large Sticker Avatar matching Image 5
            Center(
              child: _buildHeroAvatarSticker(profile),
            ),
            const SizedBox(height: 16),

            // Handle
            Text(
              profile.handle,
              textAlign: TextAlign.center,
              style: PlixType.headlineMedium.copyWith(
                color: px.ink,
                fontWeight: FontWeight.w800,
                fontSize: 26,
              ),
            ),
            const SizedBox(height: 6),

            // University & Contributor Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  profile.university.isNotEmpty ? profile.university : 'UNILAG',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                // Contributor mark
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9A4B9F).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: Color(0xFF9A4B9F),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          '1',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Contributor',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF9A4B9F),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Divider Line
            const Divider(color: Color(0xFFEEEEEE), height: 1),
            const SizedBox(height: 16),

            // 2. The 4 Stats matching Image 5
            _buildStatsSection(profile),
            const SizedBox(height: 16),

            // Divider Line
            const Divider(color: Color(0xFFEEEEEE), height: 1),
            const SizedBox(height: 20),

            // 3. Shared Resources Section Title
            const Text(
              'Shared resources',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),

            // List of Shared Resources with Thumbnails
            ...resources.map((res) => _buildResourceTile(context, res)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroAvatarSticker(PlixProfile profile) {
    Color bg;
    switch (profile.colorId) {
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
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: Colors.white, width: 3.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        profile.emoji,
        style: const TextStyle(fontSize: 62),
      ),
    );
  }

  Widget _buildStatsSection(PlixProfile profile) {
    final rankVal = profile.handle.contains('ade') ? '#1' : '#${profile.points > 0 ? 1 : "-"}';
    final ptsVal = '${profile.points > 0 ? profile.points : 42}';
    final helpedVal = '${profile.helpedCount > 0 ? profile.helpedCount : 312}';
    final downloadsVal = profile.downloadsCount > 0
        ? _formatNumber(profile.downloadsCount)
        : '1,204';

    return Column(
      children: [
        // Row 1: Rank and Points
        Row(
          children: [
            Expanded(child: _buildStatItem(rankVal, 'Rank')),
            Expanded(child: _buildStatItem(ptsVal, 'Points')),
          ],
        ),
        const SizedBox(height: 16),
        // Row 2: Students helped and Downloads
        Row(
          children: [
            Expanded(child: _buildStatItem(helpedVal, 'Students helped')),
            Expanded(child: _buildStatItem(downloadsVal, 'Downloads')),
          ],
        ),
      ],
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Colors.black,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF757575),
          ),
        ),
      ],
    );
  }

  Widget _buildResourceTile(BuildContext context, PlixResource res) {
    return GestureDetector(
      onTap: () {
        // Opens S32 Resource Preview Screen (matching Image 6)
        context.push('/explore/r/${res.id}');
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Thumbnail
            PlixDocumentThumbnail(
              type: res.type,
              width: 52,
              height: 66,
            ),
            const SizedBox(width: 14),

            // Resource Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    res.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${res.type} · ${res.mb} MB · ${res.pages} pages',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF757575),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Helped ${res.helped} students',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF757575),
                    ),
                  ),
                ],
              ),
            ),

            // Chevron
            const Icon(
              PhosphorIconsRegular.caretRight,
              size: 18,
              color: Color(0xFF9E9E9E),
            ),
          ],
        ),
      ),
    );
  }

  String _formatNumber(int num) {
    return num.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }
}
