import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../router/sheet_page.dart';
import '../../../ui/plix_art.dart';
import '../../../ui/plix_state.dart';
import 'bookshelf_view.dart';

/// One thing on the shelf as the Arrange sheet lists it: a document, or a course binder of several (they move together).
class ArrangeItem {
  const ArrangeItem({required this.id, required this.title, required this.meta, required this.look, required this.docIds});

  final String id;
  final String title;
  final String meta;
  final BookLook look;

  /// The documents it stands for, in their order.
  final List<String> docIds;
}

/// S10 Arrange: the shelf as a list of its books, each with a grip. The shelf wraps books of different widths into
/// rows, so dragging on it would jump books between ledges; a list keeps one axis and a clear slot. Hold a row (or
/// press its grip) to lift it, a light tick each time it crosses a place (haptics.reorder-slot, as S13), Done saves.
/// Closing the sheet any other way keeps the shelf as it was. Folders aren't listed: they stay at the shelf's end.
///
/// Returns the documents' ids in the new order, or null when nothing was saved.
Future<List<String>?> showArrangeSheet(BuildContext context, List<ArrangeItem> items) {
  return showModalBottomSheet<List<String>>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: plixSheetScrim(context),
    sheetAnimationStyle: plixSheetMotion(context),
    builder: (context) => _ArrangeSheet(items: items),
  );
}

class _ArrangeSheet extends StatefulWidget {
  const _ArrangeSheet({required this.items});

  final List<ArrangeItem> items;

  @override
  State<_ArrangeSheet> createState() => _ArrangeSheetState();
}

class _ArrangeSheetState extends State<_ArrangeSheet> {
  static const double _rowH = PlixC.listRowTwoLineMinHeight;

  late final List<ArrangeItem> _items = [...widget.items];
  final ScrollController _scroll = ScrollController();

  // The slot the lifted row is over, for the tick: worked out from the pointer, since the list doesn't report it.
  int? _slot;
  double _downY = 0;
  double _grab = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double get _offset => _scroll.hasClients ? _scroll.offset : 0;

  void _start(int index) {
    _slot = index;
    _grab = _downY + _offset - index * _rowH;
  }

  void _move(PointerMoveEvent e) {
    if (_slot == null) return;
    final top = e.localPosition.dy + _offset - _grab;
    final slot = ((top + _rowH / 2) / _rowH).floor().clamp(0, _items.length - 1);
    if (slot == _slot) return;
    _slot = slot;
    PlixPageTile.reorderTick();
  }

  void _reorder(int from, int to) {
    setState(() => _items.insert(to > from ? to - 1 : to, _items.removeAt(from)));
  }

  void _done() => Navigator.pop(context, [for (final it in _items) ...it.docIds]);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final maxH = MediaQuery.sizeOf(context).height * 0.85;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetSheet),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text('Arrange your shelf', style: PlixType.headlineSmall.copyWith(color: px.ink))),
                  const SizedBox(height: PlixSpace.s2),
                  Text('Hold a book and drag it into place. Folders stay at the end.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                  const SizedBox(height: PlixSpace.s4),
                ],
              ),
            ),
            Flexible(
              child: Listener(
                onPointerDown: (e) => _downY = e.localPosition.dy,
                onPointerMove: _move,
                child: ReorderableListView.builder(
                  scrollController: _scroll,
                  shrinkWrap: true,
                  buildDefaultDragHandles: false,
                  itemExtent: _rowH,
                  itemCount: _items.length,
                  onReorderStart: _start,
                  onReorderEnd: (_) => _slot = null,
                  onReorder: _reorder,
                  proxyDecorator: (child, index, animation) => AnimatedBuilder(
                    animation: animation,
                    child: child,
                    builder: (context, c) {
                      final t = Curves.easeOut.transform(animation.value);
                      // The lifted row: the DS drag scale and the sticker shadow (S13's dragged page).
                      return Transform.scale(
                        scale: reduce ? 1 : 1 + (PlixC.pageGridDragScale - 1) * t,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: px.surface,
                            borderRadius: BorderRadius.circular(PlixRadius.card),
                            boxShadow: t > 0 ? px.stickerElevation : null,
                          ),
                          child: c,
                        ),
                      );
                    },
                  ),
                  itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
                    key: ValueKey(_items[i].id),
                    index: i,
                    child: _Row(item: _items[i], index: i, count: _items.length, onMove: (to) => _reorder(i, to)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, PlixSpace.s5, PlixSpace.insetSheet, PlixSpace.s6),
              child: PlixQuietButton(dark: true, expand: true, label: 'Done', onTap: _done),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item, required this.index, required this.count, required this.onMove});

  final ArrangeItem item;
  final int index;
  final int count;

  /// For TalkBack and VoiceOver, which can't drag: Move up / Move down, in [ReorderableListView]'s slot terms.
  final void Function(int to) onMove;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      label: '${item.title}, ${item.meta}, ${index + 1} of $count',
      customSemanticsActions: {
        if (index > 0) const CustomSemanticsAction(label: 'Move up'): () => onMove(index - 1),
        if (index < count - 1) const CustomSemanticsAction(label: 'Move down'): () => onMove(index + 2),
      },
      excludeSemantics: true,
      child: ColoredBox(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: PlixSpace.insetSheet, end: PlixSpace.s2),
          child: Row(
            children: [
              // A little cover in the book's colour and sticker, so the list reads as the shelf.
              Container(
                width: PlixC.listRowThumbWidth,
                height: PlixSpace.s12,
                padding: const EdgeInsets.all(PlixSpace.s1),
                decoration: BoxDecoration(color: item.look.color.bg, borderRadius: BorderRadius.circular(PlixC.listRowThumbRadius)),
                child: PlixArt(item.look.art, cover: true, width: PlixSpace.s9, height: PlixSpace.s9),
              ),
              const SizedBox(width: PlixC.listRowGap),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
                    Text(
                      item.meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                    ),
                  ],
                ),
              ),
              // The grip lifts at once; the rest of the row lifts on a hold, so the list still scrolls.
              ReorderableDragStartListener(
                index: index,
                child: SizedBox.square(
                  dimension: PlixSpace.touchTarget,
                  child: Icon(PhosphorIconsRegular.dotsSixVertical, size: PlixIcon.md, color: px.inkMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
