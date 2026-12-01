import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'viewer_jump_sheet.dart';

/// S33's pages: the PDF itself, drawn by pdfrx (PDFium), one page under another on the viewer's grey ground, pinch to
/// zoom, the page counter floating at the bottom (UI_Screens/S33-viewer/a-pile.html `.pages`, `.counter`). Replaces the
/// native PDFKit view, which drew a blank grey page on iOS. Tapping the counter opens the jump sheet and goes to the
/// chosen page (Mikky, 2026-12-01: the jump moved here from the retired Study Notes).
class ViewerPdfPages extends StatefulWidget {
  const ViewerPdfPages({
    super.key,
    required this.path,
    required this.title,
    this.initialPage = 1,
    this.lastRead,
    this.onPage,
    this.onJumped,
    this.onChrome,
  });

  final String path;
  final String title;

  /// From 1.
  final int initialPage;

  /// The jump sheet's "Last read" page, if the viewer knows one.
  final int? lastRead;
  final void Function(int page, int total)? onPage;

  /// After a jump: the page it left and the page it went to.
  final void Function(int from, int to)? onJumped;

  /// A pointer went down on the counter (the screen then doesn't treat the tap as "go full screen").
  final VoidCallback? onChrome;

  @override
  State<ViewerPdfPages> createState() => _ViewerPdfPagesState();
}

class _ViewerPdfPagesState extends State<ViewerPdfPages> {
  int _page = 1;
  int? _total;
  final PdfViewerController _controller = PdfViewerController();
  bool _jumping = false;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage;
  }

  void _at(int? page, [int? total]) {
    if (!mounted) return;
    setState(() {
      if (page != null) _page = page;
      if (total != null) _total = total;
    });
    final t = _total;
    if (t != null) widget.onPage?.call(_page, t);
  }

  Future<void> _jump() async {
    final total = _total;
    if (total == null || total < 2 || _jumping) return;
    _jumping = true;
    final from = _page.clamp(1, total);
    final n = await showViewerJumpSheet(context, current: from, total: total, pdfPath: widget.path, lastRead: widget.lastRead)
        .whenComplete(() => _jumping = false);
    if (n == null || !mounted || n == from || !_controller.isReady) return;
    // A neighbour glides; anywhere further lands at once (the sheet closing is the motion), so a jump from 3 to 250
    // doesn't stream 247 pages past the reader.
    final reduce = MediaQuery.disableAnimationsOf(context);
    final glide = !reduce && (n - from).abs() <= 2;
    plixHaptic(PlixHaptic.tick);
    widget.onJumped?.call(from, n);
    await _controller.goToPage(pageNumber: n, anchor: PdfPageAnchor.top, duration: glide ? PlixMotion.tabSwitch.duration : Duration.zero);
    _at(n);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final total = _total;
    return ColoredBox(
      color: px.surfaceContainer,
      child: Stack(
        children: [
          Positioned.fill(
            child: Semantics(
              label: widget.title,
              child: PdfViewer.file(
                widget.path,
                controller: _controller,
                initialPageNumber: widget.initialPage,
                params: PdfViewerParams(
                  margin: PlixSpace.s5,
                  backgroundColor: px.surfaceContainer,
                  // .pages .paper: a hairline drop, space-1 blur, scrim at 10%. (1 dp: border.hairline has no Flutter token.)
                  pageDropShadow: BoxShadow(
                    color: cs.scrim.withValues(alpha: PlixOpacity.focus),
                    blurRadius: PlixSpace.s1,
                    offset: const Offset(0, PlixSpace.s1 / 2),
                  ),
                  // room under the last page for the counter (.pages padding-bottom: space-14)
                  boundaryMargin: const EdgeInsets.only(bottom: PlixSpace.s14),
                  maxScale: 4,
                  onViewerReady: (doc, controller) => _at(controller.pageNumber, doc.pages.length),
                  onPageChanged: (n) => _at(n),
                  // The design's loading state: a blank page on the grey ground.
                  loadingBannerBuilder: (context, _, __) => Padding(
                    padding: const EdgeInsets.all(PlixSpace.s5),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: AspectRatio(
                        aspectRatio: 1 / PlixC.cardThumbnailRatio,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: px.background, borderRadius: BorderRadius.circular(PlixRadius.thumbnail)),
                        ),
                      ),
                    ),
                  ),
                  errorBannerBuilder: (context, error, _, __) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(PlixSpace.insetScreen),
                      child: Text(
                        'This file didn’t open. Try downloading it again.',
                        textAlign: TextAlign.center,
                        style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (total != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: PlixSpace.s6,
              child: Center(
                child: ViewerJumpCounter(
                  current: _page.clamp(1, total),
                  total: total,
                  onTap: total > 1 ? _jump : null,
                  onDown: widget.onChrome,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
