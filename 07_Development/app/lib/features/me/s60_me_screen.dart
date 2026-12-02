import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/activity_log.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_slot_art.dart';
import '../../ui/plix_state.dart';
import '../../ui/press_feel.dart';
import '../../ui/press_scale.dart';
import '../library/widgets/document_page_image.dart';
import 'widgets/tag_header.dart';

/// S60 · Me: the Tag is the hero, then interests as tiles (n061 A) and your publications. Guests get one compact sign-in
/// card (n055).
class S60MeScreen extends StatelessWidget {
  const S60MeScreen({super.key, required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final px = PlixTheme.of(context);
        final guest = !session.signedIn;
        final pubs = session.documents.where((d) => d.status != null && d.status != 'private').toList();
        final gear = PlixAppBarAction(icon: PhosphorIconsRegular.gear, label: 'Settings', onPressed: () => context.push(R.s62));
        final interests = _Interests(session: session);
        return Scaffold(
          backgroundColor: px.background,
          body: CustomScrollView(
            slivers: [
              if (guest)
                PlixLargeTitleAppBar(title: 'Me', actions: [gear])
              else
                // A member's page opens on the Tag: the handle is the bar's title once the big one has gone.
                PlixLargeTitleAppBar(title: session.tagHandle ?? 'Me', actions: [gear], largeTitle: false),
              if (guest)
                SliverToBoxAdapter(child: _GuestCard(onSignIn: () => context.push('${R.s05}?reason=backup')))
              else
                SliverToBoxAdapter(child: _header(context, pubs.isNotEmpty)),
              SliverToBoxAdapter(child: _ActivityLink(deleted: session.trash.length, onTap: () => context.push(R.s66))),
              if (guest || pubs.isEmpty) SliverToBoxAdapter(child: interests),
              if (!guest) SliverToBoxAdapter(child: _publications(context, pubs)),
              if (!guest && pubs.isNotEmpty) SliverToBoxAdapter(child: interests),
              if (!guest && session.isAdmin) SliverToBoxAdapter(child: _admin(context)),
              SliverToBoxAdapter(child: SizedBox(height: PlixNavDock.listBottomPad(context))),
            ],
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, bool published) {
    final px = PlixTheme.of(context);
    return TagHeader(
      emoji: session.tagEmoji ?? '',
      colorId: session.tagColour ?? 'butter',
      handle: session.tagHandle ?? '',
      university: session.chosenUniversity,
      contributor: published && session.points > 0,
      action: TextButton.icon(
        onPressed: () => context.push('${R.s06}?edit=1'),
        style: TextButton.styleFrom(overlayColor: Colors.transparent),
        icon: Icon(PlixIcons.edit, size: PlixIcon.md, color: px.link),
        label: const Text('Edit Tag'),
      ),
      stats: [
        (PlixFormat.count(session.points), PlixFormat.plural(session.points, 'Point', 'Points')),
        (PlixFormat.count(session.helpedCount), PlixFormat.plural(session.helpedCount, 'Student helped', 'Students helped')),
      ],
    );
  }

  Widget _publications(BuildContext context, List<PlixDocument> pubs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MeSection('My publications'),
        if (pubs.isEmpty)
          PlixState(
            artWidget: (w) => PlixSlotArt.me('s60-empty-publications-slot', session, width: w),
            headline: 'Nothing published yet. Share what helped you.',
            actions: [PlixQuietButton(icon: PlixIcons.navLibrary, label: 'Open Library', onTap: () => context.go(R.s10))],
          )
        else
          for (final (i, p) in pubs.indexed) _PublicationRow(doc: p, first: i == 0, onTap: () => context.push('/library/doc/${p.id}')),
      ],
    );
  }

  Widget _admin(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MeSection('Admin'),
          PlixSettingsRow(icon: PlixIcons.checkCircle, label: 'Review', onTap: () => context.push(R.a00)),
        ],
      );
}

/// Me → Activity: what you did lately (and Recently deleted), one tap away near the top.
class _ActivityLink extends StatelessWidget {
  const _ActivityLink({required this.deleted, required this.onTap});

  final int deleted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return ValueListenableBuilder<List<ActivityEntry>>(
      valueListenable: ActivityLog.entries,
      builder: (context, entries, _) {
        final latest = entries.isEmpty ? null : entries.first.title;
        // The latest thing done; Recently deleted is one tap further in (and named when there's nothing else to say).
        final sub = latest ?? (deleted > 0 ? '${PlixFormat.countNoun(deleted, 'document', 'documents')} in Recently deleted' : 'Undo changes and see what you did');
        return Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
          child: Semantics(
            button: true,
            label: 'Activity. $sub',
            excludeSemantics: true,
            child: PressScale(
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: PlixSpace.s12),
                padding: const EdgeInsets.fromLTRB(PlixSpace.s5, PlixSpace.s4, PlixSpace.s5, PlixSpace.s4),
                decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.control)),
                child: Row(
                  children: [
                    Container(
                      width: PlixSpace.s9,
                      height: PlixSpace.s9,
                      decoration: BoxDecoration(color: px.surface, borderRadius: BorderRadius.circular(PlixRadius.chip)),
                      child: Icon(PhosphorIconsRegular.clockCounterClockwise, size: PlixIcon.md, color: px.ink),
                    ),
                    const SizedBox(width: PlixSpace.s5),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Activity', style: PlixType.bodyLarge.copyWith(color: px.ink)),
                          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: PlixSpace.s4),
                    Icon(PlixIcons.chev, size: PlixIcon.md, color: px.inkMuted),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A section heading on Me, a profile and Settings (`.s3-sec`).
class MeSection extends StatelessWidget {
  const MeSection(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s9, PlixSpace.insetScreen, PlixSpace.s3),
        child: Semantics(header: true, child: Text(title, style: PlixType.titleMedium.copyWith(color: PlixTheme.of(context).ink))),
      );
}

class _GuestCard extends StatelessWidget {
  const _GuestCard({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
      padding: const EdgeInsets.all(PlixSpace.s6),
      decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
      child: Row(
        children: [
          const PlixArt('s60-guest-card', width: PlixSpace.s11, height: PlixSpace.s11),
          const SizedBox(width: PlixSpace.s5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Back up your notes', style: PlixType.titleMedium.copyWith(color: px.ink)),
                Text('You never need an account to explore or download.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
              ],
            ),
          ),
          const SizedBox(width: PlixSpace.s5),
          PlixQuietButton(dark: true, label: 'Sign in', onTap: onSignIn),
        ],
      ),
    );
  }
}

/// Course, University and Level as tiles; a missing answer is a recessed tile with a small plus. Under a press the tile
/// goes near-black.
class _Interests extends StatelessWidget {
  const _Interests({required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    final course = session.chosenSubjects.join(', ');
    final art = PlixCatalogueCourse.stickerForSubject(session.chosenSubjects.isEmpty ? '' : session.chosenSubjects.first);
    final narrow = MediaQuery.sizeOf(context).width < 380;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MeSection('Interests'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Tile(
                  label: 'Course',
                  value: course.isEmpty ? 'Add yours' : course,
                  art: art ?? 'books-shelf-sticker',
                  onTap: () => context.push('${R.s02}?edit=1')),
              const SizedBox(height: PlixSpace.s4),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: narrow ? 3 : 4,
                      child: _Tile(
                        label: 'University',
                        value: session.chosenUniversity.isEmpty ? 'Add yours' : session.chosenUniversity,
                        art: 'subjects/public-administration',
                        onTap: () => context.push('${R.s04}?edit=1'),
                      ),
                    ),
                    const SizedBox(width: PlixSpace.s4),
                    Expanded(
                      flex: narrow ? 3 : 2,
                      child: _Tile(
                        label: 'Level',
                        value: session.chosenLevel.isEmpty ? 'Add yours' : session.chosenLevel,
                        art: 's30-finish-picks',
                        onTap: () => context.push('${R.s08}?edit=1'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PlixSpace.s4),
              _Tile(
                label: 'Semester',
                value: const {'1': 'First semester', '2': 'Second semester'}[session.chosenSemester] ?? 'Both semesters',
                art: 'books-shelf-sticker',
                onTap: () => context.push('${R.s08b}?edit=1'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatefulWidget {
  const _Tile({required this.label, required this.value, required this.art, required this.onTap});

  final String label;
  final String value;
  final String art;
  final VoidCallback onTap;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final gap = widget.value.trim().isEmpty;
    final Color bg = _down ? cs.inverseSurface : (gap ? px.surfaceContainer : px.surfaceContainerLow);
    final Color fg = _down ? cs.onInverseSurface : px.ink;
    final Color muted = _down ? cs.onInverseSurface : px.inkMuted;
    return Semantics(
      button: true,
      label: gap ? '${widget.label}, not set. Add' : '${widget.label}: ${widget.value}. Edit',
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: _down ? PlixDurations.instant : PlixMotion.stateChange.duration,
          curve: PlixMotion.stateChange.curve,
          padding: const EdgeInsets.all(PlixSpace.s5),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(PlixRadius.control)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(widget.label, style: PlixType.bodySmall.copyWith(color: muted))),
                  PlixArt(widget.art, width: PlixSpace.s9, height: PlixSpace.s9),
                ],
              ),
              const SizedBox(height: PlixSpace.s3),
              if (gap)
                Row(
                  children: [
                    Expanded(child: Text('Not set', style: PlixType.titleMedium.copyWith(color: muted))),
                    Container(
                      width: PlixIcon.lg,
                      height: PlixIcon.lg,
                      decoration: BoxDecoration(color: _down ? cs.onInverseSurface : cs.inverseSurface, shape: BoxShape.circle),
                      child: Icon(PhosphorIconsRegular.plus, size: PlixIcon.sm, color: _down ? cs.inverseSurface : cs.onInverseSurface),
                    ),
                  ],
                )
              else
                Text(widget.value, style: PlixType.titleMedium.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PublicationRow extends StatefulWidget {
  const _PublicationRow({required this.doc, required this.first, required this.onTap});

  final PlixDocument doc;
  final bool first;
  final VoidCallback onTap;

  @override
  State<_PublicationRow> createState() => _PublicationRowState();
}

class _PublicationRowState extends State<_PublicationRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final px = PlixTheme.of(context);
    final kind = switch (doc.status) {
      'live' => PlixStatusKind.live,
      'needs_fix' => PlixStatusKind.needsFix,
      'removed' => PlixStatusKind.removed,
      'hidden' => PlixStatusKind.hidden,
      'waiting' => PlixStatusKind.waiting,
      _ => PlixStatusKind.review,
    };
    final reason = switch (kind) {
      PlixStatusKind.needsFix => 'Add the course code, then publish again.',
      PlixStatusKind.removed => 'It didn’t meet our rules.',
      PlixStatusKind.hidden => 'Hidden until we review the reports.',
      PlixStatusKind.review => 'Usually within 24 h.',
      PlixStatusKind.waiting => 'Publishes when you’re back online.',
      PlixStatusKind.live => null,
    };
    final meta = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    // No ripple: under the finger the row takes the pressed fill (`.px-row:active`). The hairline between rows starts where
    // the text starts, never under the page (`.s3-group--row`).
    return PressFeel(
      onPress: (v) => setState(() => _down = v),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: _down ? PlixDurations.instant : PlixMotion.stateChange.duration,
          curve: PlixMotion.stateChange.curve,
          color: _down ? px.surfaceContainerLow : px.background,
          child: Stack(
            children: [
              if (!widget.first)
                Positioned(
                  top: 0,
                  right: 0,
                  left: PlixSpace.insetScreen + PlixC.listRowThumbWidth + PlixC.listRowGap,
                  child: DecoratedBox(decoration: BoxDecoration(border: Border(top: BorderSide(color: px.line)))),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                      child: Container(
                        width: PlixC.listRowThumbWidth,
                        height: PlixC.listRowThumbWidth * PlixC.cardThumbnailRatio,
                        foregroundDecoration: BoxDecoration(border: Border.all(color: px.line), borderRadius: BorderRadius.circular(PlixRadius.thumbnail)),
                        child: DocumentPageImage(docId: doc.id, page: 0),
                      ),
                    ),
                    const SizedBox(width: PlixC.listRowGap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
                          Text('${doc.mb} MB · ${PlixFormat.countNoun(doc.pages, 'page', 'pages')}', style: meta),
                          const SizedBox(height: PlixSpace.s1),
                          Wrap(
                            spacing: PlixSpace.s4,
                            runSpacing: PlixSpace.s2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              PlixStatus(kind: kind),
                              if (kind == PlixStatusKind.live && doc.helped > 0)
                                Text('Helped ${PlixFormat.countNoun(doc.helped, 'student', 'students')}', style: meta),
                            ],
                          ),
                          if (reason != null) Text(reason, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                        ],
                      ),
                    ),
                    if (kind == PlixStatusKind.needsFix) TextButton(onPressed: () => context.push('/publish/${doc.id}'), child: const Text('Fix')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
