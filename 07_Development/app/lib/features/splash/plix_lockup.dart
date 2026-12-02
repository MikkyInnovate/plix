import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../ui/liquid_logo.dart';

/// S01 version C "Resolve" as one frame: the untouched horizontal lockup (light or on-dark file, never recoloured), split
/// into the sticker and the wordmark so the sticker can start alone at the system-splash size in the screen's centre and
/// glide into its place while the wordmark slides out from behind it. Shared by the first-run splash (S01) and the
/// returning student's cold start (S00), which drive it with their own clocks.
///
/// Optionally the sticker fills with water ([level]): the faint vessel (the same art at [LiquidLogo.emptyOpacity], the
/// iOS launch screen's frame) with the full sticker clipped under the [WaterLine].
class PlixLockup extends StatefulWidget {
  const PlixLockup({
    super.key,
    required this.dark,
    required this.glide,
    required this.word,
    this.sticker = 1,
    this.level,
    this.phase = 0,
    this.calm = 0,
  });

  /// Neutral.950 ground: the on-dark lockup (white wordmark). Otherwise the standard lockup (ink wordmark).
  final bool dark;

  /// 0: the sticker alone, [iconW] wide, centred on the box; 1: the full lockup.
  final double glide;

  /// The wordmark's opacity.
  final double word;

  /// The sticker's opacity when there's no water ([LiquidLogo.emptyOpacity] is the launch screen's frame).
  final double sticker;

  /// How full the sticker is, 0 to 1; null for no water (the sticker at [sticker] opacity).
  final double? level;

  /// The wave's position in its loop and its height (see [WaterLine]).
  final double phase, calm;

  /// S01 Resolve's motion: the glide (500 ms, emphasized decelerate), the wordmark's fade (200 ms, standard, starting
  /// 60 ms into the glide) and the exit (150 ms: opacity to 0, scale to 0.96, ease out).
  static const Curve glideCurve = Cubic(0.05, 0.7, 0.1, 1.0), wordCurve = Cubic(0.2, 0, 0, 1);
  static const int glideMs = 500, wordDelayMs = 60, wordMs = 200, exitMs = 150;
  static const double exitScale = 0.96;

  /// The lockup's width, and the symbol's width in the system splash (n001 C).
  static const double lockW = PlixSpace.s14 * 2.75, iconW = PlixSpace.s14 * 1.4;

  /// The lockup file's own geometry (viewBox 591.68 x 234.91; the sticker is 0.38–159.82 x 9.9–171.9).
  static const double _vbW = 591.68, _vbH = 234.91;
  static const Rect _sticker = Rect.fromLTRB(0, 9.9, 159.82, 171.9);
  static const double _u = lockW / _vbW;

  /// The lockup's height.
  static const double lockH = _vbH * _u;

  static final Map<bool, (String, String)> _parts = {};

  static String _file(bool dark) => 'assets/images/logo/lockup/plix-lockup-horizontal${dark ? '-on-dark' : ''}.svg';

  /// Reads and splits both colourways once. Await it before `runApp` and the first frame already has the lockup.
  static Future<void> precache() => Future.wait([_load(false), _load(true)]);

  static Future<void> _load(bool dark) async {
    if (_parts.containsKey(dark)) return;
    try {
      final svg = await rootBundle.loadString(_file(dark));
      final paths = RegExp('<path[^>]*/>').allMatches(svg).map((m) => m.group(0)!).toList();
      if (paths.length < 3) return;
      final open = svg.substring(0, svg.indexOf('<path'));
      _parts[dark] = ('$open${paths[0]}${paths[1]}</svg>', '$open${paths[2]}</svg>');
    } catch (_) {
      // asked again next time; meanwhile the faint symbol holds
    }
  }

  @override
  State<PlixLockup> createState() => _PlixLockupState();
}

class _PlixLockupState extends State<PlixLockup> {
  @override
  void initState() {
    super.initState();
    _ensure();
  }

  @override
  void didUpdateWidget(PlixLockup old) {
    super.didUpdateWidget(old);
    if (old.dark != widget.dark) _ensure();
  }

  void _ensure() {
    final dark = widget.dark;
    if (PlixLockup._parts.containsKey(dark)) return;
    PlixLockup._load(dark).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    const u = PlixLockup._u, w = PlixLockup.lockW, h = PlixLockup.lockH;
    const sticker = PlixLockup._sticker;
    final parts = PlixLockup._parts[widget.dark];
    if (parts == null) {
      // still loading: hold the launch screen's frame
      return const SizedBox(
        width: w,
        height: h,
        child: OverflowBox(
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Opacity(opacity: LiquidLogo.emptyOpacity, child: PlixSymbol(size: PlixLockup.iconW * PlixSymbol.aspect)),
        ),
      );
    }
    final m = widget.glide;
    const double k = PlixLockup.iconW / 159.82 / u;
    // From the screen's centre at the system-splash size to its own place in the lockup.
    final from = Offset(PlixLockup._vbW / 2 - sticker.center.dx, PlixLockup._vbH / 2 - sticker.center.dy) * u;
    final art = SvgPicture.string(parts.$1, width: w, height: h);
    final level = widget.level;
    final Widget stickerLayer;
    if (level == null) {
      stickerLayer = Opacity(opacity: widget.sticker, child: art);
    } else if (level >= 1) {
      stickerLayer = art;
    } else {
      stickerLayer = Stack(children: [
        Opacity(opacity: LiquidLogo.emptyOpacity, child: art),
        ClipPath(
          clipper: _StickerWater(
            WaterLine(level: level, phase: widget.phase, still: false, calm: widget.calm),
            Rect.fromLTRB(sticker.left * u, sticker.top * u, sticker.right * u, sticker.bottom * u),
          ),
          child: art,
        ),
      ]);
    }
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(-0.16 * w * (1 - m), 0),
            child: Opacity(opacity: widget.word.clamp(0.0, 1.0), child: SvgPicture.string(parts.$2, width: w, height: h)),
          ),
          Transform.translate(
            offset: from * (1 - m),
            child: Transform.scale(
              scale: k + (1 - k) * m,
              alignment: Alignment(sticker.center.dx / PlixLockup._vbW * 2 - 1, sticker.center.dy / PlixLockup._vbH * 2 - 1),
              child: stickerLayer,
            ),
          ),
        ],
      ),
    );
  }
}

/// [WaterLine] laid over the sticker's own bounds inside the lockup.
class _StickerWater extends CustomClipper<Path> {
  const _StickerWater(this.water, this.rect);

  final WaterLine water;
  final Rect rect;

  @override
  Path getClip(Size size) => water.getClip(rect.size).shift(rect.topLeft);

  @override
  bool shouldReclip(_StickerWater old) => old.rect != rect || water.shouldReclip(old.water);
}
