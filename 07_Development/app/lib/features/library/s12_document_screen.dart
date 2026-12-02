import 'dart:io';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/rendering.dart' show CustomSemanticsAction, RenderSliver;
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/activity_log.dart';
import '../../core/services/doc_history.dart';
import '../../core/services/document_files.dart';
import '../../core/services/image_compressor.dart';
import '../../core/services/share_as_pdf.dart';
import '../../core/services/share_stamp.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../capture/adjust_edges_screen.dart';
import '../publish/moment/moment_c_toast.dart';
import '../publish/widgets/update_prompt.dart';
import '../../router/routes.dart';
import '../../ui/pages_added.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
import '../../ui/spring_to.dart';
import '../../ui/share_origin.dart';
import 'widgets/doc_page_tile.dart';
import 'widgets/document_page_image.dart';
import 'widgets/history_sheet.dart';
import 'widgets/library_menu.dart';
import 'widgets/page_order.dart';
import 'widgets/page_replace.dart';

/// S12 · Document, B · Album header (Mikky n094): no picture, the grid is the picture. Title, one facts line with Edit
/// pages beside it, the pages by class (newest first), and a near-black Publish on Scan's line.
class S12DocumentScreen extends StatefulWidget {
  const S12DocumentScreen({super.key, required this.session, required this.docId});

  final AppSession session;
  final String docId;

  @override
  State<S12DocumentScreen> createState() => _S12DocumentScreenState();
}

class _S12DocumentScreenState extends State<S12DocumentScreen> {
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _titled = ValueNotifier(false);
  bool _tipDismissed = false;

  /// Pages that just arrived from S21 (T1), while their bar is up.
  PagesAddedRun? _added;
  final GlobalKey _newGroup = GlobalKey();

  /// Undo took the newest pages out: the rest of the grid closes over this much.
  double _closing = 0;
  int _closed = 0;

  /// Hold a page and drag it (Mikky, 30 Nov: "rearrange their notes"). One token per page as it sits on screen, so a
  /// page keeps its tile (and its drawn picture) while it moves, and [_src] says where each one is in the file now.
  List<int> _ids = const [];
  Map<int, int> _src = const {};
  int _nextId = 0;
  List<int>? _before; // the order when the lift started
  bool _saving = false;

  /// How far the held page has travelled. Hold and let go without moving it opens the page's menu (Edit page).
  double _travel = 0;

  /// Bumped when a page's picture is rewritten in place (Edit page, its Undo), so its tile draws it again.
  final Map<int, int> _rev = {};

  /// Delete page: the tile on its way out while the file is written, and the one Undo just put back.
  final Set<int> _leaving = {};
  final Set<int> _arriving = {};

  void _syncIds(int pages) {
    if (_ids.length == pages) return;
    _ids = [for (var i = 0; i < pages; i++) _nextId++];
    _src = {for (var i = 0; i < pages; i++) _ids[i]: i};
  }

  /// Only the student's own pages move, and not while T1's new pages are still landing (their Undo puts the old file
  /// back).
  bool _canMove(PlixDocument doc) =>
      doc.id.startsWith('doc_') && widget.session.documents.any((d) => d.id == doc.id) && doc.pages > 1 && !(_added?.barUp ?? false);

  void _lift() {
    _before = [..._ids];
    _travel = 0;
  }

  /// The lifted page took [target]'s place: the pages between make room, and the tick says it crossed a slot.
  void _over(int lifted, int target) {
    if (lifted == target) return;
    setState(() => PageOrder.move([_ids], lifted, target));
    PlixPageTile.reorderTick();
  }

  void _drop(String docId, {VoidCallback? onStill}) {
    final before = _before;
    _before = null;
    if (!mounted || before == null) return;
    if (listEquals(before, _ids)) {
      // Held and let go where it was: the page's menu, as a hold does on a page that can't move.
      if (_travel < PlixSpace.s4) onStill?.call();
      return;
    }
    _commit(docId, before, undoable: true);
  }

  /// The page's own menu (hold a page). Edit page needs the scanned picture kept beside the document.
  void _pageMenu(BuildContext anchor, PlixDocument doc, int id) {
    LibraryMenu.show(anchor, [
      LibraryMenuEntry(label: 'Open', icon: PhosphorIconsRegular.eye, onSelected: () => context.push('/viewer/doc/${doc.id}?page=${_src[id]! + 1}')),
      LibraryMenuEntry(label: 'Edit page', icon: PhosphorIconsRegular.crop, onSelected: _saving ? null : () => _editPage(doc, id)),
      const LibraryMenuEntry.divider(),
      LibraryMenuEntry(label: 'Delete page', icon: PlixIcons.del, destructive: true, onSelected: _canDelete ? () => _deletePage(doc, id) : null),
    ]);
  }

  /// Not while another write is going, nor while T1's new pages are landing (their Undo puts the old file back).
  bool get _canDelete => !_saving && _leaving.isEmpty && !(_added?.barUp ?? false);

  static double _mb(int bytes) => double.parse((bytes / 1000000).toStringAsFixed(2));

  /// Delete page (Mikky, S12 note: "I should be able to delete now"). No "Are you sure?": Undo is the safety, as in
  /// S13. The tile fades out while the file is written; then the count, size and classes follow, and an empty class
  /// goes. The only page left can't go on its own: the document goes instead, behind its own confirm.
  Future<void> _deletePage(PlixDocument doc, int id) async {
    final page = _src[id];
    if (page == null || !_canDelete) return;
    if (doc.pages <= 1) {
      showPlixSnack(context, 'A document keeps at least one page.', action: 'Delete document', onAction: () => _delete(doc));
      return;
    }
    final out = PlixMotion.of(PlixMotion.stateChange, reduce: MediaQuery.disableAnimationsOf(context)).duration;
    setState(() {
      _saving = true;
      _leaving.add(id);
    });
    final before = widget.session.documents.where((x) => x.id == doc.id).firstOrNull ?? doc;
    final note = HistoryNote(action: 'deletePage', label: 'Deleted page ${page + 1}', before: before, page: page);
    try {
      final done = await Future.wait<Object?>([PageOrder.deletePage(doc.id, page, note: note), Future<void>.delayed(out)]);
      final d = done.first! as DeletedPage;
      if (!mounted) return;
      final was = widget.session.documents.where((x) => x.id == doc.id).firstOrNull ?? doc;
      final at = _ids.indexOf(id);
      setState(() {
        _leaving.remove(id);
        _ids = [..._ids]..remove(id);
        _src = {for (var i = 0; i < _ids.length; i++) _ids[i]: i};
        _saving = false;
      });
      // A Live document's "Changed since publishing" (PublishUpdatePrompt) looks again when the document moves.
      widget.session.updateDocument(was.copyWith(
        pages: was.pages - 1,
        mb: d.bytes > 0 ? _mb(d.bytes) : null,
        sessions: PageOrder.sessionsWithout(was.sessions, page, was.pages),
      ));
      final logged = ActivityLog.add(
        ActivityKind.deletedPage,
        'Deleted page ${page + 1} of ${was.title}',
        target: doc.id,
        route: '/library/doc/${doc.id}',
        undo: d.historyId == null ? null : ActivityUndo.history(doc.id, d.historyId!),
      );
      showPlixSnack(context, 'Page deleted', action: 'Undo', onAction: () => _undoDelete(d, id, at, was, logged.id));
    } on LastPageException {
      if (!mounted) return;
      setState(() {
        _leaving.remove(id);
        _saving = false;
      });
      showPlixSnack(context, 'A document keeps at least one page.', action: 'Delete document', onAction: () => _delete(doc));
    } catch (e) {
      debugPrint('S12 delete page: $e');
      if (!mounted) return;
      setState(() {
        _leaving.remove(id);
        _saving = false;
      });
      showPlixSnack(context, 'We couldn’t delete that page. Your document hasn’t changed.');
    }
  }

  /// Undo for Delete page: the PDF and picture as they were, the page back in its place and its class with it.
  Future<void> _undoDelete(DeletedPage d, int id, int at, PlixDocument was, String logged) async {
    if (!mounted || _saving) return;
    setState(() => _saving = true);
    try {
      final bytes = await PageOrder.restorePage(d);
      if (!mounted) return;
      final now = widget.session.documents.where((x) => x.id == d.docId).firstOrNull;
      setState(() {
        if (!_ids.contains(id) && at >= 0 && at <= _ids.length) {
          _ids = [..._ids]..insert(at, id);
          _src = {for (var i = 0; i < _ids.length; i++) _ids[i]: i};
          _arriving.add(id);
        }
        _saving = false;
      });
      if (now != null) widget.session.updateDocument(now.copyWith(pages: was.pages, mb: bytes > 0 ? _mb(bytes) : was.mb, sessions: was.sessions));
      ActivityLog.markUndone(logged);
    } catch (e) {
      debugPrint('S12 undo delete page: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      showPlixSnack(context, 'We couldn’t undo that. The page is still deleted.');
    }
  }

  /// Edit page (crop, turn, filter) for one page, written into the document with Undo.
  Future<void> _editPage(PlixDocument doc, int id) async {
    final page = _src[id];
    if (page == null || _saving) return;
    final picture = await PageReplace.picture(doc.id, page, doc.pages);
    if (!mounted) return;
    if (picture == null) {
      showPlixSnack(context, 'Only scanned pages can be edited.');
      return;
    }
    final work = await PageReplace.workDir(doc.id);
    if (!mounted) return;
    final edited = await EditPageScreen.open(context, imagePath: picture, outputPath: '${work.path}/edited_${DateTime.now().microsecondsSinceEpoch}.jpg');
    if (edited == null || edited.edit.isNone || !mounted) {
      await DocumentFiles.deleteQuietly(work.path);
      return;
    }
    setState(() => _saving = true);
    try {
      // Compressed like every scanned page (FR-DOC-05), then swapped in.
      final out = await Directory('${work.path}/out').create(recursive: true);
      final pages = await ImageCompressor.compressAll(sources: [edited.path], outDir: out.path, quality: PageQuality.standard);
      final p = pages.first;
      final before = widget.session.documents.where((x) => x.id == doc.id).firstOrNull ?? doc;
      final r = await PageReplace.replace(doc.id, page, p.path, p.width, p.height,
          note: HistoryNote(action: 'editPage', label: 'Edited page ${page + 1}', before: before, page: page));
      await DocumentFiles.deleteQuietly(work.path);
      final logged = ActivityLog.add(
        ActivityKind.editedPage,
        'Edited page ${page + 1} of ${before.title}',
        target: doc.id,
        route: '/library/doc/${doc.id}',
        undo: r.historyId == null ? null : ActivityUndo.history(doc.id, r.historyId!),
      );
      if (!mounted) return;
      _pageWritten(doc.id, id, r.bytes);
      showPlixSnack(context, 'Page edited', action: 'Undo', onAction: () async {
        try {
          final bytes = await PageReplace.undo(r);
          ActivityLog.markUndone(logged.id);
          if (mounted) _pageWritten(doc.id, id, bytes);
        } catch (_) {
          if (mounted) showPlixSnack(context, 'We couldn’t undo that. Your page is as edited.');
        }
      });
    } catch (e) {
      debugPrint('S12 edit page: $e');
      await DocumentFiles.deleteQuietly(work.path);
      if (!mounted) return;
      setState(() => _saving = false);
      showPlixSnack(context, 'We couldn’t edit that page. Your document hasn’t changed.');
    }
  }

  void _pageWritten(String docId, int id, int bytes) {
    setState(() {
      _saving = false;
      _rev[id] = (_rev[id] ?? 0) + 1;
    });
    final d = widget.session.documents.where((d) => d.id == docId).firstOrNull;
    if (d != null && bytes > 0) widget.session.updateDocument(d.copyWith(mb: double.parse((bytes / 1000000).toStringAsFixed(2))));
  }

  /// Move a page one place for screen readers (no hold-and-drag there), inside its class.
  void _nudge(String docId, int id, int target) {
    if (_saving) return;
    final before = [..._ids];
    setState(() => PageOrder.move([_ids], id, target));
    _commit(docId, before, undoable: true);
  }

  /// Writes what's on screen into the document. If it can't, the pages go back where they were and nothing changed.
  Future<void> _commit(String docId, List<int> was, {required bool undoable}) async {
    final ids = [..._ids];
    final order = [for (final t in ids) _src[t]!];
    setState(() => _saving = true);
    final before = widget.session.documents.where((d) => d.id == docId).firstOrNull;
    String? kept;
    try {
      final bytes = await PageOrder.save(
        docId,
        order,
        // The Undo's own write isn't a new step in History.
        note: undoable && before != null ? HistoryNote(action: 'reorder', label: 'Moved pages', before: before) : null,
        onKept: (h) => kept = h,
      );
      if (!mounted) return;
      setState(() {
        _src = {for (var i = 0; i < ids.length; i++) ids[i]: i};
        _saving = false;
      });
      final doc = widget.session.documents.where((d) => d.id == docId).firstOrNull;
      if (doc != null && bytes > 0) widget.session.updateDocument(doc.copyWith(mb: double.parse((bytes / 1000000).toStringAsFixed(2))));
      if (!undoable) return;
      final logged = before == null
          ? null
          : ActivityLog.add(
              ActivityKind.movedPages,
              'Moved pages in ${before.title}',
              target: docId,
              route: '/library/doc/$docId',
              undo: kept == null ? null : ActivityUndo.history(docId, kept!),
            );
      if (!mounted) return;
      showPlixSnack(context, 'Pages reordered', action: 'Undo', onAction: () {
        if (!mounted || _saving || _ids.length != was.length) return;
        setState(() => _ids = was);
        _commit(docId, ids, undoable: false);
        if (logged != null) ActivityLog.markUndone(logged.id);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ids = was;
        _saving = false;
      });
      showPlixSnack(context, 'We couldn’t move that page. Your document hasn’t changed.');
    }
  }

  Future<void> _welcomeAdded() async {
    if (PagesAdded.current.value?.docId != widget.docId || !mounted) return;
    final route = ModalRoute.of(context);
    await Future<void>.delayed(const Duration(milliseconds: 350)); // the screen is on show first
    final a = PagesAdded.current.value;
    if (!mounted || a == null || a.docId != widget.docId || !(route?.isActive ?? true) || _added?.added == a) return;
    final run = PagesAddedRun(a, reduce: MediaQuery.disableAnimationsOf(context));
    _added?.dispose();
    setState(() => _added = run..addListener(_onSessionChanged));
    if (_scroll.hasClients) _scroll.jumpTo(0); // newest class is at the top
  }

  Future<void> _undoAdded() async {
    final run = _added;
    if (run == null) return;
    final box = _newGroup.currentContext?.findRenderObject() as RenderSliver?;
    final double height = box?.geometry?.scrollExtent ?? 0;
    final pages = _findDoc()?.pages;
    await run.undo();
    if (!mounted) return;
    if (_findDoc() == null) return widget.session.documents.isEmpty ? context.go(R.s30) : _back();
    if (_findDoc()?.pages != pages) {
      setState(() {
        _closing = height;
        _closed++;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _titled.value = _scroll.offset > PlixSpace.s10);
    widget.session.addListener(_onSessionChanged);
    versionRestored.addListener(_onVersionRestored);
    PagesAdded.current.addListener(_welcomeAdded);
    WidgetsBinding.instance.addPostFrameCallback((_) => _welcomeAdded());
  }

  @override
  void didUpdateWidget(S12DocumentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_onSessionChanged);
      widget.session.addListener(_onSessionChanged);
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    versionRestored.removeListener(_onVersionRestored);
    PagesAdded.current.removeListener(_welcomeAdded);
    _added?.removeListener(_onSessionChanged);
    _added?.dispose();
    _scroll.dispose();
    _titled.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  /// A version from History was written back: every page is drawn again from the file as it now stands.
  void _onVersionRestored() {
    if (!mounted) return;
    setState(() {
      _ids = const [];
      _rev.clear();
      _gen++;
    });
  }

  int _gen = 0;

  PlixDocument? _findDoc() {
    try {
      return widget.session.documents.firstWhere((d) => d.id == widget.docId);
    } catch (_) {}

    try {
      final res = widget.session.downloadedResources.firstWhere((r) => r.id == widget.docId);
      final rawCourse = res.courseCode.isNotEmpty
          ? res.courseCode
          : (RegExp(r'\b([A-Z]{3}\s*\d{3})\b', caseSensitive: false).firstMatch(res.title)?.group(1) ?? '');
      final course = rawCourse.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
      return PlixDocument(
        id: res.id,
        title: res.title,
        pages: res.pages,
        mb: res.mb,
        updatedAt: DateTime.now(),
        status: 'private',
        courseCode: course,
        folder: course.isNotEmpty ? course : null,
      );
    } catch (_) {}

    try {
      final res = widget.session.savedResources.firstWhere((r) => r.id == widget.docId);
      final rawCourse = res.courseCode.isNotEmpty
          ? res.courseCode
          : (RegExp(r'\b([A-Z]{3}\s*\d{3})\b', caseSensitive: false).firstMatch(res.title)?.group(1) ?? '');
      final course = rawCourse.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
      return PlixDocument(
        id: res.id,
        title: res.title,
        pages: res.pages,
        mb: res.mb,
        updatedAt: DateTime.now(),
        status: 'private',
        courseCode: course,
        folder: course.isNotEmpty ? course : null,
      );
    } catch (_) {}

    if (widget.docId == 'mth101') {
      return PlixDocument(
        id: 'mth101',
        title: 'MTH 101 notes',
        pages: 4,
        mb: 0.7,
        updatedAt: DateTime(2026, 11, 3, 12, 0),
        status: 'private',
        courseCode: 'MTH 101',
        sessions: [
          ClassSession(date: DateTime(2026, 11, 3, 12, 0), pageCount: 4),
        ],
      );
    }

    return null;
  }

  bool get _own => widget.docId.startsWith('doc_') || widget.session.documents.any((d) => d.id == widget.docId);

  void _signInOr(SignInReason reason, String route) =>
      context.push(widget.session.signedIn ? route : '${R.s05}?reason=${reason.name}');

  Future<void> _rename(PlixDocument doc) async {
    final name = (await showPlixTextFieldDialog(
      context,
      title: 'Rename document',
      fieldLabel: 'Name',
      confirmLabel: 'Save',
      cancelLabel: 'Cancel',
      initialValue: doc.title,
    ))
        ?.trim();
    if (name == null || name.isEmpty || name == doc.title) return;
    widget.session.renameDocument(doc.id, name);
  }

  Future<void> _subject(PlixDocument doc) async {
    final v = (await showPlixTextFieldDialog(
      context,
      title: 'Subject',
      fieldLabel: 'Subject (optional)',
      confirmLabel: 'Save',
      cancelLabel: 'Cancel',
      initialValue: doc.subject,
    ))
        ?.trim();
    if (v == null || v == doc.subject) return;
    widget.session.updateDocument(doc.copyWith(subject: v));
  }

  Future<void> _move(PlixDocument doc) async {
    final picked = await showDialog<(String?,)>(
      context: context,
      builder: (ctx) => _MoveDialog(doc: doc, session: widget.session),
    );
    if (picked == null) return;
    widget.session.moveDocumentToFolder(doc.id, picked.$1);
  }

  Future<void> _delete(PlixDocument doc) async {
    final live = doc.status == 'live';
    final ok = await showPlixConfirmDialog(
      context,
      title: 'Delete ${doc.title}?',
      body: 'It moves to Recently deleted for 30 days, then it’s deleted for good. You can restore it from Me → Activity.'
          '${live ? '\n\nA published version stays public until you make it private.' : ''}',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final session = widget.session;
    session.deleteDocument(doc.id);
    _back();
    showPlixSnackOn(messenger, 'Moved to Recently deleted', action: 'Undo', onAction: () async {
      if (!await session.restoreFromTrash(doc.id)) showPlixSnackOn(messenger, 'We couldn’t restore that. It’s still in Recently deleted.');
    });
  }

  Future<void> _shareFile(PlixDocument doc) async {
    final path = doc.pageImages.isEmpty ? null : doc.pageImages.first;
    if (path == null || !path.endsWith('.pdf')) return;
    try {
      // Every shared PDF carries the Plix stamp now, private ones too (Mikky, 2026-12-01: revises FR-PUB-23), and is
      // named "<title> · Plix.pdf". ShareStamp falls back to the original file.
      final stamped = await ShareStamp.stampedCopy(pdfPath: path, handle: widget.session.userProfile.handle);
      final shared = await ShareAsPdf.named(stamped, title: doc.title);
      if (!mounted) return;
      await Share.shareXFiles([XFile(shared, mimeType: 'application/pdf')], subject: doc.title, sharePositionOrigin: shareOrigin(context));
    } catch (_) {
      if (mounted) showPlixSnack(context, 'We couldn’t open that file. Try again.');
    }
  }

  void _back() => context.canPop() ? context.pop() : context.go(R.s10);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final doc = _findDoc();
    if (doc == null) {
      return Scaffold(
        backgroundColor: px.background,
        appBar: AppBar(leading: IconButton(tooltip: 'Back', icon: Icon(PlixIcons.back, color: px.ink), onPressed: _back)),
        body: const Center(child: Text('Document not found')),
      );
    }
    // Publish goes once it's In review or Live (n094).
    final canPublish = doc.status != 'live' && doc.status != 'review';
    const double pubH = PlixSpace.touchTarget;
    return Scaffold(
      backgroundColor: px.background,
      appBar: _bar(context, doc),
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverToBoxAdapter(child: _head(context, doc)),
              if (_closing > 0)
                SliverToBoxAdapter(
                  key: ValueKey(_closed),
                  child: SpringTo(
                    from: _closing,
                    to: 0,
                    spring: PlixMotion.navLensTrail,
                    builder: (context, h, _) => SizedBox(height: h < 0 ? 0 : h),
                  ),
                ),
              ..._classes(context, doc),
              SliverToBoxAdapter(child: SizedBox(height: PlixNavDock.listBottomPad(context, scan: true))),
            ],
          ),
          if (_added != null)
            Positioned(
              left: PlixC.navCapsuleMarginX,
              right: PlixC.navCapsuleMarginX + PlixC.navCapsuleScanSize + PlixSpace.s5,
              bottom: PlixNavDock.clearHeight(context) + PlixC.navCapsuleScanLift,
              child: PagesAddedBar(
                key: ObjectKey(_added),
                run: _added!,
                before: _pagesBefore(doc),
                page: (i) => DocumentPageImage(docId: doc.id, page: i, total: doc.pages),
                onUndo: _undoAdded,
              ),
            ),
          if (canPublish && !(_added?.barUp ?? false))
            Positioned(
              right: PlixC.navCapsuleMarginX + PlixC.navCapsuleScanSize + PlixSpace.s5,
              bottom: PlixNavDock.clearHeight(context) + PlixC.navCapsuleScanLift + (PlixC.navCapsuleScanSize - pubH) / 2,
              child: ValueListenableBuilder<int>(
                valueListenable: plixSnackShowing,
                builder: (context, snacks, child) => Visibility(visible: snacks == 0, maintainState: true, child: child!),
                child: PlixQuietButton(
                  dark: true,
                  icon: PlixIcons.publish,
                  label: 'Publish',
                  onTap: () => _signInOr(SignInReason.publish, '/publish/${doc.id}'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  PreferredSizeWidget _bar(BuildContext context, PlixDocument doc) {
    final px = PlixTheme.of(context);
    final hasFile = doc.pageImages.isNotEmpty && doc.pageImages.first.endsWith('.pdf');
    return AppBar(
      toolbarHeight: PlixC.appBarHeight,
      leading: IconButton(tooltip: 'Back', icon: Icon(PlixIcons.back, color: px.ink), onPressed: _back),
      titleSpacing: PlixC.appBarTitleGap,
      title: ValueListenableBuilder<bool>(
        valueListenable: _titled,
        builder: (context, on, child) => AnimatedOpacity(
          opacity: on ? 1 : 0,
          duration: PlixMotion.stateChange.duration,
          curve: PlixMotion.stateChange.curve,
          child: child,
        ),
        child: ExcludeSemantics(
          child: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.headlineSmall.copyWith(color: px.ink)),
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(PlixIcons.send, color: px.ink),
          tooltip: 'Send',
          onPressed: () => _signInOr(SignInReason.send, '${R.s42}?doc=${doc.id}'),
        ),
        // common.js moreMenu (S12-more), app-menu--top. Export and Make private wait for the backend (BLOCKED).
        LibraryMenuButton(
          tooltip: 'More options',
          color: px.ink,
          items: () => [
            LibraryMenuEntry(label: 'Rename', icon: PlixIcons.rename, onSelected: () => _rename(doc)),
            LibraryMenuEntry(label: 'Move to folder', icon: PlixIcons.move, onSelected: () => _move(doc)),
            LibraryMenuEntry(label: 'Subject', icon: PlixIcons.subject, onSelected: () => _subject(doc)),
            LibraryMenuEntry(label: 'Share file', icon: PlixIcons.share, onSelected: hasFile ? () => _shareFile(doc) : null),
            LibraryMenuEntry(
              label: 'History',
              icon: PhosphorIconsRegular.clockCounterClockwise,
              onSelected: _own && widget.session.documents.any((d) => d.id == doc.id) && !_saving ? () => showHistorySheet(context, widget.session, doc.id) : null,
            ),
            const LibraryMenuEntry.divider(),
            LibraryMenuEntry(label: 'Delete', icon: PlixIcons.del, destructive: true, onSelected: _own ? () => _delete(doc) : null),
          ],
        ),
        const SizedBox(width: PlixC.appBarPaddingX),
      ],
    );
  }

  Widget _head(BuildContext context, PlixDocument doc) {
    final px = PlixTheme.of(context);
    final classes = doc.sessions.isEmpty ? 1 : doc.sessions.length;
    final kind = switch (doc.status) {
      'live' => PlixStatusKind.live,
      'review' => PlixStatusKind.review,
      'needs_fix' => PlixStatusKind.needsFix,
      'removed' => PlixStatusKind.removed,
      'hidden' => PlixStatusKind.hidden,
      _ => null,
    };
    final sync = !widget.session.signedIn
        ? null
        : switch (doc.sync) { 'failed' => 'Backup failed', 'waiting' => 'Waiting to back up', _ => null };
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s2, PlixSpace.insetScreen, PlixSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.headlineSmall.copyWith(color: px.ink)),
          ),
          const SizedBox(height: PlixSpace.s1), // tighter head (Mikky, 2026-11-30: "too far apart")
          Row(
            children: [
              Expanded(
                child: Text(
                  '${PlixFormat.countNoun(_pagesNow(doc), 'page', 'pages')} · ${doc.mb} MB · ${PlixFormat.countNoun(classes, 'class', 'classes')}',
                  style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                ),
              ),
              const SizedBox(width: PlixSpace.s5),
              PlixQuietButton(
                icon: PlixIcons.edit,
                label: 'Edit pages',
                height: PlixSpace.s10,
                onTap: () => context.push('/edit-pages/${doc.id}'),
              ),
            ],
          ),
          if (kind != null || sync != null || doc.helped > 0)
            Padding(
              padding: const EdgeInsets.only(top: PlixSpace.s2),
              child: Wrap(
                spacing: PlixSpace.s4,
                runSpacing: PlixSpace.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (kind != null) PublishLiveIn(docId: doc.id, child: PlixStatus(kind: kind)), // publish moment C
                  if (doc.helped > 0)
                    Text(
                      'Helped ${PlixFormat.countNoun(doc.helped, 'student', 'students')}',
                      style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                    ),
                  if (sync != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          doc.sync == 'failed' ? PlixIcons.alert : PlixIcons.clock,
                          size: PlixIcon.sm,
                          color: doc.sync == 'failed' ? Theme.of(context).colorScheme.error : px.inkMuted,
                        ),
                        const SizedBox(width: PlixSpace.s2),
                        Text(sync, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                      ],
                    ),
                ],
              ),
            ),
          PublishShareRow(session: widget.session, doc: doc), // publish moment C: Share · Send to a handle
          PublishUpdatePrompt(session: widget.session, doc: doc), // FR-PUB-06: changed since publishing
          if (classes == 1 && _own && widget.session.documents.length == 1 && !_tipDismissed)
            Padding(
              padding: const EdgeInsets.only(top: PlixSpace.s5),
              child: _AddPagesTip(
                onAdd: () => context.push('${R.s20}?target=${doc.id}'),
                onDismiss: () => setState(() => _tipDismissed = true),
              ),
            ),
        ],
      ),
    );
  }

  /// The new pages are the last of the document; S21 always adds at the end.
  int _pagesBefore(PlixDocument doc) => (doc.pages - (_added?.added.count ?? 0)).clamp(0, doc.pages);

  int _pagesNow(PlixDocument doc) {
    final run = _added;
    return run == null || !run.barUp ? doc.pages : _pagesBefore(doc) + run.landed;
  }

  /// Page [n] on screen, in the class that runs from page [first] to [last]. Hold to lift it; drag to another place in
  /// the same class.
  Widget _tile(PlixDocument doc, int n, int first, int last, double w) {
    final run = _added;
    final id = _ids[n - 1];
    final page = _src[id]!; // from 0, in the file as it stands
    Widget tile({bool lifted = false}) => DocPageTile(
          pageNumber: n,
          lifted: lifted,
          onTap: lifted ? null : () => context.push('/viewer/doc/${doc.id}?page=${page + 1}'),
          child: DocumentPageImage(key: ValueKey('$id.${_rev[id] ?? 0}.$_gen'), docId: doc.id, page: page, total: doc.pages),
        );
    if (run != null && run.barUp && n > _pagesBefore(doc)) return AddedTile(run: run, index: n - 1 - _pagesBefore(doc), child: tile());
    final own = _own && widget.session.documents.any((d) => d.id == doc.id);
    final edit = {
      if (own) const CustomSemanticsAction(label: 'Edit page'): () => _editPage(doc, id),
      if (own) const CustomSemanticsAction(label: 'Delete page'): () => _deletePage(doc, id),
    };
    if (!_canMove(doc)) {
      if (!own) return KeyedSubtree(key: ValueKey(id), child: tile());
      return Builder(
        key: ValueKey(id),
        builder: (anchor) => GestureDetector(
          onLongPress: () => _pageMenu(anchor, doc, id),
          child: Semantics(customSemanticsActions: edit, child: _fade(id, tile())),
        ),
      );
    }
    bool mine(int other) {
      final at = _ids.indexOf(other) + 1;
      return other != id && at >= first && at <= last;
    }

    return DragTarget<int>(
      key: ValueKey(id),
      onWillAcceptWithDetails: (d) => mine(d.data),
      onMove: (d) {
        if (mine(d.data)) _over(d.data, id);
      },
      builder: (anchor, _, __) => LongPressDraggable<int>(
        data: id,
        maxSimultaneousDrags: _saving ? 0 : 1,
        onDragStarted: _lift,
        onDragUpdate: (d) => _travel += d.delta.distance,
        onDragEnd: (_) => _drop(doc.id, onStill: () => _pageMenu(anchor, doc, id)),
        feedback: SizedBox(width: w, child: Material(type: MaterialType.transparency, child: tile(lifted: true))),
        childWhenDragging: DocPageHole(pageNumber: n),
        child: Semantics(
          customSemanticsActions: {
            if (n > first) const CustomSemanticsAction(label: 'Move page earlier'): () => _nudge(doc.id, id, _ids[n - 2]),
            if (n < last) const CustomSemanticsAction(label: 'Move page later'): () => _nudge(doc.id, id, _ids[n]),
            ...edit,
          },
          child: _fade(id, tile()),
        ),
      ),
    );
  }

  /// A deleted page fades and settles back a little before the grid closes over it; one put back by Undo fades in.
  /// Always in the tree, so the page's drawn picture isn't dropped when its tile starts to leave.
  Widget _fade(int id, Widget child) {
    final leaving = _leaving.contains(id);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final spec = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    return IgnorePointer(
      ignoring: leaving,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: _arriving.contains(id) ? 0 : 1, end: leaving ? 0 : 1),
        duration: spec.duration,
        curve: spec.curve,
        onEnd: () {
          if (_arriving.contains(id) && mounted) setState(() => _arriving.remove(id));
        },
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.scale(scale: reduce ? 1 : 0.92 + 0.08 * t, child: child),
        ),
        child: child,
      ),
    );
  }

  static String _when(DateTime d) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hm = '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
    if (DateTime.now().difference(d).inDays < 7) return '${days[d.weekday - 1]} $hm';
    return '${d.day} ${months[d.month - 1]} $hm';
  }

  /// The pages by class, newest class first; page numbers stay in reading order.
  List<Widget> _classes(BuildContext context, PlixDocument doc) {
    final sessions = [...doc.sessions]..sort((a, b) => a.date.compareTo(b.date));
    final groups = <(DateTime, int, int)>[];
    var from = 1;
    for (final s in sessions) {
      final to = (from + s.pageCount - 1).clamp(0, doc.pages);
      if (to >= from) groups.add((s.date, from, to));
      from = to + 1;
    }
    if (from <= doc.pages) groups.insert(0, (doc.updatedAt, from, doc.pages));
    _syncIds(doc.pages);
    // A page moves only inside its own class: the header over it is when it was scanned, and a page from Monday's
    // class under Tuesday's date would be a lie. It also keeps the grid still under the finger (no headers vanish).
    return [
      for (final (i, (date, first, last)) in groups.reversed.indexed)
        SliverMainAxisGroup(key: i == 0 ? _newGroup : null, slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
            child: PlixSessionDivider(label: _when(date)),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
          sliver: SliverLayoutBuilder(builder: (context, c) {
            const gap = PlixC.pageGridGap;
            final w = (c.crossAxisExtent - gap * 2) / 3;
            final number = MediaQuery.textScalerOf(context).scale(PlixType.labelSmall.fontSize!) * PlixType.labelSmall.height!;
            return SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: gap,
                mainAxisSpacing: gap,
                // the page, 4 dp, the number's line (label-small at the phone's text size), then the row gap
                mainAxisExtent: w * PlixC.pageGridTileRatio + PlixSpace.s2 + number.ceilToDouble(),
              ),
              itemCount: last - first + 1,
              itemBuilder: (context, i) => _tile(doc, first + i, first, last, w),
              // a lifted page's tile moves with it as the others make room
              findChildIndexCallback: (key) {
                if (key is! ValueKey<int>) return null;
                final i = _ids.indexOf(key.value) - (first - 1);
                return i < 0 || i > last - first ? null : i;
              },
            );
          }),
        ),
        ]),
    ];
  }
}

/// The first document's prompt (S12-document state=empty, `.px-prompt.app-prompt`): 64 dp art, title, one line of
/// why, an ink "Add pages" (S12 overrides the Orchid action), dismiss.
class _AddPagesTip extends StatelessWidget {
  const _AddPagesTip({required this.onAdd, required this.onDismiss});

  final VoidCallback onAdd;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.only(start: PlixC.promptCardPadding, top: PlixC.promptCardPadding, end: PlixSpace.s4, bottom: PlixSpace.s4),
      decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixC.promptCardRadius)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PlixArt('t1-pages-added', width: PlixC.promptCardArtSize, height: PlixC.promptCardArtSize),
          const SizedBox(width: PlixC.promptCardGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add pages after every class', style: PlixType.titleMedium.copyWith(color: px.ink)),
                const SizedBox(height: PlixSpace.s2),
                Text(
                  'This stays one document all semester. Tap Add pages to scan the next class into it.',
                  style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                ),
                // the text button's own padding hangs outside the text column (`.px-prompt__actions` margin-left)
                Transform.translate(
                  offset: Offset(Directionality.of(context) == TextDirection.rtl ? PlixC.buttonTextPaddingX : -PlixC.buttonTextPaddingX, 0),
                  child: TextButton(
                    onPressed: onAdd,
                    style: TextButton.styleFrom(
                      foregroundColor: px.ink,
                      overlayColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(horizontal: PlixC.buttonTextPaddingX),
                    ),
                    child: const Text('Add pages'),
                  ),
                ),
              ],
            ),
          ),
          // `.px-prompt .px-iconbtn`: pulled 8 dp up, its tap area into the card's padding
          Transform.translate(
            offset: const Offset(0, -PlixSpace.s4),
            child: SizedBox.square(
              dimension: PlixC.promptCardDismissSize,
              child: IconButton(tooltip: 'Dismiss', onPressed: onDismiss, icon: Icon(PlixIcons.close, color: px.inkMuted)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoveDialog extends StatefulWidget {
  const _MoveDialog({required this.doc, required this.session});

  final PlixDocument doc;
  final AppSession session;

  @override
  State<_MoveDialog> createState() => _MoveDialogState();
}

class _MoveDialogState extends State<_MoveDialog> {
  late String? _pick = widget.doc.folder;

  void _choose(String? value) {
    if (_pick == value) return;
    HapticFeedback.selectionClick();
    setState(() => _pick = value);
  }

  /// S12-more v=move: radio rows (`.px-check` radio, the count under each folder), then New folder as a text button.
  Widget _option(BuildContext context, String? value, String label, int? count) {
    final px = PlixTheme.of(context);
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _choose(value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PlixC.radioTouchTarget),
          child: Row(
            children: [
              SizedBox.square(
                dimension: PlixC.radioTouchTarget,
                child: Radio<String?>(value: value),
              ),
              const SizedBox(width: PlixC.radioRowGap - PlixSpace.s4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: PlixSpace.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: PlixType.bodyLarge.copyWith(color: px.ink)),
                      if (count != null)
                        Text(
                          PlixFormat.countNoun(count, 'document', 'documents'),
                          style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final docs = widget.session.documents;
    return PlixDialog(
      title: 'Move ${widget.doc.title} to',
      confirmLabel: 'Move',
      cancelLabel: 'Cancel',
      onConfirm: _pick == widget.doc.folder ? null : () => Navigator.pop(context, (_pick,)),
      field: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
        child: SingleChildScrollView(
          child: RadioGroup<String?>(
            groupValue: _pick,
            onChanged: _choose,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _option(context, null, 'No folder', null),
                for (final f in widget.session.folders) _option(context, f.name, f.name, docs.where((d) => d.folder == f.name).length),
                Padding(
                  padding: const EdgeInsets.only(top: PlixSpace.s2),
                  child: TextButton.icon(
                    style: TextButton.styleFrom(overlayColor: Colors.transparent),
                    icon: const Icon(PlixIcons.folderAdd, size: PlixC.buttonIconSize),
                    label: const Text('New folder'),
                    onPressed: () async {
                      final name = (await showPlixTextFieldDialog(context, title: 'New folder', fieldLabel: 'Folder name', confirmLabel: 'Create', cancelLabel: 'Cancel'))?.trim();
                      if (name == null || name.isEmpty || !mounted) return;
                      if (!widget.session.folders.any((f) => f.name.toLowerCase() == name.toLowerCase())) widget.session.addFolder(name);
                      setState(() => _pick = widget.session.folders.firstWhere((f) => f.name.toLowerCase() == name.toLowerCase()).name);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
