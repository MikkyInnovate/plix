import 'dart:collection';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/document_files.dart';

/// A page of the student's own document, as they made it: the scanned picture kept on the phone when the pictures
/// still line up with the document, otherwise that page drawn from the document's own PDF (an imported PDF, pages
/// added from an import, pictures out of step with the file). Plain paper only while it loads or when neither exists.
/// Paper is white in both themes.
class DocumentPageImage extends StatefulWidget {
  const DocumentPageImage({super.key, required this.docId, required this.page, this.total});

  final String? docId;

  /// From 0.
  final int page;

  /// The document's page count. When the pictures don't match it, the page is drawn from the PDF instead.
  final int? total;

  @override
  State<DocumentPageImage> createState() => _DocumentPageImageState();
}

class _DocumentPageImageState extends State<DocumentPageImage> {
  File? _file;
  ui.Image? _drawn; // this widget's own clone, disposed with it
  int _ask = 0;

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void didUpdateWidget(DocumentPageImage old) {
    super.didUpdateWidget(old);
    if (old.docId != widget.docId || old.page != widget.page || old.total != widget.total) _find();
  }

  @override
  void dispose() {
    _drawn?.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final ask = ++_ask;
    final id = widget.docId;
    if (id == null || !id.startsWith('doc_')) return;
    bool stale() => !mounted || ask != _ask;
    try {
      final dir = await DocumentFiles.docPagesDir(id);
      final files = dir.listSync().whereType<File>().where((f) => f.path.toLowerCase().endsWith('.jpg')).toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      if (stale()) return;
      final lined = widget.total == null || widget.total == files.length;
      if (lined && widget.page < files.length) {
        setState(() {
          _file = files[widget.page];
          _drawn?.dispose();
          _drawn = null;
        });
        return;
      }
      final pdf = await DocumentFiles.docPdfPath(id);
      final image = await _PdfThumbs.page(pdf, widget.page);
      if (stale() || image == null) return;
      setState(() {
        _drawn?.dispose();
        _drawn = image.clone();
        _file = null;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    const paper = CustomPaint(painter: _PaperPainter(), size: Size.infinite);
    final drawn = _drawn;
    if (drawn != null) {
      return ColoredBox(
        color: PlixPalette.grey0,
        child: SizedBox.expand(
          child: RawImage(image: drawn, fit: BoxFit.cover, alignment: Alignment.topCenter, filterQuality: FilterQuality.medium),
        ),
      );
    }
    final f = _file;
    if (f == null) return paper;
    return Image.file(
      f,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      cacheWidth: 480,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => paper,
    );
  }
}

/// Pages drawn from a document's PDF, kept while the app runs (a few dozen small images). A changed file (pages
/// added, Undo) has a new key, so nothing stale is shown. Widgets show clones, so dropping one here is safe.
abstract final class _PdfThumbs {
  /// Wide enough for a third of a phone at 3x.
  static const _width = 420;
  static const _keep = 60;

  static final Map<String, (String, Future<PdfDocument?>)> _docs = {};
  static final LinkedHashMap<String, Future<ui.Image?>> _pages = LinkedHashMap();

  static Future<ui.Image?> page(String path, int index) {
    final f = File(path);
    if (!f.existsSync()) return Future.value();
    final st = f.statSync();
    final version = '${st.modified.microsecondsSinceEpoch}:${st.size}';
    final key = '$path|$version|$index';
    final hit = _pages.remove(key);
    if (hit != null) return _pages[key] = hit;
    final made = _render(path, version, index);
    _pages[key] = made;
    while (_pages.length > _keep) {
      _pages.remove(_pages.keys.first)?.then((i) => i?.dispose());
    }
    return made;
  }

  static Future<PdfDocument?> _doc(String path, String version) {
    final had = _docs[path];
    if (had != null && had.$1 == version) return had.$2;
    had?.$2.then((d) => d?.dispose());
    final opened = PdfDocument.openFile(path).then<PdfDocument?>((d) => d, onError: (Object _) => null);
    _docs[path] = (version, opened);
    return opened;
  }

  static Future<ui.Image?> _render(String path, String version, int index) async {
    try {
      final doc = await _doc(path, version);
      if (doc == null || index >= doc.pages.length) return null;
      final page = doc.pages[index];
      final h = (_width * page.height / page.width).round();
      final img = await page.render(
        width: _width,
        height: h,
        fullWidth: _width.toDouble(),
        fullHeight: h.toDouble(),
        backgroundColor: 0xffffffff,
      );
      if (img == null) return null;
      try {
        return await img.createImage();
      } finally {
        img.dispose();
      }
    } catch (_) {
      return null;
    }
  }
}

/// Blank ruled paper: says "a page", never pretends to be its contents.
class _PaperPainter extends CustomPainter {
  const _PaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = PlixPalette.grey0);
    final rule = Paint()
      ..color = PlixPalette.grey100
      ..strokeWidth = 1;
    final double step = size.height / 18;
    for (double y = step * 2; y < size.height - step; y += step) {
      canvas.drawLine(Offset(size.width * 0.08, y), Offset(size.width * 0.92, y), rule);
    }
  }

  @override
  bool shouldRepaint(_PaperPainter old) => false;
}
