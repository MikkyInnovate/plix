import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/session.dart';
import '../../../router/routes.dart';
import '../../../ui/plix_sheet_frame.dart';
import 'publish_moment_kit.dart';

/// Look B · Shelf stamp. A full-screen moment: the document, as a big die-cut sticker, drops and stamps onto a shelf
/// (the plank dips, two ink ticks, one `light` haptic), the Tag peels on beside it, then the headline and one line of
/// points promise. "Share with my class" shares; "Done" folds everything down into the Library tab and goes there,
/// where the document now shows Live.
///
/// First publish: the Peek icon lands on the shelf too and gets one added line, instead of a second moment.
class PublishMomentShelf extends StatefulWidget {
  const PublishMomentShelf({super.key, required this.session, required this.landing, required this.router});

  final AppSession session;
  final PublishLanding landing;
  final GoRouter router;

  static Route<void> route({required AppSession session, required PublishLanding landing, required GoRouter router}) => PageRouteBuilder<void>(
        opaque: true,
        settings: const RouteSettings(name: 'S41-B'),
        transitionDuration: PlixMotion.tabSwitch.duration,
        reverseTransitionDuration: PlixMotion.sheetExit.duration,
        pageBuilder: (context, _, __) => PublishMomentShelf(session: session, landing: landing, router: router),
        transitionsBuilder: (context, a, _, child) => FadeTransition(opacity: a, child: child),
      );

  @override
  State<PublishMomentShelf> createState() => _PublishMomentShelfState();
}

class _PublishMomentShelfState extends State<PublishMomentShelf> with TickerProviderStateMixin {
  // 0–300 ms the room settles; 300–560 the drop; 560 impact; 760–1360 the Tag peels on; words 900–1260.
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final AnimationController _fold = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));
  bool _thunked = false, _started = false;

  static const double _impact = 0.31;

  bool get _live => widget.landing.live;
  bool get _first => widget.landing.first && _live;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_thunked && _c.value >= _impact) {
        _thunked = true;
        if (_live) plixHaptic(PlixHaptics.published);
        announcePublished(context, live: _live);
      }
    });
    if (_first) widget.session.setPeekMomentSeen(); // the icon is announced here, not in a second moment
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context) || !_live) {
      // In review is news, not a win: no stamp. Remove animations: the final frame.
      _c.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _thunked) return;
        _thunked = true;
        if (_live) plixHaptic(PlixHaptics.published);
        announcePublished(context, live: _live);
      });
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _fold.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    if (_fold.isAnimating) return;
    final nav = Navigator.of(context);
    if (!MediaQuery.disableAnimationsOf(context)) await _fold.forward();
    if (!mounted) return;
    nav.pop();
    widget.router.go(R.s10);
  }

  void _cycle() => replayPublishMoment(context, session: widget.session, landing: widget.landing, close: () => Navigator.of(context).pop());

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final s = widget.session;
    final title = publishHeadline(s, widget.landing.docId, live: _live, first: false);
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: px.background,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onLongPress: _cycle,
          child: SafeArea(
            child: AnimatedBuilder(
              animation: Listenable.merge([_c, _fold]),
              builder: (context, _) {
                final t = _c.value;
                final f = _fold.value;
                final words = phase(t, 0.5, 0.7, PlixMotion.stateChange.curve) * (1 - phase(f, 0, 0.35));
                final foot = phase(t, 0.58, 0.78, PlixMotion.stateChange.curve) * (1 - phase(f, 0, 0.35));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _Stage(t: t, fold: f, session: s, docId: widget.landing.docId, live: _live, peek: _first)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetSheet),
                      child: Opacity(
                        opacity: words,
                        child: Column(
                          children: [
                            Semantics(
                              header: true,
                              child: Text(title, textAlign: TextAlign.center, style: PlixType.headlineMedium.copyWith(color: px.ink)),
                            ),
                            const SizedBox(height: PlixSpace.s4),
                            Text(
                              _live ? 'When 5 people open it, you earn a point.' : 'Usually within 24 h. We’ll tell you when it’s live.',
                              textAlign: TextAlign.center,
                              style: PlixType.bodyLarge.copyWith(color: px.inkMuted),
                            ),
                            if (_first) ...[
                              const SizedBox(height: PlixSpace.s3),
                              Text(
                                'You earned the Peek icon. It’s in Settings › App icon.',
                                textAlign: TextAlign.center,
                                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: PlixSpace.s9),
                    Opacity(
                      opacity: foot,
                      child: IgnorePointer(
                        ignoring: t < 0.6 || f > 0,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, 0, PlixSpace.insetSheet, PlixSpace.s5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_live)
                                Builder(
                                  builder: (button) => PlixSheetButton(
                                    label: 'Share with my class',
                                    icon: PlixIcons.share,
                                    onTap: () => sharePublished(button, s, widget.landing.docId, router: widget.router),
                                  ),
                                )
                              else
                                PlixSheetButton(label: 'Done', onTap: _done),
                              if (_live) ...[
                                const SizedBox(height: PlixSpace.s3),
                                TextButton(
                                  onPressed: _done,
                                  style: TextButton.styleFrom(minimumSize: const Size.fromHeight(PlixSpace.touchTarget)),
                                  child: const Text('Done'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The shelf, the document sticker, the Tag and (first publish) the Peek icon.
class _Stage extends StatelessWidget {
  const _Stage({required this.t, required this.fold, required this.session, required this.docId, required this.live, required this.peek});

  final double t, fold;
  final AppSession session;
  final String docId;
  final bool live, peek;

  static const double _impact = _PublishMomentShelfState._impact;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return ExcludeSemantics(
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final docW = math.min(PlixSpace.s14 * 2, h * 0.42); // 160 on a 390 x 844 phone
        final docH = docW * PlixC.cardThumbnailRatio;
        final plankY = math.min(h - PlixSpace.s8, h * 0.5 + docH * 0.55);
        final docLeft = (w - docW) / 2 - PlixSpace.s9;

        // The drop: from above, a touch bigger, accelerating (the sticker is being pressed down).
        final drop = phase(t, 0.17, _impact, PlixMotion.sheetExit.curve);
        // After impact: a squash that rings out, and the plank answers.
        final u = phase(t, _impact, _impact + 0.22);
        final ring = t < _impact ? 0.0 : math.pow(1 - u, 2) * math.cos(u * math.pi * 2.5);
        final squash = 0.07 * ring;
        final dip = PlixSpace.s2 * ring;

        final docTop = plankY - docH - lerpDouble(h * 0.55, 0, drop)! + dip;
        final docScale = lerpDouble(1.22, 1, drop)!;

        // The fold: everything shrinks into the Library tab (bottom left) and goes.
        final fv = PlixMotion.sheetExit.curve.transform(fold);
        final target = Offset(w * 0.125, h + PlixSpace.s14) - Offset(w / 2, h / 2);

        final tagT = phase(t, 0.42, 0.75);
        final peekT = phase(t, 0.56, 0.86);
        final ticks = phase(t, _impact, _impact + 0.14);

        final stage = Stack(
          clipBehavior: Clip.none,
          children: [
            // The shelf: a plank with a darker lip, neutral, so Orchid stays for the button.
            Positioned(
              left: PlixSpace.s9,
              right: PlixSpace.s9,
              top: plankY + dip,
              child: Opacity(
                opacity: phase(t, 0, 0.12),
                child: Container(
                  height: PlixSpace.s4,
                  decoration: BoxDecoration(
                    color: px.lineStrong,
                    borderRadius: BorderRadius.circular(PlixRadius.small),
                  ),
                ),
              ),
            ),
            // The document sticker, anchored at its base so the squash sits on the shelf.
            Positioned(
              left: docLeft,
              top: docTop,
              width: docW,
              height: docH,
              child: Opacity(
                opacity: phase(t, 0.17, 0.2),
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(docScale * (1 + squash * 0.6), docScale * (1 - squash), 1),
                  child: PublishCover(docId: docId, radius: PlixRadius.card, sticker: 1),
                ),
              ),
            ),
            // First publish: the earned Peek icon, stuck over the document's bottom-left corner.
            if (peek)
              Positioned(
                left: docLeft - PlixSpace.s7,
                top: plankY - PlixSpace.s13 + dip,
                child: Opacity(
                  opacity: phase(peekT, 0, 0.15),
                  child: Transform.translate(
                    offset: Offset(0, lerpDouble(-PlixSpace.s9, 0, PlixMotion.stickerSettle.curve.transform(peekT))!),
                    child: SizedBox.square(dimension: PlixSpace.s13, child: SvgPicture.asset(peekIconAsset)),
                  ),
                ),
              ),
            // Two ink ticks each side of the base: the thunk, drawn.
            if (ticks > 0 && ticks < 1)
              Positioned(
                left: docLeft - PlixSpace.s7,
                top: plankY - PlixSpace.s7,
                width: docW + PlixSpace.s7 * 2,
                height: PlixSpace.s7,
                child: CustomPaint(painter: _Ticks(progress: ticks, color: px.inkMuted)),
              ),
            if (session.tagHandle != null)
              Positioned(
                left: docLeft + docW - PlixSpace.s9,
                bottom: h - plankY - dip + PlixSpace.s1,
                child: _PeelOn(
                  t: tagT,
                  live: live,
                  child: PlixTagSticker(
                    emoji: session.tagEmoji ?? '',
                    handle: session.tagHandle!,
                    color: PlixTagColors.byId(session.tagColour ?? 'butter'),
                    scale: 1.7,
                  ),
                ),
              ),
          ],
        );
        // Always the same wrappers, so the sticker's page image isn't reloaded when the fold starts.
        final k = lerpDouble(1, 0.12, fv)!;
        return Opacity(
          opacity: 1 - phase(fold, 0.6, 1),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translateByDouble(target.dx * fv, target.dy * fv, 0, 1)
              ..scaleByDouble(k, k, 1, 1),
            child: stage,
          ),
        );
      }),
    );
  }
}

/// The Tag comes off its liner and goes down beside the document: hinged at its bottom left, it swings in from a
/// lifted angle and settles with the sticker overshoot.
class _PeelOn extends StatelessWidget {
  const _PeelOn({required this.t, required this.live, required this.child});

  final double t;
  final bool live;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final v = PlixMotion.stickerSettle.curve.transform(t);
    return Opacity(
      opacity: phase(t, 0, 0.12),
      child: Transform(
        alignment: Alignment.bottomLeft,
        transform: Matrix4.identity()
          ..rotateZ(lerpDouble(-0.9, 0, v)!)
          ..scaleByDouble(lerpDouble(0.7, 1, v)!, lerpDouble(0.7, 1, v)!, 1, 1),
        child: child,
      ),
    );
  }
}

class _Ticks extends CustomPainter {
  const _Ticks({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: 1 - progress)
      ..strokeWidth = PlixSpace.s1
      ..strokeCap = StrokeCap.round;
    final out = PlixSpace.s2 + PlixSpace.s4 * progress;
    final len = PlixSpace.s4 * (1 - progress * 0.5);
    for (final side in [-1.0, 1.0]) {
      final base = Offset(side < 0 ? PlixSpace.s7 : size.width - PlixSpace.s7, size.height);
      for (final a in [0.35, 0.9]) {
        final dir = Offset(side * math.cos(a), -math.sin(a));
        canvas.drawLine(base + dir * out, base + dir * (out + len), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Ticks old) => old.progress != progress || old.color != color;
}
