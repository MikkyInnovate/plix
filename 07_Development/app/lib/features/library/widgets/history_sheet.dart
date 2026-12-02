import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/activity_log.dart';
import '../../../core/services/doc_history.dart';
import '../../../core/session.dart';
import '../../../data/models/models.dart';
import '../../../router/sheet_page.dart';
import '../../../ui/plix_snack.dart';
import '../../../ui/plix_state.dart';
import 'page_order.dart';

/// Bumped after a version is written back, so an open S12 draws every page again (same paths, new pictures).
final ValueNotifier<int> versionRestored = ValueNotifier(0);

/// Restores [entryId] of [docId] on the document's write line: the current state is kept first (so this can be
/// undone), the files go back, the Library follows, and Activity says so. Returns the id of the version kept of what
/// was there, or null when it couldn't (the snack is the caller's).
Future<String?> restoreVersion(AppSession session, String docId, String entryId) async {
  final doc = session.documents.where((d) => d.id == docId).firstOrNull;
  if (doc == null) return null;
  try {
    final (entry, bytes, keptId) = await PageOrder.enqueue(docId, () => restorer(docId, entryId, doc));
    session.applyVersion(docId, entry, bytes: bytes);
    versionRestored.value++;
    ActivityLog.markUndoneWhere((u) => u.kind == 'history' && u.entryId == entryId);
    final title = switch (entry.action) {
      'restore' => 'Undid the restore on ${doc.title}',
      'rename' => 'Changed the name back to ${entry.title}',
      _ => 'Undid “${entry.label}” in ${doc.title}',
    };
    ActivityLog.add(
      ActivityKind.restored,
      title,
      target: docId,
      route: '/library/doc/$docId',
      undo: keptId == null ? null : ActivityUndo.history(docId, keptId),
    );
    return keptId ?? '';
  } catch (e) {
    debugPrint('restore version: $e');
    return null;
  }
}

/// The real restore; tests swap it (dart:io doesn't finish inside a widget test's fake clock).
Future<(HistoryEntry, int, String?)> Function(String docId, String entryId, PlixDocument current) restorer =
    (docId, entryId, current) => DocHistory.restore(docId, entryId, current: current);

/// The History listing; tests swap it.
Future<List<HistoryEntry>> Function(String docId) historyLister = DocHistory.list;

IconData historyIcon(String action) => switch (action) {
      'deletePage' => PlixIcons.del,
      'editPage' => PhosphorIconsRegular.crop,
      'reorder' => PlixIcons.sort,
      'addPages' => PlixIcons.stack,
      'rename' => PlixIcons.rename,
      'restore' => PhosphorIconsRegular.arrowCounterClockwise,
      _ => PlixIcons.clock,
    };

/// S12 ⋮ → History: the versions kept on this phone, newest first, each with "Restore this version".
Future<void> showHistorySheet(BuildContext context, AppSession session, String docId) {
  final messenger = ScaffoldMessenger.of(context);
  return showPlixSheet<void>(
    context,
    title: 'History',
    builder: (sheet) => _HistoryList(session: session, docId: docId, messenger: messenger),
  );
}

class _HistoryList extends StatefulWidget {
  const _HistoryList({required this.session, required this.docId, required this.messenger});

  final AppSession session;
  final String docId;
  final ScaffoldMessengerState messenger;

  @override
  State<_HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends State<_HistoryList> {
  List<HistoryEntry>? _entries;
  String? _busy;

  @override
  void initState() {
    super.initState();
    historyLister(widget.docId).then((e) {
      if (mounted) setState(() => _entries = e);
    }, onError: (Object _) {
      if (mounted) setState(() => _entries = const []);
    });
  }

  Future<void> _restore(HistoryEntry e) async {
    if (_busy != null) return;
    setState(() => _busy = e.id);
    final kept = await restoreVersion(widget.session, widget.docId, e.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (kept == null) {
      showPlixSnackOn(widget.messenger, 'We couldn’t restore that version. Your document hasn’t changed.');
      return;
    }
    showPlixSnackOn(
      widget.messenger,
      'Version restored',
      action: kept.isEmpty ? null : 'Undo',
      onAction: kept.isEmpty
          ? null
          : () async {
              final back = await restoreVersion(widget.session, widget.docId, kept);
              if (back == null) showPlixSnackOn(widget.messenger, 'We couldn’t undo that.');
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final entries = _entries;
    if (entries == null) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: PlixSpace.s10), child: Center(child: CircularProgressIndicator()));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: PlixSpace.s2, bottom: PlixSpace.s4),
          child: Text(
            'Each change keeps the document as it was. Restore one to go back to it.',
            style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
          ),
        ),
        if (entries.isEmpty)
          const PlixState(headline: 'No changes yet', body: 'When you delete, edit, move or add pages, the version before shows up here.')
        else
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: px.surface, borderRadius: BorderRadius.circular(PlixRadius.control)),
            child: Column(
              children: [
                for (final (i, e) in entries.indexed) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, indent: PlixSpace.s5 + PlixSpace.s10 + PlixSpace.s5, color: px.line),
                  _VersionRow(entry: e, busy: _busy == e.id, enabled: _busy == null, onRestore: () => _restore(e)),
                ],
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: PlixSpace.s5),
          child: Text(
            'Plix keeps the last ${DocHistory.maxPerDoc} versions of each document on this phone.',
            style: PlixType.bodySmall.copyWith(color: px.inkMuted),
          ),
        ),
      ],
    );
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({required this.entry, required this.busy, required this.enabled, required this.onRestore});

  final HistoryEntry entry;
  final bool busy;
  final bool enabled;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final when = DocHistory.ago(entry.at);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(PlixSpace.s5, PlixSpace.s4, PlixSpace.s4, PlixSpace.s4),
        child: Row(
          children: [
            Container(
              width: PlixSpace.s10,
              height: PlixSpace.s10,
              decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.chip)),
              child: Icon(historyIcon(entry.action), size: PlixIcon.md, color: px.ink),
            ),
            const SizedBox(width: PlixSpace.s5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.bodyLarge.copyWith(color: px.ink)),
                  Text(
                    entry.files ? '$when · had ${PlixFormat.countNoun(entry.pages, 'page', 'pages')}' : when,
                    style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                  ),
                ],
              ),
            ),
            const SizedBox(width: PlixSpace.s4),
            PlixHitArea(
              onTap: enabled ? onRestore : null,
              child: PlixQuietButton(
                label: 'Restore this version',
                height: PlixSpace.s10,
                onTap: enabled ? onRestore : null,
                child: busy
                    ? const SizedBox.square(dimension: PlixIcon.sm, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Restore'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
