import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../ui/plix_snack.dart';
import 'widgets/document_page_image.dart';
import 'widgets/page_order.dart';

/// Off until the PDF engine can write a new page order. While it's off nothing on the phone changes, and leaving with
/// edits says so.
const bool _pageSavingLive = false;

/// S13 · Edit pages (A · The pile): tap to select, hold to move, Rotate and Delete in one row under the pages. Delete leads
/// to Undo, never "Are you sure?".
class S13EditPagesScreen extends StatefulWidget {
  const S13EditPagesScreen({super.key, required this.session, required this.docId});

  final AppSession session;
  final String docId;

  @override
  State<S13EditPagesScreen> createState() => _S13EditPagesScreenState();
}

/// A page where it came from (1-based), so its picture never changes as it moves.
class _Page {
  _Page(this.source);

  final int source;
  int turns = 0;
}

class _S13EditPagesScreenState extends State<S13EditPagesScreen> {
  late final PlixDocument? _doc = _find();
  late List<(String, List<_Page>)> _groups = _read();
  final Set<_Page> _selected = {};
  _Page? _dragging, _over;
  bool _edited = false;

  PlixDocument? _find() {
    for (final d in widget.session.documents) {
      if (d.id == widget.docId) return d;
    }
    return null;
  }

  static String _when(DateTime d) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hm = '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
    return DateTime.now().difference(d).inDays < 7 ? '${days[d.weekday - 1]} $hm' : '${d.day} ${months[d.month - 1]} $hm';
  }

  /// Reading order, page 1 first, by class.
  List<(String, List<_Page>)> _read() {
    final doc = _doc;
    if (doc == null) return [];
    final out = <(String, List<_Page>)>[];
    var n = 1;
    for (final s in [...doc.sessions]..sort((a, b) => a.date.compareTo(b.date))) {
      final to = math.min(n + s.pageCount, doc.pages + 1);
      if (to > n) out.add((_when(s.date), [for (; n < to; n++) _Page(n)]));
    }
    if (n <= doc.pages) out.add((_when(doc.updatedAt), [for (; n <= doc.pages; n++) _Page(n)]));
    return out;
  }

  void _toggle(_Page p) => setState(() => _selected.contains(p) ? _selected.remove(p) : _selected.add(p));

  void _rotate() => setState(() {
        _edited = true;
        for (final p in _selected) {
          p.turns++;
        }
      });

  void _delete() {
    final before = [for (final (t, ps) in _groups) (t, [...ps])];
    final gone = {..._selected};
    final wasEdited = _edited;
    setState(() {
      _edited = true;
      _groups = [for (final (t, ps) in _groups) (t, ps.where((p) => !gone.contains(p)).toList())];
      _selected.clear();
    });
    showPlixSnack(
      context,
      'Deleted ${PlixFormat.countNoun(gone.length, 'page', 'pages')}',
      action: 'Undo',
      onAction: () {
        if (!mounted) return;
        setState(() {
          _groups = before;
          _edited = wasEdited;
        });
      },
    );
  }

  /// [page] takes [target]'s place; [target] and what follows move along.
  void _drop(_Page page, _Page target) {
    if (page == target) return;
    setState(() {
      _edited = true;
      final groups = [for (final (t, ps) in _groups) (t, [...ps])];
      PageOrder.move([for (final (_, ps) in groups) ps], page, target);
      _groups = groups;
    });
  }

  void _leave() {
    if (_edited && !_pageSavingLive) {
      showPlixSnack(context, 'Page edits can’t be saved yet. Your document hasn’t changed.');
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final n = _selected.length;
    return PopScope(
      canPop: !_edited,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        setState(() => _edited = false);
        showPlixSnack(context, 'Page edits can’t be saved yet. Your document hasn’t changed.');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.pop();
        });
      },
      child: Scaffold(
        backgroundColor: px.background,
        appBar: AppBar(
          toolbarHeight: PlixC.appBarHeight,
          leading: IconButton(tooltip: 'Back to the document', icon: Icon(PlixIcons.back, color: px.ink), onPressed: _leaveBack),
          titleSpacing: PlixC.appBarTitleGap,
          title: Text('Edit pages', style: PlixType.headlineSmall.copyWith(color: px.ink)),
          actions: [
            TextButton(onPressed: _leaveBack, child: const Text('Done')),
            const SizedBox(width: PlixC.appBarPaddingX),
          ],
        ),
        body: _doc == null
            ? Center(child: Text('Document not found', style: PlixType.bodyLarge.copyWith(color: px.inkMuted)))
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s2, PlixSpace.insetScreen, PlixSpace.s4),
                      child: Text('Tap pages to select them. Hold one to move it.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                    ),
                  ),
                  ..._grid(),
                  const SliverToBoxAdapter(child: SizedBox(height: PlixSpace.s8)),
                ],
              ),
        bottomNavigationBar: _Tools(count: n, onRotate: n == 0 ? null : _rotate, onDelete: n == 0 ? null : _delete),
      ),
    );
  }

  void _leaveBack() {
    final edited = _edited;
    if (!edited) return _leave();
    Navigator.of(context).maybePop();
  }

  List<Widget> _grid() {
    var k = 0;
    return [
      for (final (label, pages) in _groups)
        if (pages.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
              child: PlixSessionDivider(label: label),
            ),
          ),
          () {
            final from = k;
            k += pages.length;
            // PlixPageTile keeps a 4 dp pad round each page for its "new" ground. The prototype's pages fill their
            // column with 8 dp between them (components.css .px-pages), so the grid takes the pad back: cells reach 4 dp
            // past the screen inset and touch, which leaves exactly the 8 dp gap between the papers.
            const pad = PlixC.pageGridNewPadding;
            return SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen - pad),
              sliver: SliverLayoutBuilder(builder: (context, c) {
                const gap = PlixC.pageGridGap - pad * 2;
                final w = (c.crossAxisExtent - gap * 2) / 3;
                final number = MediaQuery.textScalerOf(context).scale(PlixType.labelSmall.fontSize!) * PlixType.labelSmall.height!;
                return SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: gap,
                    mainAxisSpacing: PlixC.pageGridGap - pad,
                    mainAxisExtent: (w - pad * 2) * PlixC.pageGridTileRatio + pad * 2 + number.ceilToDouble(),
                  ),
                  itemCount: pages.length,
                  itemBuilder: (context, i) => _tile(pages[i], from + i + 1, w),
                );
              }),
            );
          }(),
        ],
    ];
  }

  Widget _tile(_Page p, int number, double w) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final spec = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    Widget paper() => ClipRect(
          child: AnimatedRotation(
            turns: p.turns / 4,
            duration: spec.duration,
            curve: spec.curve,
            child: AnimatedScale(
              scale: p.turns.isOdd ? 1 / PlixC.pageGridTileRatio : 1, // a page on its side fits the tile's width
              duration: spec.duration,
              curve: spec.curve,
              child: DocumentPageImage(docId: _doc!.id, page: p.source - 1, total: _doc.pages),
            ),
          ),
        );
    Widget tile({bool dragging = false}) => PlixPageTile(
          pageNumber: number,
          selected: !dragging && _selected.contains(p),
          dragging: dragging,
          onTap: dragging ? null : () => _toggle(p),
          child: paper(),
        );
    return DragTarget<_Page>(
      key: ObjectKey(p),
      onWillAcceptWithDetails: (d) => d.data != p,
      onMove: (_) {
        if (_over == p) return;
        PlixPageTile.reorderTick();
        setState(() => _over = p);
      },
      onLeave: (_) => setState(() {
        if (_over == p) _over = null;
      }),
      onAcceptWithDetails: (d) => _drop(d.data, p),
      builder: (context, candidates, _) => LongPressDraggable<_Page>(
        data: p,
        onDragStarted: () => setState(() => _dragging = p),
        onDragEnd: (_) => setState(() => _dragging = _over = null),
        feedback: SizedBox(
          width: w,
          child: Material(type: MaterialType.transparency, child: tile(dragging: true)),
        ),
        childWhenDragging: Opacity(opacity: PlixOpacity.disabledContainer, child: tile()),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: tile()),
            if (candidates.isNotEmpty && _dragging != null)
              PositionedDirectional(
                start: -PlixC.pageGridDragSlotWidth / 2, // cells touch: the slot sits on the seam, mid-way between papers
                top: PlixC.pageGridNewPadding,
                height: (w - PlixC.pageGridNewPadding * 2) * PlixC.pageGridTileRatio,
                child: const PlixDropSlot(),
              ),
          ],
        ),
      ),
    );
  }
}

/// How many are selected, and what can be done to them, in words.
class _Tools extends StatelessWidget {
  const _Tools({required this.count, required this.onRotate, required this.onDelete});

  final int count;
  final VoidCallback? onRotate, onDelete;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final style = TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s4));
    return DecoratedBox(
      decoration: BoxDecoration(color: px.background, border: Border(top: BorderSide(color: px.line))),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: const BoxConstraints(minHeight: PlixSpace.s14),
          padding: const EdgeInsetsDirectional.only(start: PlixSpace.insetScreen, end: PlixSpace.s4),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    count == 0 ? 'Nothing selected' : '${PlixFormat.count(count)} selected',
                    style: count == 0
                        ? PlixType.bodyMedium.copyWith(color: px.inkMuted)
                        : PlixType.titleSmall.copyWith(color: px.ink, fontFeatures: PlixType.tabular),
                  ),
                ),
              ),
              TextButton.icon(style: style, onPressed: onRotate, icon: const Icon(PlixIcons.refresh, size: PlixC.buttonIconSize), label: const Text('Rotate')),
              TextButton.icon(style: style, onPressed: onDelete, icon: const Icon(PlixIcons.del, size: PlixC.buttonIconSize), label: const Text('Delete')),
            ],
          ),
        ),
      ),
    );
  }
}
