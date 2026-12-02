import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The untouched Plix symbol (S1, approved on light and dark grounds), drawn from one shared vector picture so it can
/// be painted on the very first frame once [PlixSymbol.precache] has run (no async gap, so no blank frame after the
/// native launch screen).
class PlixSymbol extends StatefulWidget {
  const PlixSymbol({super.key, required this.size});

  /// The box the symbol is fitted into (contain, centred), like `SvgPicture.asset(width: size, height: size)`.
  final double size;

  static const String asset = 'assets/images/logo/symbol/plix-symbol.svg';

  /// The symbol file's own aspect (viewBox 419.38 × 424.84): a box this many times the symbol's width holds it exactly.
  static const double aspect = 424.84 / 419.38;

  static PictureInfo? _picture;
  static Future<PictureInfo>? _loading;

  /// Loads the vector once. Await it before `runApp` and the first Flutter frame already has the logo.
  static Future<void> precache() async {
    if (_picture != null) return;
    _loading ??= vg.loadPicture(const SvgAssetLoader(asset), null).then((p) => _picture = p);
    try {
      await _loading;
    } catch (_) {
      _loading = null; // asked again next time
    }
  }

  @override
  State<PlixSymbol> createState() => _PlixSymbolState();
}

class _PlixSymbolState extends State<PlixSymbol> {
  @override
  void initState() {
    super.initState();
    if (PlixSymbol._picture == null) {
      PlixSymbol.precache().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final picture = PlixSymbol._picture;
    return SizedBox.square(
      dimension: widget.size,
      child: picture == null ? null : CustomPaint(painter: _SymbolPainter(picture)),
    );
  }
}

class _SymbolPainter extends CustomPainter {
  const _SymbolPainter(this.info);

  final PictureInfo info;

  @override
  void paint(Canvas canvas, Size size) {
    final src = info.size;
    if (src.isEmpty) return;
    final k = math.min(size.width / src.width, size.height / src.height);
    canvas
      ..save()
      ..translate((size.width - src.width * k) / 2, (size.height - src.height * k) / 2)
      ..scale(k)
      ..drawPicture(info.picture)
      ..restore();
  }

  @override
  bool shouldRepaint(_SymbolPainter old) => old.info != info;
}

/// The Plix symbol filling with its own colour from the bottom, a soft wave on the surface; the empty part shows faintly.
/// Mikky, 2026-12-01: "the Plix logo, like water filling it up". Used by S07's setting-up moment and the cold-start
/// launch moment. The logo itself is never recoloured: the fill is the logo, clipped; the empty vessel is the same logo
/// at [emptyOpacity]; the optional [shine] is a light band laid over the logo's own pixels only.
class LiquidLogo extends StatelessWidget {
  const LiquidLogo({
    super.key,
    required this.level,
    required this.phase,
    this.still = false,
    this.size = 132,
    this.calm = 1,
    this.shine,
    this.shineStrength = 0.3,
  });

  /// How full, 0 (empty) to 1 (full).
  final double level;

  /// The wave's position in its loop, 0 to 1.
  final double phase;

  /// Flat water (Remove animations).
  final bool still;

  /// The square box the symbol is fitted into.
  final double size;

  /// Multiplies the wave's height: 1 is S07's wave, 0 is flat water. Lets the launch moment settle the surface.
  final double calm;

  /// Where the diagonal light band is, 0 (off the left) to 1 (off the right); null for none.
  final double? shine;

  /// The band's peak white, 0 to 1.
  final double shineStrength;

  /// The empty vessel: the same logo, faint. The iOS launch screen shows exactly this (LaunchImage at alpha 0.16).
  static const double emptyOpacity = 0.16;

  @override
  Widget build(BuildContext context) {
    final symbol = PlixSymbol(size: size);
    final s = shine;
    final full = s == null || shineStrength <= 0
        ? symbol
        : ShaderMask(
            // srcATop: the band only lands where the logo is, and the knocked-out p stays knocked out.
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => _band(bounds, s, shineStrength),
            child: symbol,
          );
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Opacity(opacity: emptyOpacity, child: symbol),
          ClipPath(clipper: WaterLine(level: level, phase: phase, still: still, calm: calm), child: full),
        ],
      ),
    );
  }

  static Shader _band(Rect bounds, double at, double strength) {
    const white = Color(0xFFFFFFFF);
    // A soft band about a third of the logo wide, travelling along the top-left → bottom-right diagonal.
    final dx = (at * 2 - 1) * bounds.width * 1.3;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [white.withValues(alpha: 0), white.withValues(alpha: strength), white.withValues(alpha: 0)],
      stops: const [0.36, 0.5, 0.64],
    ).createShader(bounds.shift(Offset(dx, dx * 0.35)));
  }
}

/// The water's surface: everything below it shows the full logo.
class WaterLine extends CustomClipper<Path> {
  const WaterLine({required this.level, required this.phase, required this.still, this.calm = 1});

  final double level;
  final double phase;
  final bool still;
  final double calm;

  @override
  Path getClip(Size size) {
    final top = size.height * (1 - level.clamp(0.0, 1.0));
    final path = Path()..moveTo(0, size.height);
    // a gentle wave that calms as the symbol fills; flat when full or when motion is off
    final amp = still || level >= 0.999 ? 0.0 : size.height * 0.035 * (1 - level * 0.6) * calm.clamp(0.0, 1.0);
    for (var x = 0.0; x <= size.width; x += 2) {
      final y = top + amp * math.sin((x / size.width) * 2 * math.pi + phase * 2 * math.pi);
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(WaterLine old) => old.level != level || old.phase != phase || old.still != still || old.calm != calm;
}
