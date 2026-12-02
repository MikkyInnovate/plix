import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../data/models/models.dart';
import '../../../router/sheet_page.dart';
import '../../../ui/plix_art.dart';
import '../../../ui/plix_state.dart';
import 'document_page_image.dart';

/// Book colour and sticker by subject (Mikky's pick, library-shelf B): all your maths is coral. Sticker palette only,
/// never Iris. A subject without its own row keeps one colour, worked out from its code.
class BookLook {
  const BookLook(this.color, this.art);

  final PlixTagColor color;

  /// Under assets/images/illustrations.
  final String art;

  static const _known = {
    'MTH': 'coral',
    'CHM': 'teal',
    'PHY': 'butter',
    'GST': 'cocoa',
    'BIO': 'aqua',
    'CSC': 'sky',
    'ECO': 'sand',
    'STA': 'apricot',
  };
  static const _rest = ['coral', 'teal', 'butter', 'cocoa', 'aqua', 'sky', 'sand', 'apricot', 'night'];

  factory BookLook.of(String codeOrTitle) {
    final m = RegExp(r'^[A-Za-z]{2,4}(?=\s*\d|$)').firstMatch(codeOrTitle.trim());
    final prefix = (m?.group(0) ?? codeOrTitle.trim()).toUpperCase();
    final id = _known[prefix] ?? _rest[prefix.codeUnits.fold(0, (a, c) => (a * 31 + c) & 0xffff) % _rest.length];
    final sticker = PlixCatalogueCourse.stickerFor(codeOrTitle);
    final i = sticker.indexOf('illustrations/');
    return BookLook(PlixTagColors.byId(id), sticker.substring(i + 'illustrations/'.length, sticker.length - 4));
  }
}

/// One book on a shelf.
class ShelfBook {
  const ShelfBook({
    required this.id,
    required this.title,
    required this.label,
    required this.pages,
    required this.look,
    required this.onOpen,
    this.sub,
    this.flag,
    this.isNew = false,
    this.gone = false,
    this.talk,
    this.meta,
    this.who,
    this.note,
    this.lines = const [],
    this.actions = const [],
    this.pagePath,
    this.search = '',
    this.peek,
  });

  final String id;

  /// The full name, in the hold sheet and for TalkBack.
  final String title;

  /// What fits on the cover: the course code, or two words of the title.
  final String label;
  final int pages;
  final BookLook look;
  final VoidCallback onOpen;

  /// Under the label; the page count when null.
  final String? sub;

  /// The small mark: alert, clock, globe, download.
  final IconData? flag;
  final bool isNew;

  /// No longer available: grey, nothing to open.
  final bool gone;

  /// A control under the book, below the ledge (S15's bin, S16's sender).
  final Widget? talk;

  final String? meta;
  final Widget? who;
  final String? note;
  final List<Widget> lines;

  /// Besides Open.
  final List<(String, VoidCallback)> actions;

  /// The document whose first page the cover opens to.
  final String? pagePath;
  final String search;

  /// Its own hold sheet in place of the plain one (Bookmarks and Downloads: showResourceSheet).
  final VoidCallback? peek;

  String get pagesWord => PlixFormat.countNoun(pages, 'page', 'pages');

  static String labelFor(String title, {String courseCode = '', bool pastQuestions = false}) {
    String code = courseCode.trim().toUpperCase();
    if (code.isEmpty) {
      final m = RegExp(r'\b([A-Z]{2,4}\s*\d{2,4}[A-Z]?)\b', caseSensitive: false).firstMatch(title);
      code = m == null ? '' : m.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    }
    if (code.isNotEmpty) return pastQuestions ? '$code past Qs' : code;
    return title.trim().split(RegExp(r'\s+')).take(2).join(' ');
  }
}

/// A folder: a grey box file.
class ShelfBox {
  const ShelfBox({required this.name, required this.count, required this.onOpen});
  final String name;
  final int count;
  final VoidCallback onOpen;
}

/// Books on flat pale ledges, B · Covers (Mikky n064): face-out covers with the subject's sticker and a page edge as thick
/// as the notes; nine pages or fewer stand as a spine. Tap plays the pull, hold (or long-press) shows the full name.
class BookshelfView extends StatefulWidget {
  const BookshelfView({super.key, this.documents = const [], this.onOpenDocument, this.books, this.boxes = const [], this.label = 'Your documents'});

  /// The short form: plain documents and one tap handler.
  final List<PlixDocument> documents;
  final void Function(PlixDocument doc)? onOpenDocument;

  final List<ShelfBook>? books;
  final List<ShelfBox> boxes;
  final String label;

  static const double bookHeight = PlixSpace.s14 * 2;
  static const int thin = 9;

  static double bookWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= 430 ? PlixSpace.s14 + PlixSpace.s6 : (w >= 390 ? PlixSpace.s14 + PlixSpace.s4 : PlixSpace.s14);
  }

  static double spineWidth(int pages) => math.min(PlixSpace.s8 + pages * 1.2, PlixSpace.s8 * 4).roundToDouble();
  static double edgeWidth(int pages) => math.min(PlixSpace.s2 + pages * 0.4, PlixSpace.s9).roundToDouble();

  @override
  State<BookshelfView> createState() => BookshelfViewState();
}

class BookshelfViewState extends State<BookshelfView> {
  final Map<String, GlobalKey> _keys = {};
  OverlayEntry? _pull;
  String? _pulled;

  List<ShelfBook> get _books =>
      widget.books ??
      [
        for (final d in widget.documents)
          ShelfBook(
            id: d.id,
            title: d.title,
            label: ShelfBook.labelFor(d.title, courseCode: d.courseCode),
            pages: d.pages,
            look: BookLook.of(ShelfBook.labelFor(d.title, courseCode: d.courseCode)),
            onOpen: () => widget.onOpenDocument?.call(d),
          ),
      ];

  @override
  void dispose() {
    _pull?.remove();
    super.dispose();
  }

  void _open(ShelfBook b) {
    if (b.gone) return _peek(b);
    if (_pull != null) return;
    final box = _keys[b.id]?.currentContext?.findRenderObject() as RenderBox?;
    final stage = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (MediaQuery.disableAnimationsOf(context) || box == null || stage == null) return b.onOpen();
    final rect = box.localToGlobal(Offset.zero, ancestor: stage) & box.size;
    setState(() => _pulled = b.id);
    void done() {
      _pull?.remove();
      _pull = null;
      if (mounted) setState(() => _pulled = null);
    }

    _pull = OverlayEntry(
      builder: (_) => _BookPull(book: b, from: rect, stage: stage.size, onFire: b.onOpen, onDone: done),
    );
    Overlay.of(context).insert(_pull!);
  }

  void _peek(ShelfBook b) {
    if (b.peek != null && !b.gone) return b.peek!();
    final px = PlixTheme.of(context);
    showPlixSheet<void>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!b.gone) ...[
                PlixArt(b.look.art, cover: true, width: PlixSpace.s12, height: PlixSpace.s12),
                const SizedBox(width: PlixSpace.s5),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.title, style: PlixType.headlineSmall.copyWith(color: px.ink)),
                    const SizedBox(height: PlixSpace.s2),
                    Text(
                      b.gone ? 'No longer available' : (b.meta ?? b.pagesWord),
                      style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (b.who != null) Padding(padding: const EdgeInsets.only(top: PlixSpace.s4), child: b.who),
          if (b.note != null && b.note!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: PlixSpace.s3),
              child: Text(b.note!, style: PlixType.bodyLarge.copyWith(color: px.ink)),
            ),
          if (b.lines.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: PlixSpace.s4),
              child: Wrap(spacing: PlixSpace.s5, runSpacing: PlixSpace.s2, children: b.lines),
            ),
          const SizedBox(height: PlixSpace.s7),
          Wrap(
            spacing: PlixSpace.s4,
            runSpacing: PlixSpace.s4,
            children: [
              if (!b.gone)
                PlixQuietButton(
                  dark: true,
                  label: 'Open',
                  onTap: () {
                    Navigator.pop(ctx);
                    b.onOpen();
                  },
                ),
              for (final (label, run) in b.actions)
                PlixQuietButton(
                  label: label,
                  color: px.surfaceContainer,
                  onTap: () {
                    Navigator.pop(ctx);
                    run();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final books = _books;
    if (books.isEmpty && widget.boxes.isEmpty) return const SizedBox.shrink();
    final double coverW = BookshelfView.bookWidth(context);
    double widthOf(ShelfBook b) {
      if (b.pages <= BookshelfView.thin && !b.gone) {
        final w = BookshelfView.spineWidth(b.pages);
        return b.talk != null ? math.max(w, PlixSpace.touchTarget) : w;
      }
      return coverW + BookshelfView.edgeWidth(b.pages) + PlixSpace.s1;
    }

    final items = <(double, Widget, Widget?)>[
      for (final b in books) (widthOf(b), _book(b), b.talk),
      for (final f in widget.boxes) (PlixSpace.s10, _Box(f), null),
    ];

    return Semantics(
      label: widget.label,
      container: true,
      explicitChildNodes: true,
      child: LayoutBuilder(builder: (context, box) {
        const double gap = PlixSpace.s5;
        final double room = box.maxWidth - PlixSpace.insetScreen * 2;
        final rows = <List<(double, Widget, Widget?)>>[];
        double used = 0;
        for (final it in items) {
          if (rows.isEmpty || used + gap + it.$1 > room) {
            rows.add([it]);
            used = it.$1;
          } else {
            rows.last.add(it);
            used += gap + it.$1;
          }
        }
        final bool talks = items.any((i) => i.$3 != null);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: PlixSpace.s6),
            for (final (i, row) in rows.indexed) ...[
              if (i > 0) const SizedBox(height: PlixSpace.s7),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: PlixSpace.insetScreen),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (j, it) in row.indexed) ...[
                      if (j > 0) const SizedBox(width: gap),
                      SizedBox(width: it.$1, child: Center(child: it.$2)),
                    ],
                    // A bookend after the last book, when there's room for one.
                    if (i == rows.length - 1 && room - row.fold<double>(0, (a, e) => a + e.$1 + gap) > PlixSpace.s9) ...[
                      const SizedBox(width: PlixSpace.s3),
                      const _Bookend(),
                    ],
                  ],
                ),
              ),
              // The ledge runs to the screen edge, one unbroken shelf.
              Container(
                height: PlixSpace.s5,
                margin: const EdgeInsetsDirectional.only(start: PlixSpace.insetScreen - PlixSpace.s5),
                decoration: BoxDecoration(color: px.surfaceContainer, borderRadius: BorderRadius.circular(PlixSpace.s1)),
              ),
              if (talks)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: PlixSpace.insetScreen),
                  child: SizedBox(
                    height: PlixSpace.touchTarget,
                    child: Row(
                      children: [
                        for (final (j, it) in row.indexed) ...[
                          if (j > 0) const SizedBox(width: gap),
                          SizedBox(width: it.$1, child: Center(child: it.$3)),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ],
        );
      }),
    );
  }

  Widget _book(ShelfBook b) {
    final spine = b.pages <= BookshelfView.thin && !b.gone;
    return Semantics(
      button: true,
      label: '${b.title}, ${b.gone ? 'No longer available' : b.meta ?? b.pagesWord}',
      excludeSemantics: true,
      onTap: () => _open(b),
      onLongPress: () => _peek(b),
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _open(b);
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(b),
          onLongPress: () => _peek(b),
          onSecondaryTap: () => _peek(b),
          child: Visibility.maintain(
            visible: _pulled != b.id,
            child: KeyedSubtree(
              key: _keys.putIfAbsent(b.id, GlobalKey.new),
              child: spine ? _Spine(b) : _Cover(b, faceWidth: BookshelfView.bookWidth(context)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cover: the colour face, then the page block (paper in both themes), then the back board.
class _Cover extends StatelessWidget {
  const _Cover(this.b, {this.faceWidth, this.height = BookshelfView.bookHeight});

  final ShelfBook b;
  final double? faceWidth;
  final double height;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final Color bg = b.gone ? px.surfaceContainer : b.look.color.bg;
    final Color on = b.gone ? px.inkMuted : b.look.color.on;
    final double edge = BookshelfView.edgeWidth(b.pages);
    final face = Container(
      width: faceWidth,
      padding: const EdgeInsets.all(PlixSpace.s4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(PlixSpace.s2)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // big text takes its room from the art, never the other way
              Flexible(
                child: b.gone
                    ? const SizedBox(width: PlixSpace.s13, height: PlixSpace.s13)
                    : PlixArt(b.look.art, cover: true, width: PlixSpace.s13, height: PlixSpace.s13),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: on)),
                  const SizedBox(height: PlixSpace.s1),
                  Text(b.sub ?? b.pagesWord, maxLines: 2, style: PlixType.labelMedium.copyWith(color: on, fontFeatures: PlixType.tabular)),
                ],
              ),
            ],
          ),
          if (b.flag != null) Positioned(top: -PlixSpace.s1, right: -PlixSpace.s1, child: Icon(b.flag, size: PlixIcon.md, color: on)),
          if (b.isNew)
            Positioned(
              top: -PlixSpace.s1,
              right: -PlixSpace.s1,
              child: Container(width: PlixSpace.s4, height: PlixSpace.s4, decoration: BoxDecoration(color: on, shape: BoxShape.circle)),
            ),
        ],
      ),
    );
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (faceWidth == null) Expanded(child: face) else face,
          Container(
            width: edge,
            margin: const EdgeInsets.symmetric(vertical: PlixSpace.s2),
            color: PlixPalette.grey200,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < math.max(1, edge ~/ 4); i++) Container(width: PlixSpace.s1, color: PlixPalette.grey0),
              ],
            ),
          ),
          Container(
            width: PlixSpace.s1,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: const BorderRadius.horizontal(right: Radius.circular(PlixSpace.s1)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Spine: notes too thin to face out.
class _Spine extends StatelessWidget {
  const _Spine(this.b);

  final ShelfBook b;

  @override
  Widget build(BuildContext context) {
    final on = b.look.color.on;
    return Container(
      width: BookshelfView.spineWidth(b.pages),
      height: BookshelfView.bookHeight,
      padding: const EdgeInsets.only(top: PlixSpace.s4, bottom: PlixSpace.s3),
      decoration: BoxDecoration(color: b.look.color.bg, borderRadius: BorderRadius.circular(PlixSpace.s1)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            children: [
              if (b.flag != null) ...[Icon(b.flag, size: PlixIcon.md, color: on), const SizedBox(height: PlixSpace.s3)],
              Expanded(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(b.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.titleSmall.copyWith(color: on)),
                  ),
                ),
              ),
              const SizedBox(height: PlixSpace.s3),
              Text('${b.pages}', style: PlixType.labelMedium.copyWith(color: on, fontFeatures: PlixType.tabular)),
            ],
          ),
          if (b.isNew && b.flag == null)
            Positioned(
              top: 0,
              right: PlixSpace.s2,
              child: Container(width: PlixSpace.s4, height: PlixSpace.s4, decoration: BoxDecoration(color: on, shape: BoxShape.circle)),
            ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box(this.f);

  final ShelfBox f;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      button: true,
      label: '${f.name}, ${PlixFormat.countNoun(f.count, 'document', 'documents')}',
      excludeSemantics: true,
      onTap: f.onOpen,
      child: GestureDetector(
        onTap: f.onOpen,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: PlixSpace.s10,
          height: BookshelfView.bookHeight,
          padding: const EdgeInsets.symmetric(vertical: PlixSpace.s3),
          decoration: BoxDecoration(color: px.surfaceContainerHigh, borderRadius: BorderRadius.circular(PlixSpace.s1)),
          child: Column(
            children: [
              Container(width: PlixSpace.s7, height: PlixSpace.s7, decoration: BoxDecoration(color: px.background, shape: BoxShape.circle)),
              const SizedBox(height: PlixSpace.s3),
              Expanded(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.titleSmall.copyWith(color: px.ink)),
                  ),
                ),
              ),
              const SizedBox(height: PlixSpace.s3),
              Text('${f.count}', style: PlixType.labelMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bookend extends StatelessWidget {
  const _Bookend({this.flip = false});

  final bool flip;

  @override
  Widget build(BuildContext context) {
    final c = PlixTheme.of(context).lineStrong;
    const r = Radius.circular(PlixSpace.s1);
    return SizedBox(
      width: PlixSpace.s7,
      height: PlixSpace.s13,
      child: Stack(
        children: [
          Positioned(
            left: flip ? null : 0,
            right: flip ? 0 : null,
            top: 0,
            bottom: 0,
            width: PlixSpace.s3,
            child: DecoratedBox(decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.vertical(top: r))),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: PlixSpace.s3,
            child: DecoratedBox(
              decoration: BoxDecoration(color: c, borderRadius: flip ? const BorderRadius.only(topLeft: r) : const BorderRadius.only(topRight: r)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A shelf waiting for its first book.
class ShelfEmpty extends StatelessWidget {
  const ShelfEmpty({super.key, required this.art, required this.headline, this.body, this.actions = const []});

  final String art;
  final String headline;
  final String? body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    const double w = PlixSpace.s14 * 3 - PlixSpace.s8;
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s8, PlixSpace.insetScreen, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const _Bookend(),
              const SizedBox(width: PlixSpace.s7),
              Flexible(child: PlixArt(art, cover: true, width: w, height: w * 0.7)),
              const SizedBox(width: PlixSpace.s7),
              const _Bookend(flip: true),
            ],
          ),
          Container(
            height: PlixSpace.s5,
            decoration: BoxDecoration(color: px.surfaceContainer, borderRadius: BorderRadius.circular(PlixSpace.s1)),
          ),
          const SizedBox(height: PlixSpace.s7),
          Semantics(
            header: true,
            child: Text(headline, textAlign: TextAlign.center, style: PlixType.titleLarge.copyWith(color: px.ink)),
          ),
          if (body != null) ...[
            const SizedBox(height: PlixSpace.s2),
            Text(body!, textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: PlixSpace.s7),
            Wrap(spacing: PlixSpace.s4, runSpacing: PlixSpace.s4, alignment: WrapAlignment.center, children: actions),
          ],
        ],
      ),
    );
  }
}

/// The pull: two springs drive one stand-in book, pull-and-turn then open, so a tap mid-flight retargets from where it is.
/// It opens the document once the page is half out; the book goes back on the shelf once the document covers it.
class _BookPull extends StatefulWidget {
  const _BookPull({required this.book, required this.from, required this.stage, required this.onFire, required this.onDone});

  final ShelfBook book;
  final Rect from;
  final Size stage;
  final VoidCallback onFire;
  final VoidCallback onDone;

  @override
  State<_BookPull> createState() => _BookPullState();
}

class _BookPullState extends State<_BookPull> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _x = 0, _vx = 0, _y = 0, _vy = 0;
  int _dir = 1;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  static double _seg(double x, double a, double b) => ((x - a) / (b - a)).clamp(0.0, 1.0);
  static double _ss(double t) => t * t * (3 - 2 * t);
  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  void _tick(Duration now) {
    final double dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.034);
    _last = now;
    final double tx = _dir > 0 ? 1 : (_y < 0.22 ? 0 : 1);
    final double ty = _dir > 0 ? (_x > 0.82 ? 1 : 0) : 0;
    const sx = PlixMotion.navLensTrail, sy = PlixMotion.navScanFall;
    final int n = math.max(1, (dt * 240).ceil());
    final double h = dt / n;
    for (var i = 0; i < n; i++) {
      _vx += (-sx.stiffness * (_x - tx) - sx.damping * _vx) * h;
      _x += _vx * h;
      _vy += (-sy.stiffness * (_y - ty) - sy.damping * _vy) * h;
      _y += _vy * h;
    }
    setState(() {});
    if (!_fired && _dir > 0 && _y > 0.5) {
      _fired = true;
      widget.onFire();
      // The document's slide covers the shelf (400 ms); then the book goes back quietly.
      Future<void>.delayed(PlixDurations.long + const Duration(milliseconds: 50), () {
        if (mounted) widget.onDone();
      });
    }
    if (_dir < 0 && _x < 0.004 && _y < 0.004 && _vx.abs() < 0.05) {
      _ticker.stop();
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.book;
    final from = widget.from, stage = widget.stage;
    final bool cover = b.pages > BookshelfView.thin;
    final double height = from.height;
    final double coverW = cover ? from.width : (height * 0.72).roundToDouble();
    final double s1 = math.min(200 / coverW, stage.height * 0.5 / height);
    final double go = _ss(_seg(_x, 0.22, 1));
    final double lift = math.sin(_seg(_x, 0, 0.7) * math.pi) * PlixSpace.s8;
    final double endX = (stage.width - coverW * s1) / 2, endY = stage.height * 0.42 - height * s1 / 2;
    final double turn = cover ? 0 : (1 - _ss(_seg(_x, 0.25, 0.9))) * math.pi / 2;
    final double open = -118 / 180 * math.pi * _ss(_seg(_y, 0, 0.75));
    final double ex = _ss(_seg(_y, 0.3, 1));
    final page = Rect.lerp(
      Rect.fromLTWH((stage.width - coverW * s1) / 2, endY, coverW * s1, height * s1),
      Offset.zero & stage,
      ex,
    )!;
    final double scale = _lerp(1, s1, go);
    Matrix4 hinge(double angle) => Matrix4.identity()
      ..setEntry(3, 2, 1 / (PlixSpace.s14 * 12))
      ..rotateY(angle);

    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Tap again before it opens and the book goes back.
        onTap: () {
          if (!_fired) setState(() => _dir = -_dir);
        },
        child: ExcludeSemantics(
          child: Stack(
            children: [
              if (_y > 0.02)
                Positioned.fromRect(
                  rect: page,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_lerp(PlixRadius.thumbnail, 0, ex)),
                    child: ColoredBox(
                      color: PlixPalette.grey0,
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: stage.width,
                        maxWidth: stage.width,
                        minHeight: stage.height,
                        maxHeight: stage.height,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(stage.width * 0.04, PlixSpace.s13, stage.width * 0.04, 0),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: AspectRatio(aspectRatio: 1 / PlixC.cardThumbnailRatio, child: DocumentPageImage(docId: b.pagePath, page: 0)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: _lerp(from.left, endX, go),
                top: _lerp(from.top, endY, go) - lift,
                width: coverW * scale,
                height: height * scale,
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: SizedBox(
                    width: coverW,
                    height: height,
                    child: Transform(
                      transform: hinge(cover ? open : turn + open),
                      child: turn > math.pi / 4
                          ? Align(alignment: Alignment.centerLeft, child: _Spine(b))
                          : _Cover(b, faceWidth: coverW - BookshelfView.edgeWidth(b.pages) - PlixSpace.s1, height: height),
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
