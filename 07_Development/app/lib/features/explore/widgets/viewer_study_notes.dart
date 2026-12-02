import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'viewer_jump_sheet.dart';

/// One page (or slide) of a material as text: its title, its points, and a picture if it had one.
class StudyNote {
  const StudyNote({required this.number, required this.title, required this.points, this.image});

  /// From 1.
  final int number;
  final String title;
  final List<String> points;
  final Uint8List? image;
}

/// S33 Study Notes (Mikky, 2026-12-01: "not cool and neat"): the material's text as calm reading cards on the viewer's
/// grey ground, the same paper and shadow as the Original PDF's pages. A quiet "Slide 13 of 71" over a real title,
/// points at body size with room between them, and one Orchid link, "View original". Swipe between cards (a tick on
/// each change) or use the arrows; the counter in the bar, the same chip as the Original PDF's, opens the jump sheet.
class ViewerStudyNotes extends StatefulWidget {
  const ViewerStudyNotes({
    super.key,
    required this.notes,
    this.initialPage = 1,
    this.noun = 'Page',
    this.pdfPath,
    this.thumbBuilder,
    this.onPage,
    this.onOriginal,
    this.onChrome,
  });

  final List<StudyNote> notes;

  /// From 1.
  final int initialPage;

  /// "Page" or "Slide".
  final String noun;

  /// The uploaded PDF, drawn small in the jump sheet. Null for a slide deck.
  final String? pdfPath;

  /// Stands in for [pdfPath]'s pages (tests: PDFium doesn't run in Mac widget tests).
  final ViewerJumpThumb? thumbBuilder;
  final ValueChanged<int>? onPage;

  /// "View original": opens the uploaded file at this note's page. Null hides it.
  final ValueChanged<int>? onOriginal;

  /// A pointer went down on a control (the bar, the counter, "View original"), so the screen doesn't treat the tap as
  /// "go full screen".
  final VoidCallback? onChrome;

  @override
  State<ViewerStudyNotes> createState() => _ViewerStudyNotesState();
}

class _ViewerStudyNotesState extends State<ViewerStudyNotes> {
  late int _page = widget.initialPage.clamp(1, math.max(1, widget.notes.length));
  // keepPage off: coming back from the Original PDF must open where the reader is now, not where the pager last was
  late final PageController _controller = PageController(initialPage: _page - 1, keepPage: false);

  int get _total => widget.notes.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _total > 0) widget.onPage?.call(_page);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(int index) {
    setState(() => _page = index + 1);
    plixHaptic(PlixHaptic.tick);
    widget.onPage?.call(_page);
  }

  /// Next door glides (unless reduce motion); anywhere further jumps, so it's one tick, not a tick per page passed.
  void _go(int n) {
    n = n.clamp(1, math.max(1, _total));
    if (n == _page || !_controller.hasClients) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce || (n - _page).abs() > 1) {
      _controller.jumpToPage(n - 1);
    } else {
      final m = PlixMotion.of(PlixMotion.tabSwitch, reduce: reduce);
      _controller.animateToPage(n - 1, duration: m.duration, curve: m.curve);
    }
  }

  Future<void> _jump() async {
    final n = await showViewerJumpSheet(
      context,
      current: _page,
      total: _total,
      noun: widget.noun,
      pdfPath: widget.pdfPath,
      thumbBuilder: widget.thumbBuilder,
      titleOf: (n) => _realTitle(widget.notes[n - 1].title),
    );
    if (n != null && mounted) _go(n);
  }

  Widget _chrome(Widget child) => Listener(onPointerDown: (_) => widget.onChrome?.call(), child: child);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return ColoredBox(
      color: px.surfaceContainer,
      child: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _total,
              onPageChanged: _changed,
              itemBuilder: (context, i) {
                final note = widget.notes[i];
                return _NoteCard(
                  pdfPath: widget.pdfPath,
                  note: note,
                  total: _total,
                  noun: widget.noun,
                  chrome: _chrome,
                  onNumber: _jump,
                  onOriginal: widget.onOriginal == null ? null : () => widget.onOriginal!(note.number),
                );
              },
            ),
          ),
          _bar(px),
        ],
      ),
    );
  }

  Widget _bar(PlixThemeData px) {
    final lower = widget.noun.toLowerCase();
    return _chrome(
      DecoratedBox(
        decoration: BoxDecoration(
          color: px.background,
          border: Border(top: BorderSide(color: px.line, width: PlixSpace.s1 / 2)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s4, vertical: PlixSpace.s2),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous $lower',
                  icon: const Icon(PhosphorIconsRegular.caretLeft),
                  color: px.ink,
                  onPressed: _page > 1 ? () => _go(_page - 1) : null,
                ),
                Expanded(
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: '${widget.noun} $_page of $_total. Go to a $lower',
                      excludeSemantics: true,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          key: const Key('notes-counter'),
                          onTap: _total > 1 ? _jump : null,
                          borderRadius: BorderRadius.circular(PlixRadius.chip),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: PlixSpace.touchTarget),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PlixPageCounter(current: _page, total: math.max(1, _total)),
                                  if (_total > 1) ...[
                                    const SizedBox(width: PlixSpace.s2),
                                    Icon(PhosphorIconsRegular.caretUpDown, size: PlixIcon.sm, color: px.inkMuted),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next $lower',
                  icon: const Icon(PhosphorIconsRegular.caretRight),
                  color: px.ink,
                  onPressed: _page < _total ? () => _go(_page + 1) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The parser's stand-in title ("Page 3") says nothing the counter doesn't, so it isn't shown as a heading.
String? _realTitle(String t) {
  final s = t.trim();
  if (s.isEmpty || RegExp(r'^(page|slide)\s*\d+$', caseSensitive: false).hasMatch(s)) return null;
  return s;
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.total,
    required this.noun,
    required this.chrome,
    required this.onNumber,
    this.onOriginal,
    this.pdfPath,
  });

  /// The uploaded PDF: a page with no text (a scan or picture) is drawn from it, the right way up, filling the card.
  final String? pdfPath;

  final StudyNote note;
  final int total;
  final String noun;
  final Widget Function(Widget) chrome;
  final VoidCallback onNumber;
  final VoidCallback? onOriginal;

  /// A comfortable line for body text (about 65 characters), so a tablet doesn't stretch it edge to edge.
  static const double _measure = 560;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final title = _realTitle(note.title);
    final empty = note.points.isEmpty && note.image == null && pdfPath == null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.s5, PlixSpace.s5, PlixSpace.s5, PlixSpace.s5),
      child: DecoratedBox(
        // the Original PDF's paper: no border, a hairline drop, a 2 dp blur, scrim at 10%
        decoration: BoxDecoration(
          color: px.surface,
          borderRadius: BorderRadius.circular(PlixRadius.card),
          boxShadow: [
            BoxShadow(
                color: cs.scrim.withValues(alpha: PlixOpacity.focus),
                blurRadius: PlixSpace.s1,
                offset: const Offset(0, PlixSpace.s1 / 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(PlixRadius.card),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(PlixSpace.s8, PlixSpace.s4, PlixSpace.s8, PlixSpace.s10),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _measure),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // "Slide 13 of 71" (quiet; tap to jump) · "View original" (the card's one Orchid thing)
                    Row(
                      children: [
                        Flexible(
                          child: chrome(
                            Semantics(
                              button: true,
                              label: '$noun ${note.number} of $total. Go to a ${noun.toLowerCase()}',
                              excludeSemantics: true,
                              child: InkWell(
                                onTap: total > 1 ? onNumber : null,
                                borderRadius: BorderRadius.circular(PlixRadius.chip),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: PlixSpace.touchTarget),
                                  child: Align(
                                    widthFactor: 1,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      '$noun ${note.number} of $total',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: PlixType.labelMedium
                                          .copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (onOriginal != null)
                          chrome(
                            TextButton.icon(
                              key: const Key('notes-original'),
                              onPressed: onOriginal,
                              style: TextButton.styleFrom(
                                foregroundColor: cs.primary,
                                minimumSize: const Size(0, PlixSpace.touchTarget),
                                // text ends on the card's measure, the touch area reaches past it
                                padding: const EdgeInsetsDirectional.only(start: PlixSpace.s4),
                                textStyle: PlixType.labelLarge,
                              ),
                              icon: const Icon(PhosphorIconsRegular.filePdf, size: PlixIcon.sm),
                              label: const Text('View original'),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: PlixSpace.s4),
                    if (title != null) ...[
                      Semantics(
                        header: true,
                        child: Text(title, style: PlixType.headlineSmall.copyWith(color: px.ink)),
                      ),
                      const SizedBox(height: PlixSpace.s6),
                    ],
                    if (note.points.isEmpty && pdfPath != null) ...[
                      // a scan or picture page: the real page from the PDF (pdfrx honours its rotation), as big as the card
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.6,
                        width: double.infinity,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                          child: PdfDocumentViewBuilder.file(
                            pdfPath!,
                            builder: (context, document) => document == null
                                ? const SizedBox.shrink()
                                : PdfPageView(
                                    document: document,
                                    pageNumber: note.number.clamp(1, document.pages.length),
                                    decoration: BoxDecoration(color: px.surface),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: PlixSpace.s4),
                    ] else if (note.image != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                        child: Image.memory(note.image!, fit: BoxFit.contain, gaplessPlayback: true),
                      ),
                      const SizedBox(height: PlixSpace.s6),
                    ],
                    if (empty)
                      Padding(
                        padding: const EdgeInsets.only(top: PlixSpace.s4),
                        child: Text(
                          onOriginal != null
                              ? 'No text came out of this ${noun.toLowerCase()}. It may be a picture or a scan: view the original to see it.'
                              : 'No text came out of this ${noun.toLowerCase()}.',
                          style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                        ),
                      )
                    else
                      for (final p in note.points)
                        Padding(
                          padding: const EdgeInsets.only(bottom: PlixSpace.s5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // a small muted dot, centred on the first 24 dp line
                              Padding(
                                padding: const EdgeInsets.only(top: PlixSpace.s4 + PlixSpace.s1, right: PlixSpace.s5),
                                child: Container(
                                  width: PlixSpace.s2,
                                  height: PlixSpace.s2,
                                  decoration: BoxDecoration(color: px.inkMuted, shape: BoxShape.circle),
                                ),
                              ),
                              Expanded(child: Text(p, style: PlixType.bodyLarge.copyWith(color: px.ink))),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
