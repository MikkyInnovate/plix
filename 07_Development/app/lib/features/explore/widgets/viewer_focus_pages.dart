import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../ui/plix_app_theme.dart';
import 'viewer_jump_sheet.dart';
import 'viewer_page_strip.dart';

/// Builds one page for [ViewerFocusPages]. [renderBoost] is how far the reader has zoomed into it (1 = fitted), so a
/// real renderer can draw it sharper; a stub can ignore it.
typedef ViewerFocusPageBuilder = Widget Function(BuildContext context, int pageNumber, double renderBoost);

/// S33 full screen, "focus on one page" (Mikky, 2026-12-01): one page fills the screen on a near-black ground, swipe
/// left and right between pages (snapping), pinch or double-tap to zoom inside a page, a selection tick on each page
/// change. Along the bottom, the page strip (ViewerPageStrip, Mikky's pick "A · Thumbnail scrubber"): drag along it to
/// scrub, the big page jumping with the finger. The strip shows on arrival and after a swipe, and fades after 2.5 s.
/// A single tap: with the strip hidden, brings it back; with it showing, calls [onTap] (leave full screen). Taps that
/// are half of a double-tap never count. Always dark, whatever the app theme, so the page is the only bright thing.
/// With [onJump], tapping the strip's "5 / 19" asks for a page (the jump sheet) and goes straight there.
class ViewerFocusPages extends StatefulWidget {
  const ViewerFocusPages({
    super.key,
    required this.pageCount,
    required this.pageBuilder,
    this.initialPage = 1,
    this.onPage,
    this.onTap,
    this.onJump,
    this.title,
    this.thumbBuilder,
    this.pageAspect = 1 / 1.414,
  });

  final int pageCount;
  final ViewerFocusPageBuilder pageBuilder;

  /// From 1.
  final int initialPage;
  final void Function(int page, int total)? onPage;
  final VoidCallback? onTap;

  /// Given the current page, the page to go to (null: stay).
  final Future<int?> Function(int current)? onJump;
  final String? title;

  /// The strip's small pages (low DPI). Null: plain paper.
  final ViewerStripThumb? thumbBuilder;

  /// Width over height of a page, for the strip's thumbs.
  final double pageAspect;

  /// How long the strip stays after the last touch.
  static const Duration chromeHold = Duration(milliseconds: 2500);

  /// Double-tap zoom.
  static const double doubleTapScale = 2;
  static const double maxScale = 4;

  @override
  State<ViewerFocusPages> createState() => _ViewerFocusPagesState();
}

class _ViewerFocusPagesState extends State<ViewerFocusPages> {
  late final PageController _controller;
  late int _page;

  /// While the current page is zoomed, the pager stops swiping so a pan moves around the page instead.
  bool _zoomed = false;

  /// The strip is showing.
  bool _chrome = true;

  /// A finger is on the strip: it stays, and the pages dim a little under it.
  bool _scrubbing = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage.clamp(1, math.max(1, widget.pageCount));
    _controller = PageController(initialPage: _page - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.pageCount > 0) widget.onPage?.call(_page, widget.pageCount);
    });
    _arm();
  }

  @override
  void dispose() {
    _hide?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// (Re)starts the strip's 2.5 s. With a screen reader on, the strip never hides.
  void _arm() {
    _hide?.cancel();
    _hide = Timer(ViewerFocusPages.chromeHold, () {
      if (!mounted || _scrubbing || MediaQuery.accessibleNavigationOf(context)) return;
      setState(() => _chrome = false);
    });
  }

  void _show() {
    if (!_chrome) setState(() => _chrome = true);
    _arm();
  }

  void _tapped() {
    if (!_chrome) return _show();
    final onTap = widget.onTap;
    if (onTap != null) return onTap();
    _hide?.cancel();
    setState(() => _chrome = false);
  }

  void _scrubTo(int n) {
    if (!_controller.hasClients || n == _page) return;
    // a jump, not a long animated scroll; onPageChanged ticks once per page change
    _controller.jumpToPage((n - 1).clamp(0, widget.pageCount - 1));
  }

  Future<void> _jump() async {
    final onJump = widget.onJump;
    if (onJump == null) return;
    final n = await onJump(_page);
    if (n == null || !mounted || n == _page || !_controller.hasClients) return;
    // one tick for the jump (from onPageChanged), not one per page passed
    _controller.jumpToPage((n - 1).clamp(0, widget.pageCount - 1));
  }

  void _changed(int index) {
    setState(() {
      _page = index + 1;
      _zoomed = false;
      _chrome = true;
    });
    if (!_scrubbing) _arm();
    plixHaptic(PlixHaptic.tick);
    widget.onPage?.call(_page, widget.pageCount);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: plixAppTheme(Brightness.dark),
      child: Builder(builder: (context) {
        final px = PlixTheme.of(context);
        final pad = MediaQuery.viewPaddingOf(context);
        final reduce = MediaQuery.disableAnimationsOf(context);
        // HTML: the bar's bottom 30 up on a 34 home-indicator phone; 12 where there's no inset
        final bottom = pad.bottom > 0 ? math.max(PlixSpace.s5, pad.bottom - PlixSpace.s2) : PlixSpace.s5;
        return ColoredBox(
          color: px.background,
          child: Stack(
            children: [
              Positioned.fill(
                child: PageView.builder(
                  controller: _controller,
                  physics: _zoomed ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
                  itemCount: widget.pageCount,
                  onPageChanged: _changed,
                  itemBuilder: (context, index) => _FocusPage(
                    key: ValueKey(index),
                    pageNumber: index + 1,
                    pageCount: widget.pageCount,
                    builder: widget.pageBuilder,
                    onTap: _tapped,
                    onZoomed: (z) {
                      if (index + 1 == _page && z != _zoomed) setState(() => _zoomed = z);
                    },
                  ),
                ),
              ),
              // the pages dim a little while scrubbing (HTML .dim at .6 of .42)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _scrubbing ? 1 : 0,
                    duration: reduce ? Duration.zero : PlixDurations.medium,
                    curve: PlixEasing.standard,
                    child: const ColoredBox(color: Color(0x40000000)),
                  ),
                ),
              ),
              if (widget.pageCount > 0)
                Positioned(
                  left: PlixSpace.s5 + pad.left,
                  right: PlixSpace.s5 + pad.right,
                  bottom: bottom,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: ViewerPageStrip.maxWidth),
                      child: IgnorePointer(
                        ignoring: !_chrome,
                        child: AnimatedOpacity(
                          opacity: _chrome ? 1 : 0,
                          duration: reduce ? Duration.zero : const Duration(milliseconds: 320),
                          curve: PlixEasing.standard,
                          child: AnimatedSlide(
                            offset: _chrome ? Offset.zero : const Offset(0, 12 / ViewerPageStrip.height),
                            duration: reduce ? Duration.zero : const Duration(milliseconds: 420),
                            curve: PlixEasing.emphasizedDecelerate,
                            child: ViewerPageStrip(
                              current: _page,
                              total: widget.pageCount,
                              thumb: widget.thumbBuilder,
                              pageAspect: widget.pageAspect,
                              onScrub: _scrubTo,
                              onScrubStart: () {
                                _hide?.cancel();
                                setState(() {
                                  _scrubbing = true;
                                  _chrome = true;
                                });
                              },
                              onScrubEnd: () {
                                setState(() => _scrubbing = false);
                                _arm();
                              },
                              onLabelTap: widget.onJump != null && widget.pageCount > 1
                                  ? () {
                                      _hide?.cancel();
                                      _jump().whenComplete(() {
                                        if (mounted) _show();
                                      });
                                    }
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _FocusPage extends StatefulWidget {
  const _FocusPage({
    super.key,
    required this.pageNumber,
    required this.pageCount,
    required this.builder,
    required this.onZoomed,
    this.onTap,
  });

  final int pageNumber;
  final int pageCount;
  final ViewerFocusPageBuilder builder;
  final ValueChanged<bool> onZoomed;
  final VoidCallback? onTap;

  @override
  State<_FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<_FocusPage> with SingleTickerProviderStateMixin {
  final _transform = TransformationController();
  late final AnimationController _zoom = AnimationController(vsync: this);
  Animation<Matrix4>? _zoomTween;
  Offset _doubleTapAt = Offset.zero;

  /// The scale the page is drawn at; only raised when a zoom settles, so pinching doesn't re-render every frame.
  double _boost = 1;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      final t = _zoomTween;
      if (t != null) _transform.value = t.value;
    });
    _zoom.addStatusListener((s) {
      if (s == AnimationStatus.completed) _settled();
    });
  }

  @override
  void dispose() {
    _zoom.dispose();
    _transform.dispose();
    super.dispose();
  }

  double get _scale => _transform.value.getMaxScaleOnAxis();

  void _settled() {
    final s = _scale;
    widget.onZoomed(s > 1.01);
    // Steps of a half, so small pinch wobbles don't re-render the page.
    final boost = (s.clamp(1.0, 3.0) * 2).round() / 2;
    if (boost != _boost) setState(() => _boost = boost);
  }

  void _doubleTap() {
    final Matrix4 to;
    if (_scale > 1.01) {
      to = Matrix4.identity();
    } else {
      const s = ViewerFocusPages.doubleTapScale;
      final p = _doubleTapAt;
      to = Matrix4.identity()
        ..translateByDouble(-p.dx * (s - 1), -p.dy * (s - 1), 0, 1)
        ..scaleByDouble(s, s, 1, 1);
    }
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    if (reduce) {
      _transform.value = to;
      _settled();
      return;
    }
    _zoomTween = Matrix4Tween(begin: _transform.value, end: to).animate(CurvedAnimation(parent: _zoom, curve: motion.curve));
    _zoom
      ..duration = motion.duration
      ..forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page ${widget.pageNumber} of ${widget.pageCount}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
        onDoubleTap: _doubleTap,
        child: InteractiveViewer(
          transformationController: _transform,
          minScale: 1,
          maxScale: ViewerFocusPages.maxScale,
          onInteractionStart: (_) => _zoom.stop(),
          onInteractionEnd: (_) => _settled(),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(PlixSpace.s2),
              child: Center(child: widget.builder(context, widget.pageNumber, _boost)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The PDF in focus mode: opens [path] through pdfrx (sharing the document the scrolling view already has open, since
/// pdfrx keys documents by path) and hands each page to [ViewerFocusPages].
class ViewerPdfFocus extends StatelessWidget {
  const ViewerPdfFocus({
    super.key,
    required this.path,
    required this.title,
    this.initialPage = 1,
    this.lastRead,
    this.onPage,
    this.onJumped,
    this.onTap,
  });

  final String path;
  final String title;
  final int initialPage;
  final int? lastRead;
  final void Function(int page, int total)? onPage;
  final void Function(int from, int to)? onJumped;
  final VoidCallback? onTap;

  /// Longest side of a page image, in pixels, however far it's zoomed (memory).
  static const double _maxRenderSide = 4096;

  /// The strip's thumbs: ~200 px tall at most for an A4 page; with at most ~27 thumbs on a phone, ~3 MB in all.
  static const double _stripDpi = 24;

  @override
  Widget build(BuildContext context) {
    return PdfDocumentViewBuilder.file(
      path,
      loadingBuilder: (context) => ColoredBox(color: PlixTheme.dark.background),
      errorBuilder: (context, error, _) => ColoredBox(color: PlixTheme.dark.background),
      builder: (context, document) {
        if (document == null) return ColoredBox(color: PlixTheme.dark.background);
        return Semantics(
          label: title,
          child: ViewerFocusPages(
            pageCount: document.pages.length,
            initialPage: initialPage,
            onPage: onPage,
            onTap: onTap,
            onJump: (current) async {
              final n = await showViewerJumpSheet(
                context,
                current: current,
                total: document.pages.length,
                pdfPath: path,
                lastRead: lastRead,
              );
              if (n != null && n != current) onJumped?.call(current, n);
              return n;
            },
            title: title,
            pageAspect: document.pages.isEmpty ? 1 / 1.414 : document.pages.first.width / document.pages.first.height,
            // the strip's thumbs: small and cheap (a magnified one is ~45 x 65 dp), white paper, no drop
            thumbBuilder: (context, n) => PdfPageView(
              key: ValueKey('strip-thumb-$n'),
              document: document,
              pageNumber: n,
              maximumDpi: _stripDpi,
              decoration: const BoxDecoration(color: PlixPalette.grey0),
            ),
            pageBuilder: (context, n, boost) => PdfPageView(
              document: document,
              pageNumber: n,
              // the dark ground's surface while the page renders; the rendered page covers it
              decoration: BoxDecoration(color: PlixTheme.of(context).surfaceContainer),
              pageSizeCallback: (size, page, rotation) {
                final swap = ((rotation ?? page.rotation).index - page.rotation.index) & 1 == 1;
                final w = swap ? page.height : page.width;
                final h = swap ? page.width : page.height;
                var scale = math.min(size.width / w, size.height / h) * boost;
                scale = math.min(scale, _maxRenderSide / math.max(w, h));
                return Size(w * scale, h * scale);
              },
            ),
          ),
        );
      },
    );
  }
}
