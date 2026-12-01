import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A tiny Web Animations timeline, so each scene reads like the picks file's `el.animate(keyframes, {delay, duration,
/// easing})` calls and is a pure function of the scene clock: pausing is stopping the clock, Remove animations is
/// drawing the last frame, and a test can pump to any moment.
///
/// Same rules as the browser: the effect's easing applies to the whole run and keyframes are linear between their
/// offsets (extrapolated when a spring overshoots); a property missing from an end keyframe starts from, or returns to,
/// what's underneath; the later animation on an element wins; an element's first animation fills backwards (it's in its
/// start pose during its delay), later ones only forwards, and `hold: false` ones (the pulses) only while running.

/// The easings in the picks file.
abstract final class TutEase {
  static const Curve spring = Cubic(0.3, 1.32, 0.5, 1); // --spring
  static const Curve soft = Cubic(0.32, 0.72, 0, 1); // --soft
  static const Curve linear = Curves.linear;
}

/// CSS `steps(n, end)`.
class StepsCurve extends Curve {
  const StepsCurve(this.n);
  final int n;
  @override
  double transformInternal(double t) => (t * n).floor() / n;
}

/// A 2D pose: translate, then rotate (degrees), then scale; about the element's centre (CSS transform-origin).
@immutable
class Pose {
  const Pose({this.dx = 0, this.dy = 0, this.rot = 0, this.s = 1, double? sx, double? sy})
      : sx = sx ?? s,
        sy = sy ?? s;

  final double dx, dy, rot, sx, sy;
  final double s;

  static const none = Pose();

  static Pose lerp(Pose a, Pose b, double t) => Pose(
        dx: a.dx + (b.dx - a.dx) * t,
        dy: a.dy + (b.dy - a.dy) * t,
        rot: a.rot + (b.rot - a.rot) * t,
        sx: a.sx + (b.sx - a.sx) * t,
        sy: a.sy + (b.sy - a.sy) * t,
      );

  Matrix4 get matrix => Matrix4.identity()
    ..translateByDouble(dx, dy, 0, 1)
    ..rotateZ(rot * math.pi / 180)
    ..scaleByDouble(sx, sy, 1, 1);
}

/// One keyframe: [at] is its offset (0–1); [o] opacity and [x] the transform, either may be left out.
@immutable
class Kf {
  const Kf(this.at, {this.o, this.x});
  final double at;
  final double? o;
  final Pose? x;
}

/// One `animate()` call.
@immutable
class Anim {
  const Anim(this.kfs, {required this.dur, this.delay = 0, this.curve = TutEase.soft, this.hold = true});

  final List<Kf> kfs;
  final double dur, delay;
  final Curve curve;

  /// fill forwards (and backwards when it's the element's first). False is `fill: 'none'`.
  final bool hold;
}

/// The animations on one element, in the order they were started.
@immutable
class Track {
  const Track(this.anims, {this.o = 1});

  final List<Anim> anims;

  /// The element's own opacity when nothing animates it (the picks' `style="opacity:0"`).
  final double o;

  double? _progress(int i, double t) {
    final a = anims[i];
    if (t < a.delay) return (i == 0 && a.hold) ? 0 : null;
    if (t >= a.delay + a.dur) return a.hold ? 1 : null;
    return (t - a.delay) / a.dur;
  }

  T _eval<T>(double t, T base, T? Function(Kf) get, T Function(T, T, double) lerp) {
    var v = base;
    for (var i = 0; i < anims.length; i++) {
      final p = _progress(i, t);
      if (p == null) continue;
      final a = anims[i];
      final ks = <(double, T)>[for (final k in a.kfs) if (get(k) != null) (k.at, get(k) as T)];
      if (ks.isEmpty) continue;
      if (ks.first.$1 > 0) ks.insert(0, (0, v));
      if (ks.last.$1 < 1) ks.add((1, v));
      final e = (p <= 0 || p >= 1) ? p : a.curve.transform(p);
      var j = 0;
      while (j < ks.length - 2 && e >= ks[j + 1].$1) {
        j++;
      }
      final (o0, v0) = ks[j];
      final (o1, v1) = ks[j + 1];
      v = lerp(v0, v1, o1 == o0 ? 1 : (e - o0) / (o1 - o0));
    }
    return v;
  }

  double opacity(double t) => _eval<double>(t, o, (k) => k.o, (a, b, f) => a + (b - a) * f).clamp(0.0, 1.0);
  Pose pose(double t) => _eval<Pose>(t, Pose.none, (k) => k.x, Pose.lerp);

  /// [child] posed at [t].
  Widget apply(double t, Widget child) {
    final o = opacity(t);
    final p = pose(t);
    Widget w = Transform(transform: p.matrix, alignment: Alignment.center, child: child);
    if (o < 1) w = Opacity(opacity: o, child: w);
    return w;
  }
}

/// 0–1 through `[start, start + length]` of the clock.
double seg(double t, double start, double length, [Curve c = Curves.linear]) => c.transform(((t - start) / length).clamp(0.0, 1.0));
