import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/activity_log.dart';
import '../../core/services/trash.dart';
import '../../core/session.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
import '../../ui/press_feel.dart';
import '../../ui/press_scale.dart';
import '../library/widgets/history_sheet.dart';

/// S66 · Activity (Me → Activity, /me/activity): what the student did and what happened to their work, newest first,
/// grouped by day. Rows that can still be reversed offer Undo or Restore; the rest open what they're about. All of it
/// lives on this phone only (ActivityLog).
class S66ActivityScreen extends StatefulWidget {
  const S66ActivityScreen({super.key, required this.session, this.now});

  final AppSession session;

  /// Tests pin the clock.
  final DateTime? now;

  @override
  State<S66ActivityScreen> createState() => _S66ActivityScreenState();
}

enum _Filter { all, mine, explore }

class _S66ActivityScreenState extends State<S66ActivityScreen> {
  _Filter _filter = _Filter.all;

  /// History versions that still exist, per document (Undo shows only for these).
  Map<String, Set<String>> _versions = {};
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    ActivityLog.entries.addListener(_refreshVersions);
    unawaited(ActivityLog.load());
    _refreshVersions();
  }

  @override
  void dispose() {
    ActivityLog.entries.removeListener(_refreshVersions);
    super.dispose();
  }

  Future<void> _refreshVersions() async {
    final docs = {
      for (final e in ActivityLog.entries.value)
        if (!e.undone && e.undo?.kind == 'history' && e.undo!.docId != null) e.undo!.docId!,
    };
    final out = <String, Set<String>>{};
    for (final d in docs) {
      if (!widget.session.documents.any((x) => x.id == d)) continue;
      try {
        out[d] = {for (final v in await historyLister(d)) v.id};
      } catch (_) {}
    }
    if (mounted) setState(() => _versions = out);
  }

  /// What the row's button says, or null when it can't be reversed any more.
  String? _undoLabel(ActivityEntry e) {
    final u = e.undo;
    if (u == null || e.undone) return null;
    final s = widget.session;
    switch (u.kind) {
      case 'trash':
        return s.trash.any((t) => t.doc.id == u.docId) ? 'Restore' : null;
      case 'history':
        return (_versions[u.docId]?.contains(u.entryId) ?? false) ? 'Undo' : null;
      case 'bookmark':
        final id = u.resourceId!;
        if (!s.canToggleBookmark(id)) return null;
        final now = s.isBookmarked(id);
        return (e.kind == ActivityKind.bookmarked) == now ? 'Undo' : null;
    }
    return null;
  }

  Future<void> _undo(ActivityEntry e) async {
    final u = e.undo!;
    final s = widget.session;
    setState(() => _busy.add(e.id));
    var ok = false;
    switch (u.kind) {
      case 'trash':
        ok = await s.restoreFromTrash(u.docId!);
      case 'history':
        ok = await restoreVersion(s, u.docId!, u.entryId!) != null;
      case 'bookmark':
        s.toggleBookmarkById(u.resourceId!);
        ok = true;
    }
    if (ok) ActivityLog.markUndone(e.id);
    if (!mounted) return;
    setState(() => _busy.remove(e.id));
    showPlixSnack(context, ok ? (u.kind == 'trash' ? 'Restored' : 'Undone') : 'We couldn’t undo that. Nothing changed.');
    unawaited(_refreshVersions());
  }

  bool _shows(ActivityEntry e) => switch (_filter) {
        _Filter.all => true,
        _Filter.mine => e.kind.scope == ActivityScope.mine,
        _Filter.explore => e.kind.scope == ActivityScope.explore,
      };

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Scaffold(
      backgroundColor: px.background,
      appBar: plixBackBar(context, 'Activity'),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.session, ActivityLog.entries]),
        builder: (context, _) {
          final now = widget.now ?? DateTime.now();
          final all = ActivityLog.entries.value;
          final shown = all.where(_shows).toList();
          final groups = groupActivity(shown, now);
          final trash = widget.session.trash;
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, 0),
                  child: PlixSegmented<_Filter>(
                    segments: const [
                      PlixSegment(value: _Filter.all, label: 'All'),
                      PlixSegment(value: _Filter.mine, label: 'My documents'),
                      PlixSegment(value: _Filter.explore, label: 'Explore'),
                    ],
                    selected: _filter,
                    onChanged: (f) => setState(() => _filter = f),
                  ),
                ),
              ),
              if (trash.isNotEmpty && _filter != _Filter.explore)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
                    child: RecentlyDeletedLink(count: trash.length, onTap: () => context.push('/me/activity/deleted')),
                  ),
                ),
              if (shown.isEmpty)
                SliverToBoxAdapter(
                  child: PlixState(
                    art: 's12-first-document',
                    headline: all.isEmpty ? 'Nothing here yet' : 'Nothing here for this filter',
                    body: all.isEmpty ? 'What you scan, edit, delete, publish and download shows up here.' : null,
                  ),
                )
              else
                for (final (label, items) in groups) ...[
                  SliverToBoxAdapter(child: _DayHead(label)),
                  SliverList.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final e = items[i];
                      final undo = _undoLabel(e);
                      return ActivityRow(
                        icon: activityIcon(e.kind),
                        title: e.title,
                        meta: [activityTime(e.at, now), if (e.undone) 'Undone'].join(' · '),
                        first: i == 0,
                        action: undo,
                        busy: _busy.contains(e.id),
                        onAction: undo == null || _busy.isNotEmpty ? null : () => _undo(e),
                        onTap: e.route == null ? null : () => context.push(e.route!),
                      );
                    },
                  ),
                ],
              SliverToBoxAdapter(child: SizedBox(height: PlixNavDock.listBottomPad(context))),
            ],
          );
        },
      ),
    );
  }
}

/// Today / Yesterday / This week / Earlier, newest first inside each.
@visibleForTesting
List<(String, List<ActivityEntry>)> groupActivity(List<ActivityEntry> entries, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  String bucket(DateTime at) {
    final days = today.difference(DateTime(at.year, at.month, at.day)).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days < 7) return 'This week';
    return 'Earlier';
  }

  final out = <String, List<ActivityEntry>>{};
  for (final e in [...entries]..sort((a, b) => b.at.compareTo(a.at))) {
    out.putIfAbsent(bucket(e.at), () => []).add(e);
  }
  return [for (final k in const ['Today', 'Yesterday', 'This week', 'Earlier']) if (out[k] != null) (k, out[k]!)];
}

/// "14:05" today and yesterday, "Mon 14:05" this week, "3 Nov" before.
String activityTime(DateTime at, DateTime now) {
  final hm = '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
  final days = DateTime(now.year, now.month, now.day).difference(DateTime(at.year, at.month, at.day)).inDays;
  if (days <= 1) return hm;
  const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  if (days < 7) return '${wd[at.weekday - 1]} $hm';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${at.day} ${months[at.month - 1]}${at.year == now.year ? '' : ' ${at.year}'}';
}

IconData activityIcon(ActivityKind k) => switch (k) {
      ActivityKind.scanned => PlixIcons.scan,
      ActivityKind.imported || ActivityKind.driveImport => PlixIcons.fileImport,
      ActivityKind.addedPages => PlixIcons.stack,
      ActivityKind.editedPage => PhosphorIconsRegular.crop,
      ActivityKind.deletedPage || ActivityKind.deletedDoc || ActivityKind.erasedDoc => PlixIcons.del,
      ActivityKind.movedPages => PlixIcons.sort,
      ActivityKind.restored => PhosphorIconsRegular.arrowCounterClockwise,
      ActivityKind.renamed => PlixIcons.rename,
      ActivityKind.published || ActivityKind.updatedPublished => PlixIcons.globe,
      ActivityKind.sent => PlixIcons.send,
      ActivityKind.received => PhosphorIconsRegular.tray,
      ActivityKind.exportedNotes => PlixIcons.note,
      ActivityKind.slidesPdf => PhosphorIconsRegular.presentation,
      ActivityKind.helped => PhosphorIconsRegular.handHeart,
      ActivityKind.points => PlixIcons.navRank,
      ActivityKind.downloaded => PlixIcons.download,
      ActivityKind.bookmarked || ActivityKind.unbookmarked => PlixIcons.bookmark,
      ActivityKind.opened => PlixIcons.book,
      ActivityKind.signedIn => PlixIcons.tagIcon,
    };

/// The screens' back bar (as S62): a round quiet back button, the title centred.
PreferredSizeWidget plixBackBar(BuildContext context, String title, {List<Widget> actions = const []}) {
  final px = PlixTheme.of(context);
  return AppBar(
    toolbarHeight: PlixC.appBarHeight,
    centerTitle: true,
    leading: Center(
      child: PressScale(
        onTap: () => context.canPop() ? context.pop() : context.go('/me'),
        semanticLabel: 'Back',
        child: Container(
          width: PlixSpace.s10,
          height: PlixSpace.s10,
          decoration: BoxDecoration(color: px.surfaceContainerLow, shape: BoxShape.circle),
          child: Icon(PlixIcons.back, size: PlixIcon.md, color: px.ink),
        ),
      ),
    ),
    title: Semantics(header: true, child: Text(title, style: PlixType.titleLarge.copyWith(color: px.ink))),
    actions: actions,
  );
}

class _DayHead extends StatelessWidget {
  const _DayHead(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s8, PlixSpace.insetScreen, PlixSpace.s2),
        child: Semantics(header: true, child: Text(label, style: PlixType.titleMedium.copyWith(color: PlixTheme.of(context).ink))),
      );
}

/// One line of Activity (and of Recently deleted): a neutral icon tile, a short sentence, when, and either a quiet
/// Undo / Restore or a chevron when the row opens something. Pressed = the row's neutral fill.
class ActivityRow extends StatefulWidget {
  const ActivityRow({
    super.key,
    required this.icon,
    required this.title,
    required this.meta,
    this.first = false,
    this.action,
    this.onAction,
    this.busy = false,
    this.onTap,
    this.extra,
  });

  final IconData icon;
  final String title;
  final String meta;

  /// No hairline above the first row of a group.
  final bool first;
  final String? action;
  final VoidCallback? onAction;
  final bool busy;
  final VoidCallback? onTap;

  /// After the action (Recently deleted's Delete now).
  final Widget? extra;

  @override
  State<ActivityRow> createState() => _ActivityRowState();
}

class _ActivityRowState extends State<ActivityRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final w = widget;
    final action = w.action;
    final row = AnimatedContainer(
      duration: _down ? PlixDurations.instant : PlixMotion.of(PlixMotion.stateChange, reduce: MediaQuery.disableAnimationsOf(context)).duration,
      color: _down ? px.surfaceContainerLow : px.background,
      constraints: const BoxConstraints(minHeight: PlixSpace.s13),
      child: Stack(
        children: [
          if (!w.first)
            Positioned(
              top: 0,
              right: 0,
              left: PlixSpace.insetScreen + PlixSpace.s10 + PlixSpace.s5,
              child: DecoratedBox(decoration: BoxDecoration(border: Border(top: BorderSide(color: px.line)))),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.s4, PlixSpace.s4),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: PlixSpace.s10,
                    height: PlixSpace.s10,
                    decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.chip)),
                    child: Icon(w.icon, size: PlixIcon.md, color: px.ink),
                  ),
                ),
                const SizedBox(width: PlixSpace.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(w.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.bodyLarge.copyWith(color: px.ink)),
                      const SizedBox(height: PlixSpace.s1),
                      Text(w.meta, style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
                    ],
                  ),
                ),
                const SizedBox(width: PlixSpace.s4),
                if (action != null)
                  PlixHitArea(
                    onTap: w.onAction,
                    child: PlixQuietButton(
                      label: action,
                      height: PlixSpace.s10,
                      onTap: w.onAction,
                      child: w.busy ? const SizedBox.square(dimension: PlixIcon.sm, child: CircularProgressIndicator(strokeWidth: 2)) : null,
                    ),
                  )
                else if (w.onTap != null)
                  ExcludeSemantics(child: Icon(PlixIcons.chev, size: PlixIcon.md, color: px.inkMuted)),
                if (w.extra != null) w.extra!,
              ],
            ),
          ),
        ],
      ),
    );
    if (w.onTap == null) return MergeSemantics(child: row);
    return PressFeel(
      onPress: (v) => setState(() => _down = v),
      child: Semantics(
        button: true,
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: w.onTap, child: row),
      ),
    );
  }
}

/// "Recently deleted · 2": the way in from Activity and from the bottom of the Library's Documents.
class RecentlyDeletedLink extends StatelessWidget {
  const RecentlyDeletedLink({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      button: true,
      label: 'Recently deleted, ${PlixFormat.countNoun(count, 'document', 'documents')}',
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
                child: Icon(PlixIcons.del, size: PlixIcon.md, color: px.ink),
              ),
              const SizedBox(width: PlixSpace.s5),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    const TextSpan(text: 'Recently deleted'),
                    TextSpan(text: ' · ${PlixFormat.count(count)}', style: TextStyle(color: px.inkMuted, fontFeatures: PlixType.tabular)),
                  ]),
                  style: PlixType.bodyLarge.copyWith(color: px.ink),
                ),
              ),
              Icon(PlixIcons.chev, size: PlixIcon.md, color: px.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// S67 · Recently deleted (/me/activity/deleted, /library/deleted): documents kept 30 days after Delete, each with
/// Restore and Delete now.
class S67RecentlyDeletedScreen extends StatefulWidget {
  const S67RecentlyDeletedScreen({super.key, required this.session, this.now});

  final AppSession session;
  final DateTime? now;

  @override
  State<S67RecentlyDeletedScreen> createState() => _S67RecentlyDeletedScreenState();
}

class _S67RecentlyDeletedScreenState extends State<S67RecentlyDeletedScreen> {
  final Set<String> _busy = {};

  Future<void> _restore(TrashItem t) async {
    setState(() => _busy.add(t.doc.id));
    final ok = await widget.session.restoreFromTrash(t.doc.id);
    if (!mounted) return;
    setState(() => _busy.remove(t.doc.id));
    if (ok) {
      showPlixSnack(context, 'Restored to your Library', action: 'Open', onAction: () => context.push('/library/doc/${t.doc.id}'));
    } else {
      showPlixSnack(context, 'We couldn’t restore that. Try again.');
    }
  }

  Future<void> _erase(TrashItem t) async {
    final ok = await showPlixConfirmDialog(
      context,
      title: 'Delete ${t.doc.title} now?',
      body: 'This deletes all ${PlixFormat.countNoun(t.doc.pages, 'page', 'pages')} from this phone. This can’t be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await widget.session.eraseFromTrash(t.doc.id);
    if (mounted) showPlixSnack(context, 'Deleted for good');
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Scaffold(
      backgroundColor: px.background,
      appBar: plixBackBar(context, 'Recently deleted'),
      body: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) {
          final items = widget.session.trash;
          final now = widget.now ?? DateTime.now();
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s2, PlixSpace.insetScreen, PlixSpace.s4),
                  child: Text(
                    'Deleted documents stay here for ${Trash.keep.inDays} days, then they’re deleted for good. Published copies stay public until you make them private.',
                    style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                  ),
                ),
              ),
              if (items.isEmpty)
                const SliverToBoxAdapter(
                  child: PlixState(art: 's11-empty-folder', headline: 'Nothing deleted', body: 'Documents you delete wait here for 30 days.'),
                )
              else
                SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final t = items[i];
                    final left = t.daysLeft(now);
                    final busy = _busy.contains(t.doc.id);
                    return ActivityRow(
                      icon: PlixIcons.files,
                      title: t.doc.title,
                      meta: '${PlixFormat.countNoun(t.doc.pages, 'page', 'pages')} · '
                          '${left <= 1 ? 'Deleted for good tomorrow' : '${PlixFormat.count(left)} days left'}',
                      first: i == 0,
                      action: 'Restore',
                      busy: busy,
                      onAction: busy ? null : () => _restore(t),
                      extra: IconButton(
                        tooltip: 'Delete now',
                        onPressed: busy ? null : () => _erase(t),
                        icon: Icon(PlixIcons.del, color: px.inkMuted),
                      ),
                    );
                  },
                ),
              SliverToBoxAdapter(child: SizedBox(height: PlixNavDock.listBottomPad(context))),
            ],
          );
        },
      ),
    );
  }
}
