import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Size;

import 'package:image/image.dart' as img;

/// The four corners of the part of a page the student keeps, as fractions (0–1) of the picture as it was captured
/// (EXIF orientation already applied). Corners are named as the student sees them: after a quarter turn the corner
/// shown top-left is a different corner of the photo, so [rotatedCw] relabels them. The warp maps [tl] to the output's
/// top-left, so a rotated quad comes out the right way up with no separate rotate step.
class PageQuad {
  const PageQuad(this.tl, this.tr, this.br, this.bl);

  final Offset tl;
  final Offset tr;
  final Offset br;
  final Offset bl;

  /// The whole picture, the right way up (what the scanner hands over: it has already cropped).
  static const full = PageQuad(Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1));

  /// The whole picture turned [turns] quarter turns clockwise (Reset keeps the turn).
  static PageQuad fullTurned(int turns) {
    var q = full;
    for (var i = 0; i < turns % 4; i++) {
      q = q.rotatedCw();
    }
    return q;
  }

  /// Clockwise from top-left: tl, tr, br, bl.
  List<Offset> get points => [tl, tr, br, bl];

  static PageQuad fromPoints(List<Offset> p) => PageQuad(p[0], p[1], p[2], p[3]);

  PageQuad withPoint(int i, Offset p) {
    final ps = points;
    ps[i] = p;
    return fromPoints(ps);
  }

  /// A quarter turn clockwise: the corner that was bottom-left is now shown top-left.
  PageQuad rotatedCw() => PageQuad(bl, tl, tr, br);

  /// How many quarter turns this quad's labelling is from upright (where the photo's own top-left corner ended up).
  int get turns {
    // The corner nearest the photo's top-left is the photo's top-left; where it sits in tl,tr,br,bl is the turn.
    final ps = points;
    var best = 0;
    for (var i = 1; i < 4; i++) {
      if (ps[i].distanceSquared < ps[best].distanceSquared) best = i;
    }
    return best; // a quarter turn clockwise carries the photo's top-left to the top-right (index 1), and so on
  }

  bool get isFullPage => _near(this, fullTurned(turns));

  /// No crop and no turn: the picture as it came.
  bool get isIdentity => _near(this, full);

  static bool _near(PageQuad a, PageQuad b) {
    for (var i = 0; i < 4; i++) {
      if ((a.points[i] - b.points[i]).distance > 1e-4) return false;
    }
    return true;
  }

  /// Corners in pixels of an image [w] × [h].
  List<Offset> inPixels(double w, double h) => [for (final p in points) Offset(p.dx * w, p.dy * h)];

  /// True when the corners make a convex shape going round one way (no bow-tie, no dent).
  static bool isConvex(List<Offset> p) {
    double? sign;
    for (var i = 0; i < 4; i++) {
      final a = p[i], b = p[(i + 1) % 4], c = p[(i + 2) % 4];
      final cross = (b.dx - a.dx) * (c.dy - b.dy) - (b.dy - a.dy) * (c.dx - b.dx);
      if (cross.abs() < 1e-9) return false;
      final s = cross.sign;
      if (sign == null) {
        sign = s;
      } else if (s != sign) {
        return false;
      }
    }
    return true;
  }

  @override
  bool operator ==(Object other) => other is PageQuad && other.tl == tl && other.tr == tr && other.br == br && other.bl == bl;

  @override
  int get hashCode => Object.hash(tl, tr, br, bl);

  @override
  String toString() => 'PageQuad($tl, $tr, $br, $bl)';
}

/// The look applied after the crop. VisionKit may already have taken the colour out before Plix sees the page;
/// [original] is the page as it was captured, it can't bring removed colour back.
enum PageFilter {
  original('Original'),
  greyscale('Greyscale'),
  text('Text'),
  bright('Bright');

  const PageFilter(this.label);
  final String label;
}

/// The Adjust sliders, each from −1 to 1 with 0 = untouched.
enum PageAdjustment {
  brightness('Brightness'),
  contrast('Contrast'),
  sharpness('Sharpness'),
  shadows('Shadows'),
  warmth('Warmth');

  const PageAdjustment(this.label);
  final String label;
}

/// One value per [PageAdjustment], in that order.
class PageAdjust {
  const PageAdjust([this.values = const [0, 0, 0, 0, 0]]);

  final List<double> values;

  static const neutral = PageAdjust();

  double operator [](PageAdjustment a) => values[a.index];

  PageAdjust withValue(PageAdjustment a, double v) => PageAdjust([for (final k in PageAdjustment.values) k == a ? v.clamp(-1.0, 1.0) : this[k]]);

  bool get isNeutral => values.every((v) => v == 0);

  /// Brightness, contrast, shadows and warmth are per-channel curves: three 256-entry tables (r, g, b).
  bool get hasCurves => this[PageAdjustment.brightness] != 0 || this[PageAdjustment.contrast] != 0 || this[PageAdjustment.shadows] != 0 || this[PageAdjustment.warmth] != 0;

  @override
  bool operator ==(Object other) => other is PageAdjust && _listEq(other.values, values);

  @override
  int get hashCode => Object.hashAll(values);

  static bool _listEq(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Everything the editor decided for one page. [levels] are Bright's per-channel black and white points
/// (rLow, gLow, bLow, rHigh, gHigh, bHigh, 0–255), worked out from the picture once so the preview and the saved page
/// agree. Null for the other filters.
class PageEdit {
  const PageEdit({this.quad = PageQuad.full, this.filter = PageFilter.original, this.levels, this.adjust = PageAdjust.neutral});

  final PageQuad quad;
  final PageFilter filter;
  final List<double>? levels;
  final PageAdjust adjust;

  static const none = PageEdit();

  bool get isNone => quad.isIdentity && filter == PageFilter.original && adjust.isNeutral;
}

/// Crop → turn → filter → adjustments for one page, in one pass, off the UI isolate.
abstract final class PageEditor {
  /// Long side of an edited page. Scans are compressed to 1600 on save (FR-DOC-05); this keeps room for that.
  static const maxLongSide = 3000;

  /// Text mode's contrast in ImageCompressor (kept the same so "Text" looks like Text mode).
  static const textContrast = 1.25;

  /// ITU-R 601 luma, as package:image's grayscale (and so Text mode) uses.
  static const lumaR = 0.299, lumaG = 0.587, lumaB = 0.114;

  /// The size the kept part comes out at: the longer of each pair of opposite sides, in source pixels, capped so the
  /// long side is at most [maxLong]. Never under 1 × 1.
  static (int, int) outputSize(PageQuad quad, Size source, {int maxLong = maxLongSide}) {
    final p = quad.inPixels(source.width, source.height);
    final top = (p[1] - p[0]).distance, bottom = (p[2] - p[3]).distance;
    final left = (p[3] - p[0]).distance, right = (p[2] - p[1]).distance;
    var w = math.max(top, bottom), h = math.max(left, right);
    final long = math.max(w, h);
    if (long > maxLong) {
      final k = maxLong / long;
      w *= k;
      h *= k;
    }
    return (math.max(1, w.round()), math.max(1, h.round()));
  }

  /// The 3 × 3 projective transform (row-major, h33 = 1) taking each of [from] to the matching [to]. Four points each.
  static List<double> homography(List<Offset> from, List<Offset> to) {
    // Eight equations in h11..h32: u = (h11 x + h12 y + h13) / (h31 x + h32 y + 1), v likewise.
    final a = List.generate(8, (_) => List<double>.filled(9, 0));
    for (var i = 0; i < 4; i++) {
      final x = from[i].dx, y = from[i].dy, u = to[i].dx, v = to[i].dy;
      a[2 * i]
        ..[0] = x
        ..[1] = y
        ..[2] = 1
        ..[6] = -u * x
        ..[7] = -u * y
        ..[8] = u;
      a[2 * i + 1]
        ..[3] = x
        ..[4] = y
        ..[5] = 1
        ..[6] = -v * x
        ..[7] = -v * y
        ..[8] = v;
    }
    // Gaussian elimination with partial pivoting.
    for (var c = 0; c < 8; c++) {
      var piv = c;
      for (var r = c + 1; r < 8; r++) {
        if (a[r][c].abs() > a[piv][c].abs()) piv = r;
      }
      if (a[piv][c].abs() < 1e-12) throw ArgumentError('degenerate quad');
      final t = a[c];
      a[c] = a[piv];
      a[piv] = t;
      for (var r = 0; r < 8; r++) {
        if (r == c) continue;
        final f = a[r][c] / a[c][c];
        if (f == 0) continue;
        for (var k = c; k < 9; k++) {
          a[r][k] -= f * a[c][k];
        }
      }
    }
    return [for (var r = 0; r < 8; r++) a[r][8] / a[r][r], 1];
  }

  static Offset project(List<double> m, Offset p) {
    final w = m[6] * p.dx + m[7] * p.dy + m[8];
    return Offset((m[0] * p.dx + m[1] * p.dy + m[2]) / w, (m[3] * p.dx + m[4] * p.dy + m[5]) / w);
  }

  /// Perspective-correct warp of packed RGB [src] ([sw] × [sh]) into an [ow] × [oh] RGB image, bilinear.
  static Uint8List warpRgb(Uint8List src, int sw, int sh, PageQuad quad, int ow, int oh) {
    final corners = quad.inPixels((sw - 1).toDouble(), (sh - 1).toDouble());
    final rect = [Offset.zero, Offset(ow - 1.0, 0), Offset(ow - 1.0, oh - 1.0), Offset(0, oh - 1.0)];
    final m = homography(rect, corners);
    final out = Uint8List(ow * oh * 3);
    final maxX = sw - 1, maxY = sh - 1;
    var o = 0;
    for (var y = 0; y < oh; y++) {
      // Walk the row incrementally: numerator and denominator are linear in x.
      var nx = m[1] * y + m[2], ny = m[4] * y + m[5], d = m[7] * y + m[8];
      for (var x = 0; x < ow; x++) {
        var sx = nx / d, sy = ny / d;
        nx += m[0];
        ny += m[3];
        d += m[6];
        if (sx < 0) sx = 0;
        if (sy < 0) sy = 0;
        if (sx > maxX) sx = maxX.toDouble();
        if (sy > maxY) sy = maxY.toDouble();
        final x0 = sx.floor(), y0 = sy.floor();
        final x1 = x0 < maxX ? x0 + 1 : x0, y1 = y0 < maxY ? y0 + 1 : y0;
        final fx = sx - x0, fy = sy - y0;
        final i00 = (y0 * sw + x0) * 3, i10 = (y0 * sw + x1) * 3, i01 = (y1 * sw + x0) * 3, i11 = (y1 * sw + x1) * 3;
        for (var c = 0; c < 3; c++) {
          final top = src[i00 + c] + (src[i10 + c] - src[i00 + c]) * fx;
          final bot = src[i01 + c] + (src[i11 + c] - src[i01 + c]) * fx;
          out[o++] = (top + (bot - top) * fy).round();
        }
      }
    }
    return out;
  }

  /// Bright: per-channel black and white points at the 1st and 99th percentile, so yellowed or dim paper goes white
  /// and ink goes dark. Works on packed RGB or RGBA ([channels]); samples at most ~64k pixels.
  ///
  /// With [width] and [within], only pixels inside that quad count (the part being kept, not the desk around it).
  static List<double> brightLevels(Uint8List px, int channels, {int? width, PageQuad? within}) {
    final n = px.length ~/ channels;
    final step = math.max(1, n ~/ 65536);
    final hist = List.generate(3, (_) => List<int>.filled(256, 0));
    var count = 0;
    final h = width == null ? 0 : n ~/ width;
    final poly = within == null || width == null ? null : within.inPixels(width.toDouble(), h.toDouble());
    for (var i = 0; i < n; i += step) {
      if (poly != null && !_inside(poly, Offset(i % width! + 0.5, i ~/ width + 0.5))) continue;
      final o = i * channels;
      hist[0][px[o]]++;
      hist[1][px[o + 1]]++;
      hist[2][px[o + 2]]++;
      count++;
    }
    if (count == 0 && poly != null) return brightLevels(px, channels);
    double at(List<int> h, double q) {
      final target = q * count;
      var acc = 0;
      for (var v = 0; v < 256; v++) {
        acc += h[v];
        if (acc >= target) return v.toDouble();
      }
      return 255;
    }

    final lows = [for (final h in hist) at(h, 0.01)];
    final highs = [for (final h in hist) at(h, 0.99)];
    for (var c = 0; c < 3; c++) {
      // Never stretch a flat channel into noise: keep at least 64 levels between the points.
      if (highs[c] - lows[c] < 64) {
        final mid = (highs[c] + lows[c]) / 2;
        lows[c] = math.max(0, mid - 32);
        highs[c] = math.min(255, mid + 32);
      }
    }
    return [...lows, ...highs];
  }

  /// Inside a convex polygon going either way round.
  static bool _inside(List<Offset> p, Offset q) {
    double? sign;
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length];
      final c = (b.dx - a.dx) * (q.dy - a.dy) - (b.dy - a.dy) * (q.dx - a.dx);
      if (c == 0) continue;
      if (sign == null) {
        sign = c.sign;
      } else if (c.sign != sign) {
        return false;
      }
    }
    return true;
  }

  /// The filter as a 4 × 5 colour matrix (Flutter's ColorFilter.matrix layout, offsets in 0–255), so the preview
  /// and [applyFilter] are the same arithmetic.
  static List<double> matrix(PageFilter f, {List<double>? levels}) {
    switch (f) {
      case PageFilter.original:
        return const [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];
      case PageFilter.greyscale:
        return const [lumaR, lumaG, lumaB, 0, 0, lumaR, lumaG, lumaB, 0, 0, lumaR, lumaG, lumaB, 0, 0, 0, 0, 0, 1, 0];
      case PageFilter.text:
        // ImageCompressor's Text mode: grayscale, then contrast 1.25 about the middle grey.
        const k = textContrast, off = 127.5 * (1 - textContrast);
        return const [
          lumaR * k, lumaG * k, lumaB * k, 0, off, //
          lumaR * k, lumaG * k, lumaB * k, 0, off,
          lumaR * k, lumaG * k, lumaB * k, 0, off,
          0, 0, 0, 1, 0,
        ];
      case PageFilter.bright:
        final l = levels ?? const [0.0, 0.0, 0.0, 255.0, 255.0, 255.0];
        double s(int c) => 255 / math.max(1, l[3 + c] - l[c]);
        return [s(0), 0, 0, 0, -l[0] * s(0), 0, s(1), 0, 0, -l[1] * s(1), 0, 0, s(2), 0, -l[2] * s(2), 0, 0, 0, 1, 0];
    }
  }

  /// Applies [matrix] to packed RGB (or RGBA, [channels] 4) in place.
  static void applyFilter(Uint8List rgb, List<double> m, {int channels = 3}) {
    for (var i = 0; i + 2 < rgb.length; i += channels) {
      final r = rgb[i], g = rgb[i + 1], b = rgb[i + 2];
      rgb[i] = (m[0] * r + m[1] * g + m[2] * b + m[4]).round().clamp(0, 255);
      rgb[i + 1] = (m[5] * r + m[6] * g + m[7] * b + m[9]).round().clamp(0, 255);
      rgb[i + 2] = (m[10] * r + m[11] * g + m[12] * b + m[14]).round().clamp(0, 255);
    }
  }

  /// The curve tables for [a] (r, g, b), applied in this order to each value x (0–255):
  /// brightness shifts it (±60), contrast scales it about the middle (×1.8 … ×0.3), shadows lifts or deepens the dark
  /// end only (up to ±80 at black, nothing at white), warmth adds to red and takes from blue (±30; down = cooler, so
  /// yellowed paper goes white).
  static List<Uint8List> curves(PageAdjust a) {
    final b = a[PageAdjustment.brightness], c = a[PageAdjustment.contrast], sh = a[PageAdjustment.shadows], w = a[PageAdjustment.warmth];
    final k = c >= 0 ? 1 + 0.8 * c : 1 + 0.7 * c;
    return [
      for (var ch = 0; ch < 3; ch++)
        Uint8List.fromList([
          for (var x = 0; x < 256; x++)
            () {
              var v = x + 60 * b;
              v = (v - 127.5) * k + 127.5;
              final dark = 1 - (v.clamp(0, 255) / 255);
              v += 80 * sh * dark * dark;
              if (ch == 0) v += 30 * w;
              if (ch == 2) v -= 30 * w;
              return v.round().clamp(0, 255);
            }(),
        ]),
    ];
  }

  /// Applies [a] to packed RGB or RGBA ([channels]) of a [w] × [h] picture in place: the curves, then sharpness as an
  /// unsharp mask (a box blur of [radius] px; up sharpens, down softens). Callers scale [radius] with the picture, so
  /// a 1200 px preview and a 3000 px page look alike.
  static void applyAdjust(Uint8List px, int w, int h, PageAdjust a, {int channels = 3, int radius = 1}) {
    if (a.hasCurves) {
      final t = curves(a);
      final r = t[0], g = t[1], b = t[2];
      for (var i = 0; i + 2 < px.length; i += channels) {
        px[i] = r[px[i]];
        px[i + 1] = g[px[i + 1]];
        px[i + 2] = b[px[i + 2]];
      }
    }
    final s = a[PageAdjustment.sharpness];
    if (s == 0 || w < 3 || h < 3) return;
    final amount = s > 0 ? 1.6 * s : 0.9 * s;
    final blur = _boxBlur(px, w, h, channels, math.max(1, radius));
    for (var i = 0; i < w * h; i++) {
      final o = i * channels;
      for (var c = 0; c < 3; c++) {
        final x = px[o + c];
        px[o + c] = (x + amount * (x - blur[o + c])).round().clamp(0, 255);
      }
    }
  }

  /// A separable box blur of the colour channels (running sums: cost doesn't grow with [r]).
  static Uint8List _boxBlur(Uint8List px, int w, int h, int channels, int r) {
    final tmp = Uint8List(px.length);
    final out = Uint8List(px.length);
    for (var y = 0; y < h; y++) {
      for (var c = 0; c < 3; c++) {
        var sum = 0;
        for (var x = -r; x <= r; x++) {
          sum += px[(y * w + x.clamp(0, w - 1)) * channels + c];
        }
        for (var x = 0; x < w; x++) {
          tmp[(y * w + x) * channels + c] = sum ~/ (2 * r + 1);
          sum += px[(y * w + (x + r + 1).clamp(0, w - 1)) * channels + c] - px[(y * w + (x - r).clamp(0, w - 1)) * channels + c];
        }
      }
    }
    for (var x = 0; x < w; x++) {
      for (var c = 0; c < 3; c++) {
        var sum = 0;
        for (var y = -r; y <= r; y++) {
          sum += tmp[(y.clamp(0, h - 1) * w + x) * channels + c];
        }
        for (var y = 0; y < h; y++) {
          out[(y * w + x) * channels + c] = sum ~/ (2 * r + 1);
          sum += tmp[((y + r + 1).clamp(0, h - 1) * w + x) * channels + c] - tmp[((y - r).clamp(0, h - 1) * w + x) * channels + c];
        }
      }
    }
    return out;
  }

  /// The live preview: [rgba] (≤ 1200 px, the whole picture) through the filter [matrix] and then [a]. Returns a new
  /// buffer; meant for a background isolate.
  static Uint8List previewRgba(Uint8List rgba, int w, int h, List<double> matrix, PageAdjust a) {
    final out = Uint8List.fromList(rgba);
    applyFilter(out, matrix, channels: 4);
    applyAdjust(out, w, h, a, channels: 4, radius: math.max(1, (math.max(w, h) / 1200).round()));
    return out;
  }

  /// Reads [src], applies [edit] (crop and turn in one perspective warp, then the filter) and writes a JPEG to [dst].
  /// Runs in a background isolate. Returns the written size in pixels.
  static Future<(int, int)> apply({required String src, required String dst, required PageEdit edit, int quality = 92, int maxLong = maxLongSide}) {
    return Isolate.run(() => applySync(src: src, dst: dst, edit: edit, quality: quality, maxLong: maxLong));
  }

  static (int, int) applySync({required String src, required String dst, required PageEdit edit, int quality = 92, int maxLong = maxLongSide}) {
    final decoded = img.decodeImage(File(src).readAsBytesSync());
    if (decoded == null) throw const FormatException('unreadable image');
    final page = img.bakeOrientation(decoded).convert(format: img.Format.uint8, numChannels: 3);
    final sw = page.width, sh = page.height;
    final rgb = page.getBytes(order: img.ChannelOrder.rgb);
    final (ow, oh) = outputSize(edit.quad, Size(sw.toDouble(), sh.toDouble()), maxLong: maxLong);
    final out = warpRgb(rgb, sw, sh, edit.quad, ow, oh);
    if (edit.filter != PageFilter.original) {
      final levels = edit.filter == PageFilter.bright ? (edit.levels ?? brightLevels(out, 3)) : null;
      applyFilter(out, matrix(edit.filter, levels: levels));
    }
    if (!edit.adjust.isNeutral) applyAdjust(out, ow, oh, edit.adjust, radius: math.max(1, (math.max(ow, oh) / 1200).round()));
    final image = img.Image.fromBytes(width: ow, height: oh, bytes: out.buffer, numChannels: 3, order: img.ChannelOrder.rgb);
    final tmp = File('$dst.tmp');
    tmp.writeAsBytesSync(img.encodeJpg(image, quality: quality), flush: true);
    tmp.renameSync(dst);
    return (ow, oh);
  }
}
