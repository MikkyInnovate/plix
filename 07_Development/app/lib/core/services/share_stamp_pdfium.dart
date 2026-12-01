import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:pdfium_dart/pdfium_dart.dart' as pdfium_bindings;

/// The drawing half of the "Shared on Plix" footer stamp (FR-PUB-23, S40).
///
/// Pure PDFium calls on an already-open document handle, with no Flutter or
/// pdfrx import, so it runs from `share_stamp.dart` on device and from a plain
/// Dart script on the Mac. It never covers page content: each page is made a
/// little taller at its visual bottom edge (MediaBox and CropBox grow by the
/// band height) and the band is drawn in the new strip. Pages that already carry
/// a stamp are left as they are, so a re-shared download keeps the first credit.
///
/// Returns the number of pages stamped.
int drawShareStamps(pdfium_bindings.PDFium pdfium, int documentAddress, ShareStampSpec spec) {
  final doc = Pointer<pdfium_bindings.fpdf_document_t__>.fromAddress(documentAddress);
  final count = pdfium.FPDF_GetPageCount(doc);
  var stamped = 0;
  for (var i = 0; i < count; i++) {
    final page = pdfium.FPDF_LoadPage(doc, i);
    if (page == nullptr) continue;
    try {
      if (_alreadyStamped(pdfium, page)) continue;
      _stampPage(pdfium, doc, page, spec);
      stamped++;
    } finally {
      pdfium.FPDF_ClosePage(page);
    }
  }
  return stamped;
}

/// One stamping run, sent to pdfrx's PDFium worker isolate.
class ShareStampJob {
  const ShareStampJob(this.documentAddress, this.spec, this.pdfiumModulePath);
  final int documentAddress;
  final ShareStampSpec spec;

  /// `Pdfrx.pdfiumModulePath` (set on desktop hosts and tests; null on device).
  final String? pdfiumModulePath;
}

/// Entry point for `PdfrxEntryFunctions.instance.compute`: PDFium's system-font
/// callback is bound to the worker isolate, so text and page-content calls
/// must run there. Returns the number of pages stamped.
int stampDocumentInWorker(ShareStampJob job) {
  final pdfium = _workerPdfium ??= pdfium_bindings.PDFium(
    job.pdfiumModulePath != null
        ? DynamicLibrary.open(job.pdfiumModulePath!)
        : Platform.isIOS || Platform.isMacOS
            ? DynamicLibrary.process() // linked into the app by pdfium_flutter
            : DynamicLibrary.open(Platform.isWindows ? 'pdfium.dll' : 'libpdfium.so'),
  );
  return drawShareStamps(pdfium, job.documentAddress, job.spec);
}

pdfium_bindings.PDFium? _workerPdfium;

/// What the band says and where it links. [line] is the printed text,
/// [uri] the full link the band opens (null for no link).
class ShareStampSpec {
  const ShareStampSpec({required this.line, this.uri});
  final String line;
  final String? uri;

  static const marker = 'Shared on Plix';
}

// ---- Look (S40 `.s40-stamp`, S33 `a-pile` footer; tokens v0.2.8) ----
// Sizes are PDF points for an A4-wide page; other widths scale with the page.
const double _bandHeight = 24; // 8.5 mm
const double _symbolHeight = 14.4; // 5.1 mm, just over the small drawing's 5 mm print minimum
const double _gap = 5; // symbol to text; above the 0.5c tight-UI clear space (2.3 pt here)
const double _fontSize = 7.5; // label-small, scaled for print
const double _sideMargin = 28; // keeps the line and hairline off the page edges
const double _hairline = 0.5;
const double _a4Width = 595.28;
const _ink = (0x5F, 0x58, 0x5E); // neutral.600 (--plix-grey-600), the S40 stamp colour
const _rule = (0xDE, 0xD6, 0xDD); // neutral.200, the hairline between page and band
const _sticker = (0xB0, 0x4F, 0xA8); // orchid.500, symbol S1
const _flap = (0xF2, 0xA0, 0xE9); // orchid.300, symbol S1 flap

// assets/images/logo/symbol/plix-symbol-small.svg (colourway S1, small drawing for
// 16 to 31 px / 5 to 8 mm), path data copied as-is. share_stamp_test checks it
// still matches the asset, so a regenerated logo can't silently drift.
const double symbolViewBoxWidth = 419.38;
const double symbolViewBoxHeight = 424.84;
const String symbolStickerPath =
    'M89.52 27.73L279.65 1.01A104 104 0 0 1 397.12 89.52L416.04 224.2L384.35 228.65A128 128 0 0 0 275.41 373.22L279.87 404.91L145.19 423.84A104 104 0 0 1 27.73 335.32L1.01 145.19A104 104 0 0 1 89.52 27.73ZM112.92 323.29A28.44 28.44 0 0 0 169.25 315.37L160.08 250.11A97.96 97.96 0 1 0 135.32 73.98L138.47 96.33A28.44 28.44 0 0 0 82.14 104.24ZM233.76 149.95A45.82 45.82 0 0 1 143.01 162.7A45.82 45.82 0 0 1 233.76 149.95Z';
const String symbolFlapPath = 'M303.63 401.57L299.18 369.88A104 104 0 0 1 387.69 252.42L419.38 247.96Z';

bool _alreadyStamped(pdfium_bindings.PDFium pdfium, pdfium_bindings.FPDF_PAGE page) {
  final text = pdfium.FPDFText_LoadPage(page);
  if (text == nullptr) return false;
  final needle = ShareStampSpec.marker.toNativeUtf16();
  try {
    final find = pdfium.FPDFText_FindStart(text, needle.cast(), 0, 0);
    if (find == nullptr) return false;
    final found = pdfium.FPDFText_FindNext(find) != 0;
    pdfium.FPDFText_FindClose(find);
    return found;
  } finally {
    calloc.free(needle);
    pdfium.FPDFText_ClosePage(text);
  }
}

void _stampPage(
  pdfium_bindings.PDFium pdfium,
  pdfium_bindings.FPDF_DOCUMENT doc,
  pdfium_bindings.FPDF_PAGE page,
  ShareStampSpec spec,
) {
  // The visible box (CropBox clipped to MediaBox), in unrotated page space.
  final box = calloc<pdfium_bindings.FS_RECTF>();
  double l, b, r, t;
  try {
    if (pdfium.FPDF_GetPageBoundingBox(page, box) == 0) throw StateError('no page box');
    l = math.min(box.ref.left, box.ref.right);
    r = math.max(box.ref.left, box.ref.right);
    b = math.min(box.ref.bottom, box.ref.top);
    t = math.max(box.ref.bottom, box.ref.top);
  } finally {
    calloc.free(box);
  }

  // /Rotate decides which page-space edge the reader sees as the bottom.
  final quarter = pdfium.FPDFPage_GetRotation(page) & 3;
  final visualWidth = quarter.isEven ? r - l : t - b;
  final s = (visualWidth / _a4Width).clamp(0.6, 3.0);
  final h = _bandHeight * s;

  // Band space: u runs left to right along the visual bottom, v up from the
  // new bottom edge. _Affine maps it into page space for each rotation.
  final _Affine m;
  switch (quarter) {
    case 1: // shown 90° clockwise: the page's right edge is the bottom
      m = _Affine(0, 1, -1, 0, r + h, b);
      r += h;
    case 2:
      m = _Affine(-1, 0, 0, -1, r, t + h);
      t += h;
    case 3:
      m = _Affine(0, -1, 1, 0, l - h, t);
      l -= h;
    default:
      m = _Affine(1, 0, 0, 1, l, b - h);
      b -= h;
  }
  pdfium.FPDFPage_SetMediaBox(page, l, b, r, t);
  pdfium.FPDFPage_SetCropBox(page, l, b, r, t);

  // Hairline where the page ends and the band begins.
  final margin = _sideMargin * s;
  final rule = pdfium.FPDFPageObj_CreateNewPath(margin, h);
  pdfium.FPDFPath_LineTo(rule, visualWidth - margin, h);
  pdfium.FPDFPageObj_SetStrokeColor(rule, _rule.$1, _rule.$2, _rule.$3, 255);
  pdfium.FPDFPageObj_SetStrokeWidth(rule, _hairline * s);
  pdfium.FPDFPath_SetDrawMode(rule, 0, 1);
  _place(pdfium, page, rule, m);

  // Text first, so its width sets where the group starts.
  var fontSize = _fontSize * s;
  var symbolH = _symbolHeight * s;
  var gap = _gap * s;
  final text = _newText(pdfium, doc, spec.line, fontSize);
  var textW = _width(pdfium, text);
  final maxW = visualWidth - 2 * margin;
  var groupW = symbolH * symbolViewBoxWidth / symbolViewBoxHeight + gap + textW;
  if (groupW > maxW && groupW > 0) {
    // Narrow page: shrink the whole line rather than clip it.
    final k = maxW / groupW;
    pdfium.FPDFPageObj_Transform(text, k, 0, 0, k, 0, 0);
    fontSize *= k;
    symbolH *= k;
    gap *= k;
    textW *= k;
    groupW = maxW;
  }
  final symbolW = symbolH * symbolViewBoxWidth / symbolViewBoxHeight;
  final x0 = (visualWidth - groupW) / 2;

  // Symbol, vertically centred in the band, full-colour S1, uniform scale.
  final k = symbolH / symbolViewBoxHeight;
  final sy = (h - symbolH) / 2;
  for (final (d, rgb) in [(symbolStickerPath, _sticker), (symbolFlapPath, _flap)]) {
    final path = _svgPath(pdfium, d);
    if (path == null) continue;
    pdfium.FPDFPageObj_SetFillColor(path, rgb.$1, rgb.$2, rgb.$3, 255);
    pdfium.FPDFPath_SetDrawMode(path, pdfium_bindings.FPDF_FILLMODE_WINDING, 0);
    // SVG is y-down: flip, scale, then sit it in the band.
    pdfium.FPDFPageObj_Transform(path, k, 0, 0, -k, x0, sy + symbolH);
    _place(pdfium, page, path, m);
  }

  // Line of text: baseline so the cap height (Helvetica 0.718 em) is centred.
  final baseline = (h - 0.718 * fontSize) / 2;
  pdfium.FPDFPageObj_Transform(text, 1, 0, 0, 1, x0 + symbolW + gap, baseline);
  _place(pdfium, page, text, m);

  // The link back covers the whole line, so it's easy to tap.
  final uri = spec.uri;
  if (uri != null && uri.isNotEmpty) {
    final annot = pdfium.FPDFPage_CreateAnnot(page, pdfium_bindings.FPDF_ANNOT_LINK);
    if (annot != nullptr) {
      final rect = calloc<pdfium_bindings.FS_RECTF>();
      final cUri = uri.toNativeUtf8();
      try {
        final pad = 2 * s;
        final a = m.apply(x0 - pad, 0);
        final c = m.apply(x0 + groupW + pad, h);
        rect.ref
          ..left = math.min(a.$1, c.$1)
          ..right = math.max(a.$1, c.$1)
          ..bottom = math.min(a.$2, c.$2)
          ..top = math.max(a.$2, c.$2);
        pdfium.FPDFAnnot_SetRect(annot, rect);
        pdfium.FPDFAnnot_SetBorder(annot, 0, 0, 0);
        pdfium.FPDFAnnot_SetFlags(annot, pdfium_bindings.FPDF_ANNOT_FLAG_PRINT);
        pdfium.FPDFAnnot_SetURI(annot, cUri.cast());
      } finally {
        calloc.free(rect);
        calloc.free(cUri);
        pdfium.FPDFPage_CloseAnnot(annot);
      }
    }
  }

  if (pdfium.FPDFPage_GenerateContent(page) == 0) throw StateError('could not write page content');
}

void _place(
  pdfium_bindings.PDFium pdfium,
  pdfium_bindings.FPDF_PAGE page,
  pdfium_bindings.FPDF_PAGEOBJECT obj,
  _Affine m,
) {
  pdfium.FPDFPageObj_Transform(obj, m.a, m.b, m.c, m.d, m.e, m.f);
  pdfium.FPDFPage_InsertObject(page, obj);
}

pdfium_bindings.FPDF_PAGEOBJECT _newText(
  pdfium_bindings.PDFium pdfium,
  pdfium_bindings.FPDF_DOCUMENT doc,
  String line,
  double size,
) {
  final font = 'Helvetica'.toNativeUtf8();
  final value = line.toNativeUtf16();
  try {
    final obj = pdfium.FPDFPageObj_NewTextObj(doc, font.cast(), size);
    if (obj == nullptr) throw StateError('no text object');
    pdfium.FPDFText_SetText(obj, value.cast());
    pdfium.FPDFPageObj_SetFillColor(obj, _ink.$1, _ink.$2, _ink.$3, 255);
    return obj;
  } finally {
    calloc.free(font);
    calloc.free(value);
  }
}

double _width(pdfium_bindings.PDFium pdfium, pdfium_bindings.FPDF_PAGEOBJECT obj) {
  final v = calloc<Float>(4);
  try {
    if (pdfium.FPDFPageObj_GetBounds(obj, v, v + 1, v + 2, v + 3) == 0) return 0;
    return v[2] - v[0];
  } finally {
    calloc.free(v);
  }
}

/// Builds a PDFium path from SVG path data (absolute M, L, H, V, C, A, Z,
/// which is all the logo files use). Arcs become cubic Béziers.
pdfium_bindings.FPDF_PAGEOBJECT? _svgPath(pdfium_bindings.PDFium pdfium, String d) {
  final segs = svgPathToCubics(d);
  if (segs.isEmpty) return null;
  pdfium_bindings.FPDF_PAGEOBJECT? path;
  for (final seg in segs) {
    switch (seg) {
      case SvgMove(:final x, :final y):
        if (path == null) {
          path = pdfium.FPDFPageObj_CreateNewPath(x, y);
        } else {
          pdfium.FPDFPath_MoveTo(path, x, y);
        }
      case SvgLine(:final x, :final y):
        pdfium.FPDFPath_LineTo(path!, x, y);
      case SvgCubic(:final x1, :final y1, :final x2, :final y2, :final x, :final y):
        pdfium.FPDFPath_BezierTo(path!, x1, y1, x2, y2, x, y);
      case SvgClose():
        pdfium.FPDFPath_Close(path!);
    }
  }
  return path;
}

class _Affine {
  const _Affine(this.a, this.b, this.c, this.d, this.e, this.f);
  final double a, b, c, d, e, f;
  (double, double) apply(double x, double y) => (a * x + c * y + e, b * x + d * y + f);
}

// ---- SVG path data to move/line/cubic/close ----

sealed class SvgSeg {
  const SvgSeg();
}

class SvgMove extends SvgSeg {
  const SvgMove(this.x, this.y);
  final double x, y;
}

class SvgLine extends SvgSeg {
  const SvgLine(this.x, this.y);
  final double x, y;
}

class SvgCubic extends SvgSeg {
  const SvgCubic(this.x1, this.y1, this.x2, this.y2, this.x, this.y);
  final double x1, y1, x2, y2, x, y;
}

class SvgClose extends SvgSeg {
  const SvgClose();
}

/// Parses absolute SVG path data. Throws [FormatException] on anything else.
List<SvgSeg> svgPathToCubics(String d) {
  final tokens = RegExp(r'[MLHVCAZ]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?', caseSensitive: true)
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList();
  final out = <SvgSeg>[];
  var i = 0;
  var cmd = '';
  double cx = 0, cy = 0, sx = 0, sy = 0;
  double n() => double.parse(tokens[i++]);
  bool isNum() => i < tokens.length && !RegExp(r'^[A-Z]$').hasMatch(tokens[i]);
  while (i < tokens.length) {
    if (!isNum()) cmd = tokens[i++];
    switch (cmd) {
      case 'M':
        cx = sx = n();
        cy = sy = n();
        out.add(SvgMove(cx, cy));
        cmd = 'L'; // extra pairs after M are lines
      case 'L':
        cx = n();
        cy = n();
        out.add(SvgLine(cx, cy));
      case 'H':
        cx = n();
        out.add(SvgLine(cx, cy));
      case 'V':
        cy = n();
        out.add(SvgLine(cx, cy));
      case 'C':
        final c = SvgCubic(n(), n(), n(), n(), n(), n());
        out.add(c);
        cx = c.x;
        cy = c.y;
      case 'A':
        final rx = n(), ry = n(), rot = n(), large = n() != 0, sweep = n() != 0, x = n(), y = n();
        out.addAll(_arc(cx, cy, rx, ry, rot, large, sweep, x, y));
        cx = x;
        cy = y;
      case 'Z':
        out.add(const SvgClose());
        cx = sx;
        cy = sy;
      default:
        throw FormatException('Unsupported SVG path command "$cmd"');
    }
  }
  return out;
}

/// SVG endpoint arc (spec F.6.5) as cubics, one per ≤ 90° slice.
List<SvgSeg> _arc(double x1, double y1, double rx, double ry, double rotDeg, bool large, bool sweep, double x2, double y2) {
  if (rx == 0 || ry == 0) return [SvgLine(x2, y2)];
  rx = rx.abs();
  ry = ry.abs();
  final phi = rotDeg * math.pi / 180;
  final cosP = math.cos(phi), sinP = math.sin(phi);
  final dx = (x1 - x2) / 2, dy = (y1 - y2) / 2;
  final x1p = cosP * dx + sinP * dy;
  final y1p = -sinP * dx + cosP * dy;
  final lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry);
  if (lambda > 1) {
    rx *= math.sqrt(lambda);
    ry *= math.sqrt(lambda);
  }
  final num = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p;
  final den = rx * rx * y1p * y1p + ry * ry * x1p * x1p;
  var coef = den == 0 ? 0.0 : math.sqrt(math.max(0, num / den));
  if (large == sweep) coef = -coef;
  final cxp = coef * rx * y1p / ry;
  final cyp = -coef * ry * x1p / rx;
  final cx = cosP * cxp - sinP * cyp + (x1 + x2) / 2;
  final cy = sinP * cxp + cosP * cyp + (y1 + y2) / 2;
  double angle(double ux, double uy, double vx, double vy) {
    final a = math.atan2(ux * vy - uy * vx, ux * vx + uy * vy);
    return a;
  }

  final theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry);
  var delta = angle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry);
  if (!sweep && delta > 0) delta -= 2 * math.pi;
  if (sweep && delta < 0) delta += 2 * math.pi;

  final slices = (delta.abs() / (math.pi / 2)).ceil().clamp(1, 8);
  final step = delta / slices;
  final k = 4 / 3 * math.tan(step / 4);
  (double, double) pt(double a) {
    final ex = rx * math.cos(a), ey = ry * math.sin(a);
    return (cosP * ex - sinP * ey + cx, sinP * ex + cosP * ey + cy);
  }

  (double, double) dpt(double a) {
    final ex = -rx * math.sin(a), ey = ry * math.cos(a);
    return (cosP * ex - sinP * ey, sinP * ex + cosP * ey);
  }

  final out = <SvgSeg>[];
  var a0 = theta1;
  for (var s = 0; s < slices; s++) {
    final a1 = a0 + step;
    final p0 = pt(a0), p1 = s == slices - 1 ? (x2, y2) : pt(a1);
    final d0 = dpt(a0), d1 = dpt(a1);
    out.add(SvgCubic(p0.$1 + k * d0.$1, p0.$2 + k * d0.$2, p1.$1 - k * d1.$1, p1.$2 - k * d1.$2, p1.$1, p1.$2));
    a0 = a1;
  }
  return out;
}
