import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../data/models/models.dart';
import '../../../../ui/plix_art.dart';
import '../course_cluster_card.dart';
import 'loading_kit.dart';

/// Explore while its courses load, in the look on trial ([loadingLook]). Every version lays out exactly as the loaded
/// screen does (the wall's header, the tall tile and four beside and below it, then a shelf of two rows), so nothing
/// moves when the content arrives; only what's inside the shapes changes.
class ExploreLoading extends StatelessWidget {
  const ExploreLoading({
    super.key,
    required this.look,
    required this.wallTitle,
    required this.wallSub,
    this.subjectArt,
    this.guess,
  });

  final LoadingLook look;

  /// The wall's header, known before anything loads ("Your courses", "300-level courses, shared by students").
  final String wallTitle;
  final String wallSub;

  /// The student's own subject sticker ('subjects/biochemistry'), when there is one.
  final String? subjectArt;

  /// The wall as it was last time on this phone (C shows it at once; B uses its stickers). Null on a first visit.
  final List<CourseClusterItem>? guess;

  static const int _tiles = 5;

  /// The fresher set from the S30 design, for a subject without its own sticker.
  static const List<String> _fallbackArt = [
    'subjects/mathematics',
    'subjects/chemistry',
    'subjects/english',
    'subjects/physics',
    'subjects/microbiology',
  ];

  /// The sticker in slot [i]: last time's course, else the student's subject, else the fresher set.
  String artFor(int i) {
    final g = guess;
    if (g != null && i < g.length) return artIdOf(g[i].stickerAsset);
    return subjectArt ?? _fallbackArt[i % _fallbackArt.length];
  }

  /// 'assets/images/illustrations/subjects/law.svg' → 'subjects/law' (as [CourseClusterCard] reads it).
  static String artIdOf(String asset) {
    final i = asset.indexOf('illustrations/');
    if (i < 0 || !asset.endsWith('.svg')) return 'subjects/computer-science';
    return asset.substring(i + 'illustrations/'.length, asset.length - 4);
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (look) {
      LoadingLook.a => LoadSweep(child: _layout(context, _SkelParts(context))),
      LoadingLook.b => _StickerBook(arts: [for (var i = 0; i < _tiles; i++) artFor(i)], build: (drop) => _layout(context, _BookParts(context, drop, this))),
      LoadingLook.c => _layout(context, _FirstParts(context, this)),
    };
    return Semantics(label: 'Loading Explore', container: true, child: body);
  }

  /// The loaded screen's frame (s30 `_body`, `_wallSection`, `_bandTiles`, `_shelf`), filled by [p].
  Widget _layout(BuildContext context, _Parts p) {
    const row = CourseClusterCard.rowHeight;
    const gap = SizedBox(width: PlixSpace.s4, height: PlixSpace.s4);
    // As many tiles as last time, when there was a last time, so the wall doesn't change shape when it arrives.
    final int n = math.min(_tiles, guess?.isNotEmpty == true ? guess!.length : _tiles);
    Widget band(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen), child: child);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlixSpace.s8),
        _head(p.wallLead()),
        const SizedBox(height: PlixSpace.s5),
        band(SizedBox(
          height: row * 2 + PlixSpace.s4,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: p.tile(0, tall: true)),
              if (n > 1) ...[
                gap,
                Expanded(
                  child: Column(children: [Expanded(child: p.tile(1)), if (n > 2) ...[gap, Expanded(child: p.tile(2))]]),
                ),
              ],
            ],
          ),
        )),
        if (n > 3) ...[
          const SizedBox(height: PlixSpace.s4),
          band(SizedBox(
            height: row,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [Expanded(child: p.tile(3)), gap, Expanded(child: n > 4 ? p.tile(4) : const SizedBox.shrink())],
            ),
          )),
        ],
        const SizedBox(height: PlixSpace.section),
        _head(p.shelfTitle('For you')),
        const SizedBox(height: PlixSpace.s2),
        band(Column(children: [p.row(0), p.row(1)])),
      ],
    );
  }

  /// s30 `_head`: the lead, and room for "See all" (kept, invisible, so the row is its real height).
  Widget _head(Widget lead) => Padding(
        padding: const EdgeInsetsDirectional.only(start: PlixSpace.insetScreen, end: PlixSpace.s2),
        child: Row(
          children: [
            Expanded(child: lead),
            ExcludeSemantics(
              child: Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: TextButton(
                  onPressed: null,
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5)),
                  child: const Text('See all'),
                ),
              ),
            ),
          ],
        ),
      );
}

/// The wall tile's sticker square ([CourseClusterCard] `_small` / `_big`).
Rect _artRect(Size s, bool tall) {
  if (tall) {
    const double d = PlixSpace.s14 + PlixSpace.s10;
    return Rect.fromLTWH(s.width - PlixSpace.s6 - d, PlixSpace.s6, d, d);
  }
  return Rect.fromLTWH(s.width - PlixSpace.s5 - PlixSpace.s12, PlixSpace.s5, PlixSpace.s12, PlixSpace.s12);
}

/// A wall tile's ground with [art] in the sticker square and [words] at the foot, as the real tile lays them out.
Widget _tileFrame(BuildContext context, {required bool tall, required Widget art, required Widget words}) {
  final px = PlixTheme.of(context);
  return ClipRRect(
    borderRadius: BorderRadius.circular(PlixRadius.card),
    child: ColoredBox(
      color: px.surfaceContainerLow,
      child: LayoutBuilder(builder: (context, box) {
        final r = _artRect(box.biggest, tall);
        return Stack(
          children: [
            PositionedDirectional(
              // the real tile's sticker sits at the end (right in LTR)
              end: box.maxWidth - r.right,
              top: r.top,
              width: r.width,
              height: r.height,
              child: art,
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(PlixSpace.s6),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [words]),
              ),
            ),
          ],
        );
      }),
    ),
  );
}

TextStyle _codeStyle(bool tall) => tall ? PlixType.headlineMedium : PlixType.headlineSmall;

/// What fills the frame, per look.
abstract class _Parts {
  Widget wallLead();
  Widget tile(int i, {bool tall = false});
  Widget shelfTitle(String title);
  Widget row(int i);
}

/// s30's wall lead: the shelf sticker, then the title over its line.
Widget _leadFrame({required Widget art, required Widget title, required Widget sub}) => Row(
      children: [
        SizedBox(width: PlixSpace.s14, height: PlixSpace.s10, child: art),
        const SizedBox(width: PlixSpace.s5),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, sub])),
      ],
    );

/// [PlixMaterialCard]'s frame: the page thumbnail, the title, type and pages, who shared it.
Widget _rowFrame(BuildContext context, {required Widget thumb, required Widget title, required Widget facts, required Widget avatar, required Widget handle}) {
  final px = PlixTheme.of(context);
  return Padding(
    padding: const EdgeInsets.only(bottom: PlixSpace.s4),
    child: Container(
      padding: const EdgeInsets.all(PlixSpace.s5),
      decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
      child: Row(
        children: [
          SizedBox(width: PlixSpace.s13, height: PlixSpace.s13 * PlixC.cardThumbnailRatio, child: thumb),
          const SizedBox(width: PlixSpace.s5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: PlixSpace.s2),
                facts,
                const SizedBox(height: PlixSpace.s3),
                Row(children: [SizedBox.square(dimension: PlixSpace.s8, child: avatar), const SizedBox(width: PlixSpace.s3), Expanded(child: handle)]),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _block(Color color, {double radius = PlixC.skeletonRadius, BoxShape shape = BoxShape.rectangle}) => DecoratedBox(
      decoration: BoxDecoration(color: color, shape: shape, borderRadius: shape == BoxShape.circle ? null : BorderRadius.circular(radius)),
    );

// ---------------------------------------------------------------- A · Wall skeleton

/// Every shape of the loaded wall, in skeleton grey, still; [LoadSweep] lights them as one surface.
class _SkelParts implements _Parts {
  _SkelParts(this.context) : px = PlixTheme.of(context);
  final BuildContext context;
  final PlixTheme px;

  // The words are a little narrower than the room, and not all the same, so it reads as text, not a grid.
  static const List<double> _code = [0.42, 0.62, 0.55, 0.6, 0.5];
  static const List<double> _title = [0.7, 0.58, 0.66, 0.52, 0.62];

  @override
  Widget wallLead() => _leadFrame(
        art: Padding(padding: const EdgeInsets.all(PlixSpace.s1), child: _block(px.skeleton, radius: PlixRadius.tag(PlixSpace.s10))),
        title: const LineBar(PlixType.titleLarge, widthFactor: 0.55),
        sub: const LineBar(PlixType.bodySmall, widthFactor: 0.8),
      );

  @override
  Widget tile(int i, {bool tall = false}) => _tileFrame(
        context,
        tall: tall,
        art: _block(px.skeleton, radius: PlixRadius.tag(tall ? PlixSpace.s14 + PlixSpace.s10 : PlixSpace.s12)),
        words: Padding(
          padding: EdgeInsetsDirectional.only(end: tall ? 0 : PlixSpace.s11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LineBar(_codeStyle(tall), widthFactor: _code[i]),
              LineBar(PlixType.bodySmall, widthFactor: _title[i]),
              const LineBar(PlixType.bodySmall, widthFactor: 0.4),
            ],
          ),
        ),
      );

  @override
  Widget shelfTitle(String title) => const SizedBox(width: double.infinity, child: LineBar(PlixType.titleLarge, widthFactor: 0.3));

  @override
  Widget row(int i) => _rowFrame(
        context,
        thumb: _block(px.skeleton, radius: PlixRadius.thumbnail),
        title: LineBar(PlixType.titleMedium, widthFactor: i == 0 ? 0.85 : 0.7),
        facts: const LineBar(PlixType.bodySmall, widthFactor: 0.45),
        avatar: _block(px.skeleton, shape: BoxShape.circle),
        handle: const LineBar(PlixType.labelMedium, widthFactor: 0.3),
      );
}

// ---------------------------------------------------------------- B · Sticker book

/// Drives B: the shelf sticker, then each course sticker in wall order, lands in its die-cut slot. [build] gets the
/// progress of each drop (0 = in the air, 1 = stuck) by slot: −1 is the shelf sticker, 0–4 the tiles.
class _StickerBook extends StatefulWidget {
  const _StickerBook({required this.arts, required this.build});

  final List<String> arts;
  final Widget Function(double Function(int slot) drop) build;

  @override
  State<_StickerBook> createState() => _StickerBookState();
}

class _StickerBookState extends State<_StickerBook> with SingleTickerProviderStateMixin {
  // 6 drops, 140 ms apart, each the 600 ms sticker settle: the wall is filled in about 1.3 s, then it rests.
  static const int _step = 140, _each = 600, _drops = 6;
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: _step * (_drops - 1) + _each));
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
      _ready = true;
      return;
    }
    if (_ready || _c.isAnimating) return;
    // The stickers are read first, so none lands as an empty square.
    final dark = Theme.of(context).brightness == Brightness.dark;
    Future.wait([for (final a in {'books-shelf-sticker', ...widget.arts}) PlixArt.preload(a, dark: dark)])
        .timeout(const Duration(milliseconds: 400), onTimeout: () => const [])
        .whenComplete(() {
      if (!mounted) return;
      setState(() => _ready = true);
      _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _drop(int slot) {
    if (!_ready) return 0;
    final double ms = _c.value * _c.duration!.inMilliseconds - (slot + 1) * _step;
    return (ms / _each).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _c, builder: (context, _) => widget.build(_drop));
}

/// One sticker landing: it comes down from a little above and larger, tilted, and settles flat with the brand's sticker
/// overshoot (motion.sticker-settle). Its shadow tightens as it lands.
Widget _landing(double t, Widget art, {double tilt = -0.12}) {
  if (t <= 0) return const SizedBox.shrink();
  final double s = PlixMotion.stickerSettle.curve.transform(t);
  final double lift = 1 - s;
  return Opacity(
    opacity: const Interval(0, 0.25).transform(t),
    child: Transform.translate(
      offset: Offset(0, -PlixSpace.s5 * lift),
      child: Transform.rotate(angle: tilt * lift, child: Transform.scale(scale: 1 + 0.22 * lift, child: art)),
    ),
  );
}

/// The sticker album's die-cut slot: a dashed outline where the sticker goes.
class _SlotPainter extends CustomPainter {
  const _SlotPainter(this.color, this.radius, this.fade);
  final Color color;
  final double radius;
  final double fade;

  @override
  void paint(Canvas canvas, Size size) {
    if (fade <= 0) return;
    final paint = Paint()
      ..color = color.withValues(alpha: color.a * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(1), Radius.circular(radius)));
    for (final m in path.computeMetrics()) {
      const double dash = 5, gap = 4;
      for (double d = 0; d < m.length; d += dash + gap) {
        canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SlotPainter old) => old.color != color || old.radius != radius || old.fade != fade;
}

class _BookParts implements _Parts {
  _BookParts(this.context, this.drop, this.w) : px = PlixTheme.of(context);
  final BuildContext context;
  final double Function(int) drop;
  final ExploreLoading w;
  final PlixTheme px;

  Widget _slot(double size, double t, Widget art, {double tilt = -0.12}) => CustomPaint(
        // the slot fades as its sticker covers it
        painter: _SlotPainter(px.lineStrong, PlixRadius.tag(size), 1 - const Interval(0.3, 0.8).transform(t)),
        child: _landing(t, art, tilt: tilt),
      );

  /// The words wait for their sticker, then breathe (the DS skeleton pulse) until the content arrives.
  Widget _words(double t, Widget child) => Opacity(opacity: const Interval(0.45, 1).transform(t), child: child);

  static const List<double> _tilts = [-0.14, 0.1, -0.08, 0.12, -0.1];

  @override
  Widget wallLead() {
    final double t = drop(-1);
    return _leadFrame(
      art: _landing(t, const PlixArt('books-shelf-sticker', width: PlixSpace.s14, height: PlixSpace.s10), tilt: 0.1),
      title: _words(t, const _Pulse(LineBar(PlixType.titleLarge, widthFactor: 0.55))),
      sub: _words(t, const _Pulse(LineBar(PlixType.bodySmall, widthFactor: 0.8))),
    );
  }

  @override
  Widget tile(int i, {bool tall = false}) {
    final double t = drop(i);
    final double size = tall ? PlixSpace.s14 + PlixSpace.s10 : PlixSpace.s12;
    return _tileFrame(
      context,
      tall: tall,
      art: _slot(size, t, PlixArt(w.artFor(i)), tilt: _tilts[i]),
      words: _words(
        t,
        Padding(
          padding: EdgeInsetsDirectional.only(end: tall ? 0 : PlixSpace.s11),
          child: _Pulse(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LineBar(_codeStyle(tall), widthFactor: _SkelParts._code[i]),
              LineBar(PlixType.bodySmall, widthFactor: _SkelParts._title[i]),
              const LineBar(PlixType.bodySmall, widthFactor: 0.4),
            ],
          )),
        ),
      ),
    );
  }

  @override
  Widget shelfTitle(String title) => const _Pulse(SizedBox(width: double.infinity, child: LineBar(PlixType.titleLarge, widthFactor: 0.3)));

  @override
  Widget row(int i) => _Pulse(_rowFrame(
        context,
        thumb: _block(px.skeleton, radius: PlixRadius.thumbnail),
        title: LineBar(PlixType.titleMedium, widthFactor: i == 0 ? 0.85 : 0.7),
        facts: const LineBar(PlixType.bodySmall, widthFactor: 0.45),
        avatar: _block(px.skeleton, shape: BoxShape.circle),
        handle: const LineBar(PlixType.labelMedium, widthFactor: 0.3),
      ));
}

/// The DS skeleton's breath (1500 ms, down to 0.55) on a group, so B's words pulse together. Remove animations: still.
class _Pulse extends StatefulWidget {
  const _Pulse(this.child);
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: PlixC.skeletonPulseDuration.round()));
  late final Animation<double> _o =
      Tween<double>(begin: 1, end: PlixC.skeletonPulseMinOpacity).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _o, child: widget.child);
}

// ---------------------------------------------------------------- C · Content first

class _FirstParts implements _Parts {
  _FirstParts(this.context, this.w) : px = PlixTheme.of(context);
  final BuildContext context;
  final ExploreLoading w;
  final PlixTheme px;

  /// Placeholders here are quiet: still, and a step lighter than the skeleton, because the real words around them
  /// carry the screen.
  Color get _quiet => Color.lerp(px.skeleton, px.surfaceContainerLow, 0.35)!;

  /// The count's line: a tiny glide where "12 resources" will be.
  Widget _counting() => SizedBox(
        height: lineHeightOf(PlixType.bodySmall),
        child: const Align(alignment: AlignmentDirectional.centerStart, child: InlineGlide(width: PlixSpace.s12)),
      );

  @override
  Widget wallLead() => _leadFrame(
        art: const PlixArt('books-shelf-sticker', width: PlixSpace.s14, height: PlixSpace.s10),
        title: Text(w.wallTitle, style: PlixType.titleLarge.copyWith(color: px.ink)),
        sub: Text(w.wallSub, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
      );

  @override
  Widget tile(int i, {bool tall = false}) {
    final g = w.guess;
    final CourseClusterItem? known = g != null && i < g.length ? g[i] : null;
    final sub = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    final pad = EdgeInsetsDirectional.only(end: tall ? 0 : PlixSpace.s11);
    return _tileFrame(
      context,
      tall: tall,
      art: PlixArt(w.artFor(i)),
      words: Padding(
        padding: pad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (known != null) ...[
              Text(known.code, style: _codeStyle(tall).copyWith(color: px.ink, fontFeatures: PlixType.tabular), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(known.title, style: sub, maxLines: 2, overflow: TextOverflow.ellipsis),
            ] else ...[
              LineBar(_codeStyle(tall), widthFactor: _SkelParts._code[i], color: _quiet),
              LineBar(PlixType.bodySmall, widthFactor: _SkelParts._title[i], color: _quiet),
            ],
            _counting(),
          ],
        ),
      ),
    );
  }

  @override
  Widget shelfTitle(String title) => Text(title, style: PlixType.titleLarge.copyWith(color: px.ink));

  @override
  Widget row(int i) => _rowFrame(
        context,
        thumb: _block(_quiet, radius: PlixRadius.thumbnail),
        title: LineBar(PlixType.titleMedium, widthFactor: i == 0 ? 0.85 : 0.7, color: _quiet),
        facts: SizedBox(
          height: lineHeightOf(PlixType.bodySmall),
          child: i == 0 ? const Align(alignment: AlignmentDirectional.centerStart, child: InlineGlide(width: PlixSpace.s12)) : null,
        ),
        avatar: _block(_quiet, shape: BoxShape.circle),
        handle: LineBar(PlixType.labelMedium, widthFactor: 0.3, color: _quiet),
      );
}

// ---------------------------------------------------------------- the wall as it was last time (C)

/// The first five courses of the wall last loaded on this phone, per school, course and level: codes, names and
/// stickers only (counts and notes are always fetched fresh). Lets C show the wall before the network answers.
abstract final class ExploreWallMemory {
  static const String _prefix = 'explore_wall_v1|';
  static final Map<String, List<CourseClusterItem>> _mem = {};

  static String keyOf(String institutionId, String departmentId, String department, String level) =>
      '$institutionId|$departmentId|${department.trim().toLowerCase()}|${level.trim().toLowerCase()}';

  static Future<List<CourseClusterItem>?> read(String key) async {
    final hit = _mem[key];
    if (hit != null) return hit;
    try {
      final raw = (await SharedPreferences.getInstance()).getString('$_prefix$key');
      if (raw == null) return null;
      final list = [
        for (final m in (jsonDecode(raw) as List).cast<Map<String, dynamic>>())
          CourseClusterItem(
            code: m['c'] as String? ?? '',
            title: m['t'] as String? ?? '',
            resourcesCount: 0,
            stickerAsset: m['s'] as String? ?? '',
            resources: const [],
          ),
      ].where((c) => c.code.isNotEmpty).toList();
      return list.isEmpty ? null : _mem[key] = list;
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String key, List<CourseClusterItem> wall) async {
    final five = wall.take(5).toList();
    if (five.isEmpty) return;
    _mem[key] = five;
    try {
      await (await SharedPreferences.getInstance())
          .setString('$_prefix$key', jsonEncode([for (final c in five) {'c': c.code, 't': c.title, 's': c.stickerAsset}]));
    } catch (_) {}
  }
}
