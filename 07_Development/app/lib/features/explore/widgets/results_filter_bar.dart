import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../ui/press_feel.dart';

/// One filter of S31's row.
class ResultsFilter {
  const ResultsFilter({required this.id, required this.name, required this.any, required this.options});

  final String id;
  final String name;

  /// The option that clears the filter ("Any type").
  final String any;
  final List<String> options;
}

/// S31's filters, version C "In place" (Mikky n084; Prototypes/versions/s31-menu `?ver=c`, UI_Screens/S31-results/a-pile.html).
///
/// Closed: one sideways row of tone chips with no outline; a set chip is near-black and shows its value. Tapping a chip
/// turns the row into the filter's name plus its options as wrapped chips, and the results below are pushed down. The
/// name flies out of the chip on the nav-lens-trail spring and back into it on nav-scan-fall; the options come in from
/// space-4 to the left. A list of more than eight stays two lines tall: the name, then one sideways row.
///
/// The parent owns [open] (so Back and a tap outside can close it); this widget animates whatever it is given.
/// Reduced motion: opacity only, the height changes at once.
class ResultsFilterBar extends StatefulWidget {
  const ResultsFilterBar({
    super.key,
    required this.filters,
    required this.values,
    required this.open,
    required this.onOpen,
    required this.onChoose,
    this.enabled = true,
  });

  final List<ResultsFilter> filters;
  final Map<String, String> values;

  /// The id of the open filter, or null.
  final String? open;
  final ValueChanged<String?> onOpen;

  /// A null value is "Any": the filter is cleared.
  final void Function(String id, String? value) onChoose;
  final bool enabled;

  @override
  State<ResultsFilterBar> createState() => _ResultsFilterBarState();
}

class _ResultsFilterBarState extends State<ResultsFilterBar> with SingleTickerProviderStateMixin {
  /// 0 closed, 1 open. Drives the height, the name's flight and the options' entrance together.
  late final AnimationController _t = AnimationController.unbounded(vsync: this, value: widget.open == null ? 0 : 1);
  final ScrollController _row = ScrollController();
  final Map<String, GlobalKey> _chipKeys = {};
  final Map<String, FocusNode> _chipFocus = {};
  List<FocusNode> _optionFocus = [];

  /// The filter whose options are on screen; it stays while they close.
  String? _shown;

  /// Where the tapped chip sits, from where the name lands in the panel.
  Offset _flight = Offset.zero;

  GlobalKey _keyOf(String id) => _chipKeys.putIfAbsent(id, GlobalKey.new);
  FocusNode _focusOf(String id) => _chipFocus.putIfAbsent(id, () => FocusNode(debugLabel: 'filter $id'));

  @override
  void initState() {
    super.initState();
    _shown = widget.open;
    _t.addListener(_settled);
  }

  void _settled() {
    // Gone once it's closed to the eye; the spring's last thousandth isn't waited for.
    if (widget.open == null && _shown != null && _t.value.abs() < 0.002) setState(() => _shown = null);
  }

  @override
  void didUpdateWidget(ResultsFilterBar old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.open != null) {
      _shown = widget.open;
      _flight = _chipOffset(widget.open!);
      final stale = _optionFocus;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final n in stale) {
          n.dispose();
        }
      });
      _optionFocus = [for (var i = 0; i <= _filter(widget.open!).options.length; i++) FocusNode(debugLabel: 'option $i')];
      _drive(1, PlixMotion.navLensTrail, reduce);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.open == null) return;
        final i = _chosenIndex(_filter(widget.open!));
        if (i < _optionFocus.length) _optionFocus[i].requestFocus();
      });
    } else {
      if (old.open != null) _flight = _chipOffset(old.open!);
      _drive(0, PlixMotion.navScanFall, reduce);
      final id = old.open;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || id == null) return;
        _reveal(id);
        if (_optionFocus.any((n) => n.hasFocus)) _focusOf(id).requestFocus(); // focus returns to the chip
      });
    }
  }

  void _drive(double goal, SpringDescription spring, bool reduce) {
    if (reduce) {
      _t.animateTo(goal, duration: PlixMotion.reduced.duration, curve: PlixMotion.reduced.curve);
    } else {
      _t.animateWith(SpringSimulation(spring, _t.value, goal, _t.velocity, snapToEnd: true));
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _row.dispose();
    for (final n in [..._chipFocus.values, ..._optionFocus]) {
      n.dispose();
    }
    super.dispose();
  }

  ResultsFilter _filter(String id) => widget.filters.firstWhere((f) => f.id == id, orElse: () => widget.filters.first);
  int _chosenIndex(ResultsFilter f) {
    final v = widget.values[f.id];
    final i = v == null ? -1 : f.options.indexOf(v);
    return i + 1; // 0 is Any
  }

  /// The chip's top-left, from where the name sits in the panel (inset, the space-3 above a chip).
  Offset _chipOffset(String id) {
    final chip = _keyOf(id).currentContext?.findRenderObject() as RenderBox?;
    final bar = context.findRenderObject() as RenderBox?;
    if (chip == null || bar == null || !chip.attached || !chip.hasSize) return Offset.zero;
    return chip.localToGlobal(Offset.zero, ancestor: bar) - const Offset(PlixSpace.insetScreen, PlixSpace.s3);
  }

  /// Keeps a chip whole inside the sideways row (a longer value must stay on screen).
  void _reveal(String id) {
    final chip = _keyOf(id).currentContext?.findRenderObject() as RenderBox?;
    if (chip == null || !chip.attached || !_row.hasClients) return;
    final view = _row.position.context.notificationContext?.findRenderObject() as RenderBox?;
    if (view == null) return;
    final left = chip.localToGlobal(Offset.zero, ancestor: view).dx;
    final right = left + chip.size.width;
    final w = view.size.width;
    var to = _row.offset;
    if (left < PlixSpace.insetScreen) {
      to -= PlixSpace.insetScreen - left;
    } else if (right > w - PlixSpace.insetScreen) {
      to += right - (w - PlixSpace.insetScreen);
    }
    to = to.clamp(_row.position.minScrollExtent, _row.position.maxScrollExtent);
    if (to != _row.offset) _row.jumpTo(to);
  }

  void _tapChip(String id) {
    _reveal(id);
    widget.onOpen(id);
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.tab) {
      widget.onOpen(null);
      return KeyEventResult.handled;
    }
    final list = _optionFocus;
    if (list.isEmpty) return KeyEventResult.ignored;
    final i = list.indexWhere((n) => n.hasFocus);
    int? to;
    if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.arrowRight) to = i + 1;
    if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.arrowLeft) to = i - 1;
    if (k == LogicalKeyboardKey.home) to = 0;
    if (k == LogicalKeyboardKey.end) to = list.length - 1;
    if (to == null) return KeyEventResult.ignored;
    list[(to + list.length) % list.length].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final open = widget.open != null;
    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) {
        final t = _t.value;
        // Opacity follows motion.state-change (200 ms) while the spring is longer, so it is done in the first half.
        final fade = (t * 2).clamp(0.0, 1.0);
        return _Reveal(
          // Reduced motion: the height changes at once, only the opacity eases.
          t: reduce ? (open ? 1 : 0) : t,
          children: [
            IgnorePointer(
              ignoring: open,
              child: ExcludeSemantics(
                excluding: open,
                child: Opacity(opacity: 1 - fade, child: _chips(context)),
              ),
            ),
            if (_shown != null)
              IgnorePointer(
                ignoring: !open,
                child: ExcludeSemantics(
                  excluding: !open,
                  child: Opacity(opacity: fade, child: _panel(context, _filter(_shown!), reduce ? 1 : t)),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _chips(BuildContext context) {
    final maxW = MediaQuery.sizeOf(context).width - PlixSpace.insetScreen * 2;
    return Semantics(
      container: true,
      label: 'Filters',
      explicitChildNodes: true,
      child: SingleChildScrollView(
        controller: _row,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, f) in widget.filters.indexed) ...[
              if (i > 0) const SizedBox(width: PlixSpace.s4),
              Padding(
                // The chip is 32 tall; the space-3 above and below makes its touch area.
                padding: const EdgeInsets.symmetric(vertical: PlixSpace.s3),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxW),
                  child: Semantics(
                    container: true,
                    button: true,
                    expanded: widget.open == f.id,
                    label: widget.values[f.id] == null ? f.name : '${f.name}: ${widget.values[f.id]}',
                    onTap: widget.enabled ? () => _tapChip(f.id) : null,
                    child: ExcludeSemantics(
                      child: FilterChipFace(
                        key: _keyOf(f.id),
                        focusNode: _focusOf(f.id),
                        label: widget.values[f.id] ?? f.name,
                        on: widget.values[f.id] != null,
                        trailing: PlixIcons.down,
                        onTap: widget.enabled ? () => _tapChip(f.id) : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, ResultsFilter f, double t) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final long = f.options.length > 8;
    final chosen = _chosenIndex(f);
    final focus = _optionFocus.length == f.options.length + 1 ? _optionFocus : null;
    // The name flies from the chip to its place, and back into the chip on close.
    final head = Transform.translate(
      offset: reduce ? Offset.zero : _flight * (1 - t),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PlixSpace.s3),
        child: Semantics(
          container: true,
          button: true,
          label: 'Close ${f.name}',
          onTap: () => widget.onOpen(null),
          child: ExcludeSemantics(
            child: Pressable(
              onTap: () => widget.onOpen(null),
              child: SizedBox(
                height: PlixC.chipHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s1),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(f.name, style: PlixType.titleSmall.copyWith(color: px.ink)),
                      const SizedBox(width: PlixC.chipGap),
                      RotatedBox(quarterTurns: 2, child: Icon(PlixIcons.down, size: PlixC.chipIconSize, color: px.ink)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Options come in from space-4 to the left (.fo-chip), on the same spring.
    final slide = Offset(reduce ? 0 : -PlixSpace.s4 * (1 - t), 0);
    final options = [
      for (final (i, o) in [null, ...f.options].indexed)
        Transform.translate(
          offset: slide,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: PlixSpace.s3),
            child: Semantics(
              container: true,
              role: SemanticsRole.menuItemRadio,
              inMutuallyExclusiveGroup: true,
              checked: i == chosen,
              label: o ?? f.any,
              onTap: () => widget.onChoose(f.id, o),
              child: ExcludeSemantics(
                child: FilterChipFace(
                  focusNode: focus?[i],
                  label: o ?? f.any,
                  on: i == chosen,
                  leading: i == chosen ? PlixIcons.tick : null,
                  onTap: () => widget.onChoose(f.id, o),
                ),
              ),
            ),
          ),
        ),
    ];
    Widget menu(Widget child) => Semantics(container: true, role: SemanticsRole.menu, label: f.name, explicitChildNodes: true, child: child);
    Widget gap(int i, Widget c) => Padding(padding: EdgeInsetsDirectional.only(start: i == 0 ? 0 : PlixSpace.s4), child: c);
    // A tap between the options is still inside the panel: it doesn't close it.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Focus(
        onKeyEvent: _key,
        skipTraversal: true,
        child: long
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen), child: head),
                  menu(SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
                    child: Row(children: [for (final (i, c) in options.indexed) gap(i, c)]),
                  )),
                ],
              )
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  // a-pile.html .fr-opts: the name and the options share one wrapped flow; space-5 between lines (the
                  // space-3 above and below each chip), space-4 between chips.
                  child: menu(Wrap(spacing: PlixSpace.s4, crossAxisAlignment: WrapCrossAlignment.center, children: [head, ...options])),
                ),
              ),
      ),
    );
  }
}

/// A filter chip's face: tone with no outline; a set or chosen chip is near-black in light and the lifted layer in dark
/// (an inverse-surface fill turns into a light slab in dark). Press is a small scale, never a fill; the focus ring is ink.
class FilterChipFace extends StatelessWidget {
  const FilterChipFace({super.key, required this.label, required this.on, required this.onTap, this.leading, this.trailing, this.focusNode});

  final String label;
  final bool on;
  final VoidCallback? onTap;
  final IconData? leading;
  final IconData? trailing;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final night = Theme.of(context).brightness == Brightness.dark;
    final fill = on ? (night ? cs.surfaceContainerHighest : cs.inverseSurface) : px.surfaceContainerLow;
    final fg = on ? (night ? px.ink : cs.onInverseSurface) : px.ink;
    return Opacity(
      opacity: onTap == null ? PlixOpacity.disabledContent : 1,
      child: Pressable(
        onTap: onTap,
        focusNode: focusNode,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : PlixMotion.stateChange.duration,
          curve: PlixMotion.stateChange.curve,
          constraints: const BoxConstraints(minHeight: PlixC.chipHeight),
          padding: const EdgeInsets.symmetric(horizontal: PlixC.chipPaddingX, vertical: PlixSpace.s2),
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(PlixRadius.chip)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[Icon(leading, size: PlixC.chipIconSize, color: fg), const SizedBox(width: PlixC.chipGap)],
              Flexible(child: Text(label, style: PlixType.labelMedium.copyWith(color: fg))),
              if (trailing != null) ...[const SizedBox(width: PlixC.chipGap), Icon(trailing, size: PlixC.chipIconSize, color: fg)],
            ],
          ),
        ),
      ),
    );
  }
}

/// Gives to nav-capsule.press-scale under the finger, with a selection click on a real tap (PressFeel); no fill, no
/// ripple. Keyboard: Enter and Space activate, and an ink ring at the chip radius shows focus. Semantics come from the
/// caller, so the role (button, menu item radio) is theirs.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, required this.onTap, this.focusNode});

  final Widget child;
  final VoidCallback? onTap;
  final FocusNode? focusNode;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _ring = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final on = widget.onTap != null;
    return FocusableActionDetector(
      enabled: on,
      focusNode: widget.focusNode,
      onShowFocusHighlight: (v) => setState(() => _ring = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onTap?.call();
          return null;
        }),
      },
      child: PressFeel(
        enabled: on,
        onPress: (v) {
          if (mounted && _down != v) setState(() => _down = v);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down && !reduce ? PlixC.navCapsulePressScale : 1,
            duration: PlixDurations.fast,
            curve: PlixEasing.standard,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(PlixRadius.chip),
                border: _ring ? Border.all(color: PlixTheme.of(context).ink, width: PlixC.tagChipFocusedRingWidth) : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The row and, while a filter is open, its panel, laid over each other. The height runs from the row's to the panel's
/// as [t] goes 0 → 1 and the panel is clipped to it, so the results below follow the panel's edge. Nothing inside is
/// squeezed: both are laid out whole.
class _Reveal extends MultiChildRenderObjectWidget {
  const _Reveal({required this.t, required super.children});

  final double t;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderReveal(t);

  @override
  void updateRenderObject(BuildContext context, _RenderReveal renderObject) => renderObject.t = t;
}

class _RevealData extends ContainerBoxParentData<RenderBox> {}

class _RenderReveal extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _RevealData>, RenderBoxContainerDefaultsMixin<RenderBox, _RevealData> {
  _RenderReveal(this._t);

  double _t;
  set t(double v) {
    if (v == _t) return;
    _t = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RevealData) child.parentData = _RevealData();
  }

  @override
  void performLayout() {
    final c = BoxConstraints.tightFor(width: constraints.maxWidth);
    final row = firstChild!;
    row.layout(c, parentUsesSize: true);
    final panel = childAfter(row);
    var h = row.size.height;
    if (panel != null) {
      panel.layout(c, parentUsesSize: true);
      h = h + (panel.size.height - h) * _t;
    }
    size = constraints.constrain(Size(constraints.maxWidth, h < 0 ? 0 : h));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final row = firstChild!;
    final panel = childAfter(row);
    if (panel == null) {
      context.paintChild(row, offset);
      return;
    }
    // The row fades under the panel; both are cut at the moving edge so neither paints over the results.
    _clip.layer = context.pushClipRect(needsCompositing, offset, Offset.zero & size, (context, offset) {
      context.paintChild(row, offset);
      context.paintChild(panel, offset);
    }, oldLayer: _clip.layer);
  }

  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);
}
