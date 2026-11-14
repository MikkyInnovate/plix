import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../auth/s05_sign_in_sheet.dart';

/// S60 · Me Screen
class S60MeScreen extends StatelessWidget {
  const S60MeScreen({super.key, required this.session});

  final AppSession session;

  void _showLevelPicker(BuildContext context) {
    final levels = ['Part 1', 'Part 2', 'Part 3', 'Part 4', 'Part 5', 'Postgraduate'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final px = PlixTheme.of(ctx);
        return Container(
          decoration: BoxDecoration(
            color: px.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: px.inkMuted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select Level',
                style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.w700, color: px.ink),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ...levels.map((lvl) {
                final isSelected = session.chosenLevel == lvl;
                return ListTile(
                  title: Text(
                    lvl,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? px.primary : px.ink,
                    ),
                  ),
                  trailing: isSelected ? Icon(PhosphorIconsBold.check, color: px.primary) : null,
                  onTap: () {
                    session.setChosenLevel(lvl);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _showMoreMenu(BuildContext context, PlixDocument doc) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final px = PlixTheme.of(ctx);
        return Container(
          decoration: BoxDecoration(
            color: px.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: px.inkMuted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(PhosphorIconsRegular.lock, color: px.ink),
                title: Text('Make private', style: TextStyle(color: px.ink)),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("It's private now. The people it helped still count.")),
                  );
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.shareNetwork, color: px.ink),
                title: Text('Share link', style: TextStyle(color: px.ink)),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Link copied to clipboard")),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    final isGuest = !session.signedIn;
    final emoji = session.tagEmoji ?? '🐝';
    final colour = session.tagColour ?? 'coral';
    final handle = session.tagHandle ?? '@davidsokeye';
    final university = session.chosenUniversity.isNotEmpty ? session.chosenUniversity : 'UNN';
    final level = session.chosenLevel;
    final course = session.chosenSubjects.isNotEmpty ? session.chosenSubjects.first : 'Mathematics';

    // Published documents
    final myPubs = session.documents.where((d) => d.status != null).toList();

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // Top App Bar with Me and Settings Cog
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Me',
                      style: PlixType.headlineLarge.copyWith(
                        color: px.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 28,
                      ),
                    ),
                    IconButton(
                      icon: Icon(PhosphorIconsRegular.gear, color: px.ink, size: 24),
                      tooltip: 'Settings',
                      onPressed: () => context.push(R.s62),
                    ),
                  ],
                ),
              ),
            ),

            // GUEST VIEW (Signed out state - Image 1)
            if (isGuest) ...[
              // "Back up your notes" prompt card
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: px.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: px.hairline),
                  ),
                  child: Row(
                    children: [
                      // Pink notebook sticker
                      SvgPicture.asset(
                        'assets/images/illustrations/s60-guest-card.svg',
                        width: 48,
                        height: 48,
                        placeholderBuilder: (_) => Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.pink.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(PhosphorIconsRegular.notebook, color: Colors.pinkAccent),
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Text body
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Back up your notes',
                              style: PlixType.titleMedium.copyWith(
                                color: px.ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'You never need an account to explore or download.',
                              style: PlixType.bodySmall.copyWith(
                                color: px.inkMuted,
                                fontSize: 13,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Black "Sign in" pill button
                      ElevatedButton(
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => S05SignInSheet(session: session, reason: SignInReason.backup),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1C1B1F),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                        ),
                        child: const Text(
                          'Sign in',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Interests Section (Guest)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                  child: Text(
                    'Interests',
                    style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ),
              ),

              // Course Tile (Wide on top)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: px.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: px.hairline),
                  ),
                  child: InkWell(
                    onTap: () => context.push('/onboarding/studying?edit=1'),
                    borderRadius: BorderRadius.circular(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Course',
                              style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontSize: 12),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              course,
                              style: PlixType.titleMedium.copyWith(
                                color: px.ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                        // Protractor sticker
                        SvgPicture.asset(
                          'assets/images/illustrations/subjects/mathematics.svg',
                          width: 38,
                          height: 38,
                          placeholderBuilder: (_) => Icon(PhosphorIconsRegular.ruler, size: 32, color: px.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // University & Level Split Tiles
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      // University (Not set with + button)
                      Expanded(
                        child: Container(
                          height: 94,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: px.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: px.hairline),
                          ),
                          child: InkWell(
                            onTap: () => context.push('/onboarding/university?edit=1'),
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('University', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontSize: 12)),
                                    SvgPicture.asset(
                                      'assets/images/illustrations/subjects/public-administration.svg',
                                      width: 24,
                                      height: 24,
                                      placeholderBuilder: (_) => Icon(PhosphorIconsRegular.buildings, size: 20, color: px.inkMuted),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Not set',
                                      style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontSize: 16),
                                    ),
                                    Container(
                                      width: 26,
                                      height: 26,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF1C1B1F),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(PhosphorIconsBold.plus, color: Colors.white, size: 14),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Level (Part 3)
                      Expanded(
                        child: Container(
                          height: 94,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: px.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: px.hairline),
                          ),
                          child: InkWell(
                            onTap: () => _showLevelPicker(context),
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Level', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontSize: 12)),
                                    SvgPicture.asset(
                                      'assets/images/illustrations/s30-finish-picks.svg',
                                      width: 22,
                                      height: 22,
                                      placeholderBuilder: (_) => Icon(PhosphorIconsRegular.bookmarkSimple, size: 20, color: px.inkMuted),
                                    ),
                                  ],
                                ),
                                Text(
                                  level,
                                  style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700, fontSize: 17),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              // SIGNED IN VIEW (Images 3 & 4)
              // Profile Hero Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    children: [
                      // Large Squircle Tag Avatar (Coral with Bee, -8 deg tilt, white border & drop shadow)
                      Transform.rotate(
                        angle: PlixTilt.tagRadians, // -8 deg
                        child: Container(
                          width: 110,
                          height: 110,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: PlixTagColors.byId(colour).bg,
                            borderRadius: BorderRadius.circular(34),
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: [
                              BoxShadow(
                                color: PlixTagColors.byId(colour).bg.withValues(alpha: 0.45),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 54, height: 1),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Handle
                      Text(
                        handle,
                        style: PlixType.headlineMedium.copyWith(
                          color: px.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // University
                      Text(
                        university,
                        style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontSize: 15),
                      ),
                      const SizedBox(height: 14),

                      // Edit Tag Button
                      OutlinedButton.icon(
                        onPressed: () => context.push('/tag?edit=1'),
                        icon: Icon(PhosphorIconsRegular.pencilSimple, size: 16, color: px.ink),
                        label: Text(
                          'Edit Tag',
                          style: TextStyle(color: px.ink, fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: px.hairline),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Stats: 0 Points · 0 Students helped
                      Text(
                        '${session.points} ${session.points == 1 ? "Point" : "Points"}  ·  ${session.helpedCount} ${session.helpedCount == 1 ? "Student helped" : "Students helped"}',
                        style: TextStyle(color: px.inkMuted, fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),

              // Interests Section (Signed-in)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                  child: Text(
                    'Interests',
                    style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ),
              ),

              // Course Tile
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: px.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: px.hairline),
                  ),
                  child: InkWell(
                    onTap: () => context.push('/onboarding/studying?edit=1'),
                    borderRadius: BorderRadius.circular(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Course', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontSize: 12)),
                            const SizedBox(height: 6),
                            Text(
                              course,
                              style: PlixType.titleMedium.copyWith(
                                color: px.ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                        SvgPicture.asset(
                          'assets/images/illustrations/subjects/mathematics.svg',
                          width: 38,
                          height: 38,
                          placeholderBuilder: (_) => Icon(PhosphorIconsRegular.ruler, size: 32, color: px.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // University & Level Split
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      // University (Set to UNN)
                      Expanded(
                        child: Container(
                          height: 94,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: px.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: px.hairline),
                          ),
                          child: InkWell(
                            onTap: () => context.push('/onboarding/university?edit=1'),
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('University', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontSize: 12)),
                                    SvgPicture.asset(
                                      'assets/images/illustrations/subjects/public-administration.svg',
                                      width: 24,
                                      height: 24,
                                      placeholderBuilder: (_) => Icon(PhosphorIconsRegular.buildings, size: 20, color: px.inkMuted),
                                    ),
                                  ],
                                ),
                                Text(
                                  university,
                                  style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700, fontSize: 17),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Level
                      Expanded(
                        child: Container(
                          height: 94,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: px.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: px.hairline),
                          ),
                          child: InkWell(
                            onTap: () => _showLevelPicker(context),
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Level', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontSize: 12)),
                                    SvgPicture.asset(
                                      'assets/images/illustrations/s30-finish-picks.svg',
                                      width: 22,
                                      height: 22,
                                      placeholderBuilder: (_) => Icon(PhosphorIconsRegular.bookmarkSimple, size: 20, color: px.inkMuted),
                                    ),
                                  ],
                                ),
                                Text(
                                  level,
                                  style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700, fontSize: 17),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // My publications Section (Image 4)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                  child: Text(
                    'My publications',
                    style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ),
              ),

              if (myPubs.isEmpty)
                // Empty state card (Image 4)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
                    decoration: BoxDecoration(
                      color: px.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: px.hairline),
                    ),
                    child: Column(
                      children: [
                        // Clipboard art with clamped miniature tag sticker
                        Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            SvgPicture.asset(
                              'assets/images/illustrations/s60-empty-publications.svg',
                              width: 130,
                              height: 130,
                              placeholderBuilder: (_) => Icon(PhosphorIconsRegular.clipboardText, size: 80, color: px.inkMuted),
                            ),
                            // Miniature clamped tag sticker on the clipboard
                            Positioned(
                              top: 28,
                              child: Transform.rotate(
                                angle: -0.06,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: PlixTagColors.byId(colour).bg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.white, width: 1.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.15),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(emoji, style: const TextStyle(fontSize: 12)),
                                      const SizedBox(width: 4),
                                      Text(
                                        handle,
                                        style: TextStyle(
                                          color: PlixTagColors.byId(colour).on,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Nothing published yet. Share what helped you.',
                          textAlign: TextAlign.center,
                          style: PlixType.titleMedium.copyWith(
                            color: px.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Outlined "Open Library" pill button
                        OutlinedButton.icon(
                          onPressed: () => context.go('/library'),
                          icon: Icon(PhosphorIconsRegular.bookOpen, size: 18, color: px.ink),
                          label: Text(
                            'Open Library',
                            style: TextStyle(color: px.ink, fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: px.hairline),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                // Non-empty publications list
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final p = myPubs[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: px.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: px.hairline),
                          ),
                          child: Row(
                            children: [
                              // Doc thumbnail
                              Container(
                                width: 44,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: px.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: px.hairline),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  p.courseCode.isNotEmpty ? p.courseCode : 'DOC',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: px.primary),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.title,
                                      style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${p.pages} pages · ${p.mb} MB',
                                      style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        _buildStatusBadge(p.status ?? 'live', px),
                                        if (p.status == 'live') ...[
                                          const SizedBox(width: 8),
                                          Text(
                                            'Helped 35 students',
                                            style: TextStyle(color: px.inkMuted, fontSize: 11),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(PhosphorIconsRegular.dotsThreeVertical, color: px.inkMuted),
                                onPressed: () => _showMoreMenu(context, p),
                              ),
                            ],
                          ),
                        );
                      },
                      childCount: myPubs.length,
                    ),
                  ),
                ),
            ],

            // Bottom clearance for floating nav bar
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, PlixThemeData px) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'live':
        bg = const Color(0xFFE8F5E9);
        fg = const Color(0xFF2E7D32);
        label = 'Live';
        break;
      case 'review':
        bg = const Color(0xFFFFF8E1);
        fg = const Color(0xFFF57F17);
        label = 'In review';
        break;
      case 'needs_fix':
        bg = const Color(0xFFFFEBEE);
        fg = const Color(0xFFC62828);
        label = 'Needs a fix';
        break;
      default:
        bg = px.surfaceContainerLow;
        fg = px.inkMuted;
        label = 'Private';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
