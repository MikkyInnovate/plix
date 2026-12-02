import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../ui/plix_art.dart';
import '../widgets/semester_slider.dart' show ConfettiBurstPainter;
import 'tutorial_art.dart';
import 'tutorial_motion.dart';

/// The four scenes of the sign-up tutorial, version A · Animated story (09_Launch/picks/signup-tutorial.html `tutA`),
/// on the picks file's 310 x 330 stage. Each is a pure function of its clock [t] (ms since the scene started); the
/// timings, offsets and easings are the picks file's own.
class TutorialStage extends StatelessWidget {
  const TutorialStage({super.key, required this.beat, required this.t, this.still = false});

  static const Size size = Size(310, 330);

  /// How long each scene plays before the next one (the picks' DUR): ~27 s in all.
  static const List<int> durations = [6400, 6400, 6000, 8200];

  /// When the last scene's "0 points" rolls to "+1 point" (the light haptic lands here).
  static const double plusOneAt = 4300;

  final int beat;
  final double t;

  /// Remove animations: no confetti.
  final bool still;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final children = switch (beat) {
      0 => _find(px),
      1 => _bring(px),
      2 => _private(px),
      _ => _share(context, px),
    };
    return MediaQuery.withNoTextScaling(
      // art, not text to read: the captions under the stage carry the meaning
      child: ExcludeSemantics(
        child: SizedBox.fromSize(size: size, child: Stack(clipBehavior: Clip.none, children: children)),
      ),
    );
  }

  Widget _at(Track tr, {required double left, required double top, double? width, double? height, required Widget child}) =>
      Positioned(left: left, top: top, width: width, height: height, child: tr.apply(t, child));

  static Anim _in(List<Kf> kfs, {required double dur, double delay = 0, Curve curve = TutEase.spring}) =>
      Anim(kfs, dur: dur, delay: delay, curve: curve);

  // ---------------------------------------------------------------- 1 · notes fly into a phone
  List<Widget> _find(PlixTheme px) {
    final phone = Track([
      _in(const [Kf(0, o: 0, x: Pose(dy: 40, s: 0.8)), Kf(1, o: 1, x: Pose.none)], dur: 700),
      const Anim([Kf(0, x: Pose.none), Kf(0.5, x: Pose(s: 1.06, rot: -2)), Kf(1, x: Pose.none)], dur: 600, delay: 3500, curve: TutEase.spring, hold: false),
    ]);
    Track fly(double r, double dx, double dy, double d, int i) => Track([
          _in([Kf(0, o: 0, x: Pose(rot: r, s: 0)), Kf(1, o: 1, x: Pose(rot: r))], dur: 600, delay: d),
          Anim([
            Kf(0, x: Pose(rot: r)),
            Kf(0.45, x: Pose(dx: dx * 0.4, dy: dy * 0.4 - 40, rot: -r, s: 0.8)),
            Kf(1, o: 0, x: Pose(dx: dx, dy: dy, s: 0.15)),
          ], dur: 800, delay: 1900 + i * 260.0, curve: const Cubic(0.55, 0, 0.4, 1)),
        ]);
    final s3 = Track([
      _in(const [Kf(0, o: 0, x: Pose(rot: -8, s: 0)), Kf(1, o: 1, x: Pose(rot: -8))], dur: 600, delay: 700),
      _in(const [Kf(0, x: Pose(rot: -8)), Kf(1, x: Pose(dx: -6, dy: 30, rot: 14, s: 0.82))], dur: 700, delay: 2700),
    ]);
    Track row(int i) => Track([
          _in(const [Kf(0, o: 0, x: Pose(dy: 10, s: 0.9)), Kf(1, o: 1, x: Pose.none)], dur: 500, delay: 2600 + i * 260.0),
        ]);
    final typed = seg(t, 500, 700, const StepsCurve(7));
    Widget result(int i, String title, TutorialPage page) => row(i).apply(
          t,
          Container(
            margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              SizedBox(width: 22, height: 30, child: page),
              const SizedBox(width: 7),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.clip, style: _font(10.5, FontWeight.w700, px.ink, 1.2)),
                  Text('BCH 301', style: _font(9, FontWeight.w600, px.inkMuted, 1.2)),
                ]),
              ),
            ]),
          ),
        );
    return [
      _at(phone,
          left: 83,
          top: 58,
          width: 144,
          height: 222,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: px.background,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: PlixPalette.neutral900, width: 5),
              boxShadow: stickerCut(px, cut: 4),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                height: 26,
                margin: const EdgeInsets.fromLTRB(8, 17, 8, 8),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(9)),
                child: Row(children: [
                  Icon(PhosphorIconsRegular.magnifyingGlass, size: 12, color: px.ink),
                  const SizedBox(width: 5),
                  ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: typed,
                      child: Text('BCH 301', style: _font(11, FontWeight.w700, px.ink, 1.2)),
                    ),
                  ),
                ]),
              ),
              result(0, 'Lecture notes', const TutorialPage(seed: 1, inkWidth: 2, radius: 3)),
              result(1, 'Past questions', const TutorialPage(exam: true, seed: 2, radius: 3)),
              result(2, 'Lecture notes', const TutorialPage(seed: 3, black: true, inkWidth: 2, radius: 3)),
            ]),
          )),
      _at(fly(-10, 165 - 73, 175 - 55, 300, 0), left: 6, top: 14, width: 118, height: 118 * 132 / 128, child: const PlixArt('looking-for/lecture-notes')),
      _at(fly(10, 155 - 249, 175 - 210, 520, 1), left: 190, top: 150, width: 118, height: 118 * 162 / 148, child: const PlixArt('looking-for/past-questions')),
      _at(s3, left: 196, top: 16, width: 76, height: 76, child: const PlixArt('subjects/biochemistry')),
    ];
  }

  // ---------------------------------------------------------------- 2 · the camera flashes a page, PDF + Drive join
  List<Widget> _bring(PlixTheme px) {
    final vf = Track([
      _in(const [Kf(0, o: 0, x: Pose(s: 0.85, rot: 4)), Kf(1, o: 1, x: Pose.none)], dur: 650),
      const Anim([Kf(0, o: 1, x: Pose.none), Kf(1, o: 0, x: Pose(s: 0.9))], dur: 500, delay: 2300),
    ]);
    final seen = Track([
      const Anim([Kf(0, x: Pose(rot: -12, dx: -10, dy: 10)), Kf(1, x: Pose(rot: -4))], dur: 900, delay: 300),
      const Anim([Kf(0, o: 1), Kf(1, o: 0)], dur: 10, delay: 2000),
    ]);
    const off = [Offset(-14, -14), Offset(14, -14), Offset(-14, 14), Offset(14, 14)];
    Track corner(int i) => Track([
          _in([Kf(0, o: 0, x: Pose(dx: off[i].dx, dy: off[i].dy)), const Kf(1, o: 1, x: Pose.none)], dur: 500, delay: 1000),
          const Anim([Kf(0, o: 1), Kf(1, o: 0)], dur: 200, delay: 2000),
        ]);
    const shutter = Track([
      Anim([Kf(0, x: Pose.none), Kf(0.5, x: Pose(s: 0.82)), Kf(1, x: Pose.none)], dur: 260, delay: 1800, hold: false),
    ]);
    final flash = t < 1880 || t > 2400 ? 0.0 : (() {
      final p = (t - 1880) / 520;
      return p < 0.15 ? p / 0.15 * 0.95 : (1 - (p - 0.15) / 0.85) * 0.95;
    })();
    // The page as the picks file draws it: its first animation fills backwards, so it sits over the viewfinder from the
    // start, and lifts out on the flash.
    final lift = Track(const [
      Anim([
        Kf(0, o: 1, x: Pose(rot: -4)),
        Kf(0.5, o: 1, x: Pose(dy: -6, rot: 3, s: 1.08)),
        Kf(1, o: 1, x: Pose(dy: -2, rot: 5)),
      ], dur: 900, delay: 2000, curve: TutEase.spring),
    ], o: 0);
    final c1 = Track([
      _in(const [Kf(0, o: 0, x: Pose(dx: -60, rot: -8)), Kf(1, o: 1, x: Pose(rot: -3))], dur: 650, delay: 3000),
    ]);
    final c2 = Track([
      _in(const [Kf(0, o: 0, x: Pose(dx: 60, rot: 8)), Kf(1, o: 1, x: Pose(rot: 3))], dur: 650, delay: 3250),
    ]);
    const butter = Color(0xFFF7DD5E);
    Widget cn(int i) {
      const side = BorderSide(color: butter, width: 3.5);
      const r = Radius.circular(8);
      final left = i.isEven, top = i < 2;
      return Container(
        decoration: BoxDecoration(
          border: Border(
            left: left ? side : BorderSide.none,
            right: left ? BorderSide.none : side,
            top: top ? side : BorderSide.none,
            bottom: top ? BorderSide.none : side,
          ),
          borderRadius: BorderRadius.only(
            topLeft: left && top ? r : Radius.zero,
            topRight: !left && top ? r : Radius.zero,
            bottomLeft: left && !top ? r : Radius.zero,
            bottomRight: !left && !top ? r : Radius.zero,
          ),
        ),
      );
    }

    const cnAt = [Offset(30, 18), Offset(148, 18), Offset(30, 170), Offset(148, 170)];
    return [
      _at(vf,
          left: 55,
          top: 8,
          width: 200,
          height: 252,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: PlixPalette.neutral850, borderRadius: BorderRadius.circular(24), boxShadow: stickerCut(px, cut: 4)),
            child: Stack(children: [
              Positioned(left: 42, top: 30, width: 116, height: 158, child: seen.apply(t, const TutorialPage(seed: 4, black: true))),
              for (var i = 0; i < 4; i++)
                Positioned(left: cnAt[i].dx, top: cnAt[i].dy, width: 22, height: 22, child: corner(i).apply(t, cn(i))),
              Positioned(
                left: 78,
                bottom: 12,
                width: 44,
                height: 44,
                child: shutter.apply(
                  t,
                  Container(
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: PlixPalette.grey0, boxShadow: [
                      BoxShadow(color: PlixPalette.grey0, spreadRadius: 5.5),
                      BoxShadow(color: PlixPalette.neutral850, spreadRadius: 3),
                    ]),
                  ),
                ),
              ),
              if (flash > 0) Positioned.fill(child: ColoredBox(color: PlixPalette.grey0.withValues(alpha: flash))),
            ]),
          )),
      _at(lift, left: 97, top: 38, width: 116, height: 158, child: _sheet(px, const TutorialPage(seed: 4, black: true))),
      _at(c1, left: 22, top: 282, child: _chip(px, PhosphorIconsRegular.filePdf, 'Import a PDF')),
      _at(c2, left: 164, top: 282, child: _chip(px, PhosphorIconsRegular.googleDriveLogo, 'Drive link')),
    ];
  }

  // ---------------------------------------------------------------- 3 · the page drops into a folder that locks
  List<Widget> _private(PlixTheme px) {
    final page = Track([
      _in(const [Kf(0, o: 0, x: Pose(dy: -30, rot: 5)), Kf(1, o: 1, x: Pose(rot: 5))], dur: 500),
      const Anim([Kf(0, x: Pose(rot: 5)), Kf(0.3, x: Pose(dy: -26, rot: -2)), Kf(1, x: Pose(dy: 150, s: 0.9))],
          dur: 900, delay: 1300, curve: Cubic(0.5, 0, 0.7, 0.4)),
    ]);
    final folder = Track([
      _in(const [Kf(0, o: 0, x: Pose(dy: 30)), Kf(1, o: 1, x: Pose.none)], dur: 600, delay: 200),
      const Anim([Kf(0, x: Pose.none), Kf(0.35, x: Pose(sx: 1.05, sy: 0.9)), Kf(0.7, x: Pose(sx: 0.98, sy: 1.03)), Kf(1, x: Pose.none)],
          dur: 600, delay: 2150, curve: Curves.easeOut, hold: false),
    ]);
    final lock = Track([
      _in(const [Kf(0, x: Pose(s: 0, rot: -30)), Kf(1, x: Pose.none)], dur: 600, delay: 2650),
    ]);
    final chip = Track([
      _in(const [Kf(0, o: 0, x: Pose(dy: 12)), Kf(1, o: 1, x: Pose(rot: -2))], dur: 500, delay: 3100),
    ]);
    return [
      _at(page, left: 104, top: 20, width: 102, height: 138, child: _sheet(px, const TutorialPage(seed: 4, black: true))),
      _at(folder, left: 30, top: 116, width: 250, height: 250, child: const PlixArt('s05-reason-backup')),
      _at(lock,
          left: 127,
          top: 220,
          width: 56,
          height: 56,
          child: Container(
            decoration: BoxDecoration(
              color: PlixPalette.neutral900,
              shape: BoxShape.circle,
              boxShadow: stickerCut(px, cut: 4, offset: const Offset(4, 6)),
            ),
            child: const Icon(PhosphorIconsFill.lockSimple, size: 26, color: PlixPalette.grey0),
          )),
      _at(chip, left: 96, top: 290, child: _chip(px, PhosphorIconsRegular.eyeSlash, 'Only you')),
    ];
  }

  // ---------------------------------------------------------------- 4 · shared: copies fly to classmates, +1 point
  static const List<(PlixTagColor, String, String, Offset)> classmates = [
    (PlixTagColors.sky, '🌙', '@tolu.o', Offset(52, 42)),
    (PlixTagColors.coral, '⚡', '@ade', Offset(258, 32)),
    (PlixTagColors.aqua, '🍀', '@mei', Offset(44, 150)),
    (PlixTagColors.iris, '🪐', '@ifeoma', Offset(264, 144)),
    (PlixTagColors.butter, '🌻', '@zaynab', Offset(155, 218)),
  ];

  List<Widget> _share(BuildContext context, PlixTheme px) {
    final cs = Theme.of(context).colorScheme;
    final pub = Track([
      _in(const [Kf(0, o: 0, x: Pose(s: 0.6, rot: -8)), Kf(1, o: 1, x: Pose(rot: -3))], dur: 600),
      const Anim([Kf(0, x: Pose(rot: -3)), Kf(0.5, x: Pose(rot: -3, sx: 0.96, sy: 1.03)), Kf(1, x: Pose(rot: -3))], dur: 300, delay: 1180, hold: false),
    ]);
    final seal = Track([
      _in(const [Kf(0, o: 0, x: Pose(s: 1.8, rot: -14)), Kf(1, o: 1, x: Pose(rot: -6))], dur: 420, delay: 800, curve: const Cubic(0.5, 0, 0.5, 1.6)),
    ]);
    final pill = Track([
      _in(const [Kf(0, o: 0, x: Pose(dy: 20)), Kf(1, o: 1, x: Pose.none)], dur: 500, delay: 3300),
      const Anim([Kf(0, x: Pose.none), Kf(0.5, x: Pose(s: 1.14)), Kf(1, x: Pose.none)], dur: 500, delay: plusOneAt, curve: TutEase.spring, hold: false),
    ]);
    final roll = seg(t, plusOneAt, 500, TutEase.spring);
    final out = <Widget>[
      _at(pub, left: 110, top: 40, width: 90, height: 122, child: _sheet(px, const TutorialPage(seed: 4, black: true))),
      _at(seal,
          left: 56,
          top: 142,
          width: 200,
          child: Center(
            child: Container(
              padding: const EdgeInsets.fromLTRB(7, 5, 9, 5),
              decoration: ShapeDecoration(
                color: px.brand,
                shape: StadiumBorder(side: BorderSide(color: px.stickerCut, width: 3, strokeAlign: BorderSide.strokeAlignOutside)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(PhosphorIconsFill.sealCheck, size: 14, color: PlixPalette.grey0),
                const SizedBox(width: 4),
                Text('Shared on Plix', style: _font(11, FontWeight.w800, PlixPalette.grey0, 1.2)),
              ]),
            ),
          )),
    ];
    for (final (i, (color, emoji, handle, c)) in classmates.indexed) {
      final tag = Track([
        _in(const [Kf(0, o: 0, x: Pose(s: 0, rot: -10)), Kf(1, o: 1, x: Pose(rot: 0))], dur: 550, delay: 1500 + i * 110.0),
        Anim(const [Kf(0, x: Pose.none), Kf(0.5, x: Pose(s: 1.15)), Kf(1, x: Pose.none)],
            dur: 380, delay: 2700 + i * 260.0, curve: TutEase.spring, hold: false),
      ]);
      final tick = Track([
        _in(const [Kf(0, x: Pose(s: 0)), Kf(0.01, x: Pose(s: 0)), Kf(1, x: Pose.none)], dur: 400, delay: 2700 + i * 260.0),
      ]);
      out.add(_at(tag,
          left: c.dx - 45,
          top: c.dy - 28,
          width: 90,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                Transform.translate(
                  offset: const Offset(4, 5),
                  child: Transform.rotate(
                    angle: PlixTilt.tagRadians,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(color: px.stickerShadow, borderRadius: BorderRadius.circular(PlixRadius.tag(48) + 2)),
                    ),
                  ),
                ),
                PlixTagAvatar(emoji: emoji, color: color, handle: handle, size: 48),
                Positioned(
                  right: -2,
                  top: -2,
                  child: tick.apply(
                    t,
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: PlixPalette.grey0,
                        boxShadow: [BoxShadow(color: PlixPalette.neutral900.withValues(alpha: 0.18), blurRadius: 3, offset: const Offset(0, 1))],
                      ),
                      child: const Icon(PhosphorIconsBold.check, size: 12, color: PlixPalette.neutral900),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 4),
            Text(handle, maxLines: 1, style: _font(12, FontWeight.w800, px.ink, 1.2)),
          ])));
    }
    // the copies, from the page to each classmate
    for (final (i, (_, _, _, c)) in classmates.indexed) {
      final dx = c.dx - 155, dy = c.dy - 101.5;
      final mini = Track([
        Anim([
          const Kf(0, o: 0, x: Pose(s: 0.4)),
          const Kf(0.2, o: 1, x: Pose.none),
          Kf(0.6, x: Pose(dx: dx * 0.5, dy: dy * 0.5 - 30, rot: dx > 0 ? 12 : -12)),
          Kf(1, o: 0, x: Pose(dx: dx, dy: dy, s: 0.5)),
        ], dur: 650, delay: 2150 + i * 260.0, curve: const Cubic(0.4, 0, 0.6, 1)),
      ]);
      out.add(_at(mini,
          left: 143,
          top: 86,
          width: 24,
          height: 31,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              boxShadow: [
                BoxShadow(color: PlixPalette.neutral900.withValues(alpha: 0.18), blurRadius: 8, offset: const Offset(0, 3)),
                BoxShadow(color: px.stickerCut, spreadRadius: 2),
              ],
            ),
            child: const TutorialPage(seed: 4, black: true, inkWidth: 2.4, radius: 3),
          )));
    }
    const lh = 18.0;
    final label = _font(15, FontWeight.w800, cs.onInverseSurface, lh / 15);
    out.add(_at(pill,
        left: 20,
        top: 276,
        width: 270,
        height: 44,
        child: Center(
          child: Container(
            height: 44,
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
            decoration: ShapeDecoration(color: cs.inverseSurface, shape: const StadiumBorder()),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: PlixTagColors.butter.bg, shape: BoxShape.circle),
                child: Icon(PhosphorIconsFill.star, size: 16, color: PlixTagColors.butter.on),
              ),
              const SizedBox(width: 8),
              ClipRect(
                child: Stack(children: [
                  Opacity(opacity: 0, child: Text('0 points', style: label)),
                  Opacity(opacity: 0, child: Text('+1 point', style: label)),
                  Positioned(left: 0, top: -lh * roll, child: Text('0 points', style: label)),
                  Positioned(left: 0, top: lh - lh * roll, child: Text('+1 point', style: label)),
                ]),
              ),
            ]),
          ),
        )));
    if (!still && t > plusOneAt + 500 && t < plusOneAt + 1700) {
      out.add(Positioned(
        left: 5,
        top: 190,
        width: 300,
        height: 220,
        child: IgnorePointer(child: CustomPaint(painter: ConfettiBurstPainter(t: seg(t, plusOneAt + 500, 1100), seed: 41))),
      ));
    }
    return out;
  }

  // ---------------------------------------------------------------- props
  /// A page cut out like a sticker (`.pgs`).
  static Widget _sheet(PlixTheme px, Widget page) => Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(5), boxShadow: stickerCut(px)),
        child: page,
      );

  /// A small white chip with an icon (`.chip`).
  static Widget _chip(PlixTheme px, IconData icon, String label) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          height: 38,
          padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
          decoration: ShapeDecoration(
            color: px.background,
            shape: StadiumBorder(side: BorderSide(color: px.line, width: 0.5)),
            shadows: [BoxShadow(color: PlixPalette.orchid950.withValues(alpha: 0.25), offset: const Offset(0, 6), blurRadius: 14, spreadRadius: -6)],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: px.ink),
            const SizedBox(width: 6),
            Text(label, style: _font(13.5, FontWeight.w700, px.ink, 1.2)),
          ]),
        ),
      );

  static TextStyle _font(double size, FontWeight weight, Color color, double height) =>
      PlixType.labelMedium.copyWith(fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: 0);
}
