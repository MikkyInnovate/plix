import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/session.dart';
import '../../../router/routes.dart';
import '../../../ui/plix_sheet_frame.dart';
import '../../../ui/plix_state.dart';
import 'publish_moment_kit.dart';

/// Look A · One sheet. No banner and no second sheet: S40 itself becomes the success state. The form clears, its cover
/// flies up into the hero slot, the Publish button shrinks into the Live chip, and the Tag sticks onto the cover (the
/// tier 2 beat: `sticker-settle`, one `light` haptic). Then Share / Send to a handle / Done.
///
/// [behind] is the S40 form, faded out under the moment; [PublishLanding.thumbFrom] and [PublishLanding.buttonFrom] are
/// where its cover and button were. A replay has neither and starts from where S40 draws them.
class PublishMomentSheet extends StatefulWidget {
  const PublishMomentSheet({super.key, required this.session, required this.landing, required this.router, this.behind});

  final AppSession session;
  final PublishLanding landing;
  final GoRouter router;
  final Widget? behind;

  @override
  State<PublishMomentSheet> createState() => _PublishMomentSheetState();
}

class _PublishMomentSheetState extends State<PublishMomentSheet> with SingleTickerProviderStateMixin {
  // One timeline (1.5 s): form out 0–225 ms, cover 0–500, button → chip 120–630, Tag 540–1140, words 450–980.
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  final GlobalKey _root = GlobalKey(), _coverSlot = GlobalKey(), _chipSlot = GlobalKey();
  Rect? _coverTo, _chipTo;
  bool _hapticDone = false, _started = false;

  /// First publish: the Peek moment plays first and the sheet waits below (one moment at a time).
  late bool _hold = widget.landing.first;

  static const double _coverW = PlixSpace.s14 + PlixSpace.s9; // 112
  static const double _beat = 0.5; // the Tag touches the cover

  bool get _live => widget.landing.live;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_hapticDone && _c.value >= _beat && _c.isAnimating) {
        _hapticDone = true;
        if (_live) plixHaptic(PlixHaptics.published);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  void _begin() {
    if (!mounted) return;
    _measure();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.landing.first) {
      // Peek takes the celebration; the sheet rises after it, already settled, with no second haptic.
      _c.value = 1;
      showPeekMoment(Overlay.of(context, rootOverlay: true), widget.session, onLeaving: () {
        if (!mounted) return;
        setState(() => _hold = false);
        announcePublished(context, live: _live);
      });
      return;
    }
    announcePublished(context, live: _live);
    if (reduce) {
      // Remove animations: the final frame, cross-faded in 150 ms (the haptic still follows the system setting).
      _c.value = 1;
      if (_live) plixHaptic(PlixHaptics.published);
      return;
    }
    _c.forward();
  }

  void _measure() {
    final root = _root.currentContext?.findRenderObject() as RenderBox?;
    Rect? rect(GlobalKey k) {
      final box = k.currentContext?.findRenderObject() as RenderBox?;
      if (root == null || box == null || !box.hasSize) return null;
      return box.localToGlobal(Offset.zero, ancestor: root) & box.size;
    }

    setState(() {
      _coverTo = rect(_coverSlot);
      _chipTo = rect(_chipSlot);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  void _send() {
    _close();
    sendPublished(widget.router, widget.landing.docId);
  }

  void _cycle() => replayPublishMoment(context, session: widget.session, landing: widget.landing, close: _close);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight.isFinite ? box.maxHeight : MediaQuery.sizeOf(context).height);
      final bottomInset = MediaQuery.paddingOf(context).bottom;
      // Where S40 draws its cover and its Publish button, for a replay that has no S40 under it.
      final thumbFrom = widget.landing.thumbFrom ??
          Rect.fromLTWH(PlixSpace.insetSheet, PlixSpace.s5 * 2 + PlixSpace.s2 + PlixSpace.s12 + PlixSpace.s4, PlixSpace.s12 + PlixSpace.s2,
              (PlixSpace.s12 + PlixSpace.s2) * PlixC.cardThumbnailRatio);
      final buttonFrom = widget.landing.buttonFrom ??
          Rect.fromLTWH(
              PlixSpace.insetSheet, size.height - bottomInset - PlixSpace.s5 - PlixC.buttonHeight, size.width - PlixSpace.insetSheet * 2, PlixC.buttonHeight);
      final sheet = SizedBox.fromSize(
        size: size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            return Stack(
              key: _root,
              clipBehavior: Clip.none,
              children: [
                // the sheet's own ground, so the form can fade off it
                Positioned.fill(
                  child: Material(
                    color: px.surfaceContainerLow,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
                  ),
                ),
                if (widget.behind != null && t < 0.15)
                  Positioned.fill(
                    key: const ValueKey('behind'),
                    child: IgnorePointer(child: Opacity(opacity: 1 - phase(t, 0, 0.15), child: ExcludeSemantics(child: widget.behind!))),
                  ),
                // the cover flies under the content, so the Tag sticks on top of it; the chip flies over everything
                ..._flights(context, t, thumbFrom, buttonFrom).take(1),
                Positioned.fill(key: const ValueKey('content'), child: _content(context, t)),
                ..._flights(context, t, thumbFrom, buttonFrom).skip(1),
              ],
            );
          },
        ),
      );
      final shown = reduce ? _FadeIn(child: sheet) : sheet;
      final motion = PlixMotion.of(PlixMotion.sheetEnter, reduce: reduce);
      return AnimatedSlide(
        offset: Offset(0, _hold ? 1 : 0),
        duration: motion.duration,
        curve: motion.curve,
        child: ExcludeSemantics(excluding: _hold, child: shown),
      );
    });
  }

  Widget _content(BuildContext context, double t) {
    final px = PlixTheme.of(context);
    final s = widget.session;
    final doc = publishedDoc(s, widget.landing.docId);
    final words = phase(t, 0.30, 0.65, PlixMotion.stateChange.curve);
    final foot = phase(t, 0.40, 0.75, PlixMotion.stateChange.curve);
    final tagT = phase(t, 0.36, 0.76);
    final coverH = _coverW * PlixC.cardThumbnailRatio;
    final chipLanded = t >= 0.42;
    final title = publishHeadline(s, widget.landing.docId, live: _live, first: widget.landing.first);

    final hero = SizedBox(
      width: _coverW + PlixSpace.s14,
      height: coverH + PlixSpace.s7,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: PlixSpace.s14 / 2,
            top: 0,
            child: SizedBox(key: _coverSlot, width: _coverW, height: coverH),
          ),
          if (s.tagHandle != null)
            Positioned(
              left: PlixSpace.s14 / 2 + _coverW * 0.42,
              top: coverH - PlixSpace.s7,
              child: _StickOn(
                  t: tagT,
                  live: _live,
                  child: PlixTagSticker(
                    emoji: s.tagEmoji ?? '',
                    handle: s.tagHandle!,
                    color: PlixTagColors.byId(s.tagColour ?? 'butter'),
                    scale: 1.5,
                  )),
            ),
        ],
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPress: _cycle,
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: PlixSpace.s9,
                height: PlixSpace.s2,
                margin: const EdgeInsets.symmetric(vertical: PlixSpace.s5),
                decoration: ShapeDecoration(color: px.lineStrong, shape: const StadiumBorder()),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetSheet),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Spacer(flex: 3),
                          Center(child: hero),
                          const SizedBox(height: PlixSpace.s8),
                          Opacity(
                            opacity: words,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(title, textAlign: TextAlign.center, style: PlixType.headlineSmall.copyWith(color: px.ink)),
                                ),
                                const SizedBox(height: PlixSpace.s3),
                                if (doc != null)
                                  Text(
                                    '${doc.title} · ${PlixFormat.countNoun(doc.pages, 'page', 'pages')}',
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: PlixSpace.s5),
                          Center(
                            child: Opacity(
                              opacity: chipLanded ? 1 : 0,
                              child: PlixStatus(key: _chipSlot, kind: _live ? PlixStatusKind.live : PlixStatusKind.review),
                            ),
                          ),
                          const Spacer(flex: 2),
                          Opacity(opacity: foot, child: _points(context)),
                          const SizedBox(height: PlixSpace.s6),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Opacity(
              opacity: foot,
              child: IgnorePointer(
                ignoring: t < 0.6,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, 0, PlixSpace.insetSheet, PlixSpace.s5),
                  child: _actions(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _points(BuildContext context) {
    final px = PlixTheme.of(context);
    if (!_live) {
      return Text(
        'Usually within 24 h. We’ll tell you when it’s live.',
        textAlign: TextAlign.center,
        style: PlixType.bodySmall.copyWith(color: px.inkMuted),
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: PlixSpace.s2,
      children: [
        Text('You earn a point when 5 people open it.', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
        TextButton(
          onPressed: () {
            _close();
            widget.router.go(R.s51);
          },
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s2),
            minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
            textStyle: PlixType.labelMedium,
          ),
          child: const Text('How points work'),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context) {
    if (!_live) return PlixSheetButton(label: 'Done', onTap: _close);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Builder(
          builder: (button) => PlixSheetButton(
            label: publishShareLabel,
            icon: PlixIcons.share,
            onTap: () => sharePublished(button, widget.session, widget.landing.docId, router: widget.router),
          ),
        ),
        const SizedBox(height: PlixSpace.s4),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: PlixQuietButton(label: 'Send to a handle', icon: PlixIcons.send, expand: true, color: PlixTheme.of(context).surfaceContainerHigh, onTap: _send),
            ),
            const SizedBox(width: PlixSpace.s4),
            Expanded(
              flex: 2,
              child: TextButton(
                onPressed: _close,
                style: TextButton.styleFrom(minimumSize: const Size.fromHeight(PlixC.buttonHeight)),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _flights(BuildContext context, double t, Rect thumbFrom, Rect buttonFrom) {
    final px = PlixTheme.of(context);
    final out = <Widget>[];
    final coverTo = _coverTo ?? thumbFrom;
    {
      final v = phase(t, 0, 0.33, PlixMotion.container.curve);
      final r = Rect.lerp(thumbFrom, coverTo, v)!;
      out.add(Positioned.fromRect(
        key: const ValueKey('cover-flight'),
        rect: r,
        child: IgnorePointer(
          child: Transform.rotate(
            // a little lift on the way, flat when it lands: the cover is paper, not a sticker
            angle: math.sin(v * math.pi) * 0.05,
            child: PublishCover(docId: widget.landing.docId, radius: lerpDouble(PlixRadius.thumbnail, PlixRadius.card * 0.75, v)!),
          ),
        ),
      ));
    }
    final chipTo = _chipTo ?? buttonFrom;
    if (t < 0.42) {
      final v = phase(t, 0.08, 0.42, PlixMotion.container.curve);
      final r = Rect.lerp(buttonFrom, chipTo, v)!;
      final live = _live;
      final bg = Color.lerp(px.brand, live ? px.successContainer : px.warningContainer, phase(v, 0.2, 0.8))!;
      final label = 1 - phase(v, 0, 0.3);
      final chip = phase(v, 0.6, 1);
      out.add(Positioned.fromRect(
        key: const ValueKey('chip-flight'),
        rect: r,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(lerpDouble(r.height / 2, PlixC.statusRadius, v)!),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (label > 0)
                  Opacity(
                    opacity: label,
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text('Publish', style: PlixType.labelLarge.copyWith(color: px.onBrand))),
                  ),
                if (chip > 0)
                  Opacity(
                    opacity: chip,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ExcludeSemantics(child: PlixStatus(kind: live ? PlixStatusKind.live : PlixStatusKind.review)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ));
    }
    return out;
  }
}

/// The Tag sticks on: in big and turned, settles with the sticker overshoot (only stickers overshoot). In review: it's
/// simply there, no beat.
class _StickOn extends StatelessWidget {
  const _StickOn({required this.t, required this.live, required this.child});

  final double t;
  final bool live;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!live) return Opacity(opacity: phase(t, 0, 0.3), child: child);
    final v = PlixMotion.stickerSettle.curve.transform(t);
    return Opacity(
      opacity: phase(t, 0, 0.12),
      child: Transform.rotate(
        angle: lerpDouble(-0.32, 0, v)!,
        alignment: Alignment.bottomLeft,
        child: Transform.scale(scale: lerpDouble(1.7, 1, v)!, alignment: Alignment.bottomLeft, child: child),
      ),
    );
  }
}

/// Remove animations: the settled sheet, cross-faded in over 150 ms.
class _FadeIn extends StatefulWidget {
  const _FadeIn({required this.child});

  final Widget child;

  @override
  State<_FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<_FadeIn> {
  bool _on = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _on = true);
    });
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedOpacity(opacity: _on ? 1 : 0, duration: PlixMotion.reduced.duration, curve: PlixMotion.reduced.curve, child: widget.child);
}
