import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// The Plix camera's chrome, laid out like the iOS document camera (VisionKit) students already know (Mikky,
/// 2026-12-01: "let's have what we have, just add the functionality there so they can zoom and all").
///
/// Black ground, white text and icons, no brand colour. Top: Cancel · flash · Manual/Auto. Middle: the live view,
/// full bleed. Bottom: pages taken · shutter · Save. Zoom is one small "1×" disc above the shutter.

/// Ink on the camera's black ground.
const Color kCamInk = PlixPalette.grey0;
const Color kCamInkMuted = PlixPalette.grey300;
const Color kCamGround = PlixPalette.grey1000;

/// The focus square's colour: the dark theme's warning amber (iOS Camera's yellow, in Plix's palette).
final Color kCamFocus = PlixTheme.dark.warning;

/// Formats a zoom: "0.5×", "1×", "1.4×".
String formatZoom(double z) {
  final rounded = (z * 10).round() / 10;
  final s = rounded == rounded.roundToDouble() ? rounded.toStringAsFixed(0) : rounded.toStringAsFixed(1);
  return '$s×';
}

/// The whole camera screen, minus the camera. [PlixCameraScreen] fills the slots; a render harness can too.
class CameraLayout extends StatelessWidget {
  const CameraLayout({
    super.key,
    required this.view,
    required this.onCancel,
    required this.flashIcon,
    required this.flashLabel,
    required this.onFlash,
    required this.auto,
    required this.onMode,
    required this.count,
    required this.lastPage,
    required this.onTray,
    required this.onShutter,
    required this.onSave,
    required this.zoom,
    required this.nextStop,
    required this.onZoomTap,
    required this.pinching,
    required this.dialMin,
    required this.dialMax,
    required this.dialStops,
    this.focusAt,
    this.focusKey = 0,
    this.blink = 0,
    this.onViewSize,
    this.onViewTap,
    this.onScaleStart,
    this.onScaleUpdate,
    this.onScaleEnd,
  });

  /// The live view (cover-filled by the caller) or a loading state.
  final Widget view;

  final VoidCallback onCancel;
  final IconData flashIcon;
  final String flashLabel;
  final VoidCallback? onFlash;

  /// True while the system scanner (Auto) is open.
  final bool auto;
  final VoidCallback? onMode;

  final int count;
  final ImageProvider? lastPage;
  final VoidCallback onTray;
  final VoidCallback? onShutter;
  final VoidCallback? onSave;

  /// What the zoom reads now, and where a tap on the zoom disc goes next (null: no other stop).
  final double zoom;
  final double? nextStop;
  final VoidCallback? onZoomTap;

  /// Shows the zoom dial in place of the disc.
  final bool pinching;
  final double dialMin;
  final double dialMax;
  final List<double> dialStops;

  final Offset? focusAt;
  final int focusKey;
  final int blink;

  /// The live view's size on screen; the still is cropped to this shape.
  final ValueChanged<Size>? onViewSize;
  final void Function(Offset local, Size size)? onViewTap;
  final GestureScaleStartCallback? onScaleStart;
  final GestureScaleUpdateCallback? onScaleUpdate;
  final GestureScaleEndCallback? onScaleEnd;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: kCamGround,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: SizedBox(
              height: PlixSpace.touchTarget,
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: CameraTextButton(label: 'Cancel', onPressed: onCancel),
                  ),
                  Align(
                    child: CameraIconButton(icon: flashIcon, label: flashLabel, onPressed: onFlash),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: CameraModeButton(auto: auto, onPressed: onMode),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final size = box.biggest;
                onViewSize?.call(size);
                return Semantics(
                  label: 'Camera view',
                  hint: 'Tap to focus. Pinch to zoom.',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: onViewTap == null ? null : (d) => onViewTap!(d.localPosition, size),
                    onScaleStart: onScaleStart,
                    onScaleUpdate: onScaleUpdate,
                    onScaleEnd: onScaleEnd,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRect(child: view),
                        // Shutter blink: the view dips, so it's clear the page was taken.
                        if (!reduce)
                          IgnorePointer(
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey(blink),
                              tween: Tween(begin: blink == 0 ? 0 : 0.6, end: 0),
                              duration: PlixDurations.short,
                              curve: PlixEasing.standard,
                              builder: (context, a, _) => ColoredBox(color: kCamGround.withValues(alpha: a)),
                            ),
                          ),
                        if (focusAt != null) CameraFocusSquare(key: ValueKey(focusKey), at: focusAt!),
                        if (onZoomTap != null || pinching)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: PlixSpace.s5,
                            height: PlixSpace.touchTarget,
                            child: _ZoomSlot(
                              pinching: pinching,
                              zoom: zoom,
                              nextStop: nextStop,
                              onTap: onZoomTap,
                              dialMin: dialMin,
                              dialMax: dialMax,
                              dialStops: dialStops,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.s6, PlixSpace.s6, PlixSpace.s6, PlixSpace.s6),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: CameraTrayButton(image: lastPage, count: count, onTap: onTray),
                    ),
                  ),
                  CameraShutter(pageNumber: count + 1, onPressed: onShutter),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: count == 0
                          ? const SizedBox.square(dimension: PlixSpace.touchTarget)
                          : Semantics(
                              button: true,
                              enabled: onSave != null,
                              label: 'Save, $count ${count == 1 ? 'page' : 'pages'}',
                              excludeSemantics: true,
                              child: CameraTextButton(label: 'Save ($count)', onPressed: onSave, strong: true),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The zoom disc, swapped for the dial while two fingers are down.
class _ZoomSlot extends StatelessWidget {
  const _ZoomSlot({
    required this.pinching,
    required this.zoom,
    required this.nextStop,
    required this.onTap,
    required this.dialMin,
    required this.dialMax,
    required this.dialStops,
  });

  final bool pinching;
  final double zoom;
  final double? nextStop;
  final VoidCallback? onTap;
  final double dialMin;
  final double dialMax;
  final List<double> dialStops;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final d = reduce ? Duration.zero : PlixDurations.short;
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedOpacity(
          opacity: pinching ? 0 : 1,
          duration: d,
          child: IgnorePointer(
            ignoring: pinching,
            child: CameraZoomButton(zoom: zoom, nextStop: nextStop, onTap: onTap),
          ),
        ),
        AnimatedOpacity(
          opacity: pinching ? 1 : 0,
          duration: d,
          child: IgnorePointer(
            child: CameraZoomDial(zoom: zoom, min: dialMin, max: dialMax, stops: dialStops),
          ),
        ),
      ],
    );
  }
}

/// Apple Camera's zoom disc: a small dark circle reading "1×". Each tap moves to the next lens stop.
class CameraZoomButton extends StatelessWidget {
  const CameraZoomButton({super.key, required this.zoom, required this.nextStop, required this.onTap});

  final double zoom;
  final double? nextStop;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final next = nextStop;
    return Semantics(
      button: true,
      label: 'Zoom ${formatZoom(zoom)}',
      hint: next == null ? 'Pinch to zoom' : 'Switches to ${formatZoom(next)}. Pinch for any zoom.',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: PlixSpace.touchTarget,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(minWidth: PlixSpace.s10 - PlixSpace.s2), // 36
              height: PlixSpace.s10 - PlixSpace.s2,
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s3),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: kCamGround.withValues(alpha: 0.56), shape: BoxShape.circle),
              child: Text(
                formatZoom(zoom),
                maxLines: 1,
                style: PlixType.labelMedium.copyWith(color: kCamInk, fontFeatures: PlixType.tabular),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dial shown while pinching: a thin tick scale (log spaced, lens stops longer), a white needle at the
/// current zoom and its value above it.
class CameraZoomDial extends StatelessWidget {
  const CameraZoomDial({super.key, required this.zoom, required this.min, required this.max, required this.stops});

  final double zoom;
  final double min;
  final double max;
  final List<double> stops;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Zoom ${formatZoom(zoom)}',
      excludeSemantics: true,
      child: SizedBox(
        width: 240,
        height: PlixSpace.touchTarget,
        child: CustomPaint(
          painter: _DialPainter(zoom: zoom, min: min, max: max, stops: stops, label: formatZoom(zoom)),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({required this.zoom, required this.min, required this.max, required this.stops, required this.label});

  final double zoom, min, max;
  final List<double> stops;
  final String label;

  double _x(double z, double w) {
    if (max <= min) return w / 2;
    final t = (math.log(z.clamp(min, max)) - math.log(min)) / (math.log(max) - math.log(min));
    return t * w;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final base = size.height - PlixSpace.s2;
    final minor = Paint()
      ..color = kCamInk.withValues(alpha: 0.4)
      ..strokeWidth = 1;
    final major = Paint()
      ..color = kCamInk.withValues(alpha: 0.85)
      ..strokeWidth = 1.5;
    // a dark band behind the ticks so they read over a white page
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(-PlixSpace.s4, base - PlixSpace.s6 - 2, w + PlixSpace.s4, base + 3),
        const Radius.circular(PlixRadius.full),
      ),
      Paint()..color = kCamGround.withValues(alpha: 0.4),
    );
    const n = 40;
    for (var i = 0; i <= n; i++) {
      final x = i / n * w;
      canvas.drawLine(Offset(x, base), Offset(x, base - PlixSpace.s3), minor);
    }
    for (final s in stops) {
      if (s < min || s > max) continue;
      final x = _x(s, w);
      canvas.drawLine(Offset(x, base), Offset(x, base - PlixSpace.s5), major);
    }
    final x = _x(zoom, w);
    final needle = Paint()
      ..color = kCamFocus
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, base + 1), Offset(x, base - PlixSpace.s6), needle);

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: PlixType.labelMedium.copyWith(color: kCamFocus, fontFeatures: PlixType.tabular),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final lx = (x - tp.width / 2).clamp(0.0, w - tp.width);
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(lx - PlixSpace.s3, 0, tp.width + PlixSpace.s3 * 2, tp.height + PlixSpace.s1 * 2),
      const Radius.circular(PlixRadius.full),
    );
    canvas.drawRRect(pill, Paint()..color = kCamGround.withValues(alpha: 0.56));
    tp.paint(canvas, Offset(lx, PlixSpace.s1));
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.zoom != zoom || old.min != min || old.max != max || old.label != label || old.stops != stops;
}

/// The 72 dp shutter: a white disc inside a white ring. It squeezes while held unless animations are off.
class CameraShutter extends StatefulWidget {
  const CameraShutter({super.key, required this.onPressed, required this.pageNumber});

  final VoidCallback? onPressed;
  final int pageNumber;

  @override
  State<CameraShutter> createState() => _CameraShutterState();
}

class _CameraShutterState extends State<CameraShutter> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final enabled = widget.onPressed != null;
    const outer = PlixSpace.s12 + PlixSpace.s6; // 72
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Shutter',
      hint: 'Takes page ${widget.pageNumber}',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: widget.onPressed,
        child: Opacity(
          opacity: enabled ? 1 : PlixOpacity.disabledContent,
          child: Container(
            width: outer,
            height: outer,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: kCamInk, width: PlixC.buttonOutlinedBorderWidth * 3),
            ),
            padding: const EdgeInsets.all(PlixSpace.s2),
            child: AnimatedScale(
              scale: _down && !reduce ? 0.9 : 1,
              duration: PlixDurations.instant,
              curve: PlixEasing.standard,
              child: const DecoratedBox(decoration: BoxDecoration(color: kCamInk, shape: BoxShape.circle)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pages taken: the last one on top of a little stack, with the count. Opens the tray. Empty: holds its space.
class CameraTrayButton extends StatelessWidget {
  const CameraTrayButton({super.key, required this.image, required this.count, required this.onTap});

  final ImageProvider? image;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final img = image;
    if (count == 0) return const SizedBox.square(dimension: PlixSpace.touchTarget);
    const w = PlixSpace.s10 + PlixSpace.s2; // 44
    const h = PlixSpace.s12 + PlixSpace.s2; // 60
    const lift = PlixSpace.s1 + 1; // the sheet under it peeks out by 3
    return Semantics(
      button: true,
      label: count == 1 ? '1 page taken' : '$count pages taken',
      hint: 'Shows the pages',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: w + PlixSpace.s5,
          height: h + PlixSpace.s4,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (count > 1)
                Positioned(
                  left: lift,
                  bottom: lift,
                  width: w,
                  height: h,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: PlixPalette.grey300,
                      borderRadius: BorderRadius.circular(PlixRadius.small - 2),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                bottom: 0,
                width: w,
                height: h,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(PlixRadius.small - 2),
                    border: Border.all(color: kCamGround, width: 1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(PlixRadius.small - 2),
                    child: ColoredBox(
                      color: PlixPalette.grey800,
                      child: img == null ? null : Image(image: img, fit: BoxFit.cover, gaplessPlayback: true),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  constraints: const BoxConstraints(minWidth: PlixSpace.s7),
                  height: PlixSpace.s7,
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: kCamInk,
                    borderRadius: BorderRadius.circular(PlixRadius.full),
                    border: Border.all(color: kCamGround, width: PlixC.buttonOutlinedBorderWidth),
                  ),
                  child: Text(
                    '$count',
                    style: PlixType.labelSmall.copyWith(
                      color: kCamGround,
                      fontWeight: FontWeight.w600,
                      fontFeatures: PlixType.tabular,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Plain white text on the black ground ("Cancel", "Save (2)"), like the system's bar buttons.
class CameraTextButton extends StatelessWidget {
  const CameraTextButton({super.key, required this.label, required this.onPressed, this.strong = false});

  final String label;
  final VoidCallback? onPressed;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: kCamInk,
        disabledForegroundColor: PlixPalette.grey600,
        overlayColor: kCamInk,
        minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s6),
        textStyle: strong ? PlixType.titleMedium : PlixType.bodyLarge,
      ),
      child: Text(label),
    );
  }
}

/// A 48 dp icon button on the camera's black ground.
class CameraIconButton extends StatelessWidget {
  const CameraIconButton({super.key, required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      icon: Icon(icon, color: onPressed == null ? PlixPalette.grey600 : kCamInk, size: PlixIcon.lg),
      constraints: const BoxConstraints.tightFor(width: PlixSpace.touchTarget, height: PlixSpace.touchTarget),
    );
  }
}

/// VisionKit's capture-mode switch, as text. "Manual" is this camera (you press the shutter); "Auto" hands over to
/// the system scanner, which finds the page's edges and squares it up itself.
class CameraModeButton extends StatelessWidget {
  const CameraModeButton({super.key, required this.auto, required this.onPressed});

  final bool auto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: auto,
      label: auto ? 'Capture mode: Auto' : 'Capture mode: Manual',
      hint: auto ? null : 'Switches to Auto, which finds the page edges for you',
      excludeSemantics: true,
      child: CameraTextButton(label: auto ? 'Auto' : 'Manual', onPressed: onPressed),
    );
  }
}

/// Where a tap set focus and exposure: an amber square that lands, holds and fades, like iOS Camera.
class CameraFocusSquare extends StatefulWidget {
  const CameraFocusSquare({super.key, required this.at});

  final Offset at;

  @override
  State<CameraFocusSquare> createState() => _CameraFocusSquareState();
}

class _CameraFocusSquareState extends State<CameraFocusSquare> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    const side = PlixSpace.s14; // 80
    return Positioned(
      left: widget.at.dx - side / 2,
      top: widget.at.dy - side / 2,
      width: side,
      height: side,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final t = _c.value;
            // land in the first 200 ms (scale 1.25 → 1), hold, fade over the last 300 ms
            final land = reduce ? 1.0 : PlixEasing.standard.transform((t / 0.14).clamp(0.0, 1.0));
            final fade = 1 - ((t - 0.78) / 0.22).clamp(0.0, 1.0);
            return Opacity(
              opacity: fade,
              child: Transform.scale(scale: 1.25 - 0.25 * land, child: child),
            );
          },
          child: DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: kCamFocus, width: 1)),
          ),
        ),
      ),
    );
  }
}
