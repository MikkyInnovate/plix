import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/material_download_service.dart';
import '../../../core/services/range_file.dart';
import '../../../core/services/resource_file_type.dart';
import '../../../data/models/models.dart';
import 'resource_page_image.dart';

/// A result card's thumbnail: the material's real first page, small (Mikky, 2026-12-01: "show a preview of the slide
/// instead of just the generic preview, and the Plix logo and the course code").
///
/// Until the page is in, or when it can't be had (video, audio, an unknown file, offline, too big), the card shows a
/// [CourseCover]: the course code big on its subject's tint, the Plix symbol in the corner. Never ruled paper.
///
/// Loads only once the card is near the screen, at most [CardPageThumbs.maxRunning] at a time, drawn at ~180 px wide.
/// See [CardPageThumbs] for what each card may fetch.
class CardPageThumb extends StatefulWidget {
  const CardPageThumb({super.key, required this.resource, required this.width, required this.height});

  final PlixResource resource;
  final double width;
  final double height;

  @override
  State<CardPageThumb> createState() => _CardPageThumbState();
}

class _CardPageThumbState extends State<CardPageThumb> {
  ui.Image? _image; // this widget's own clone
  bool _asked = false;
  ScrollPosition? _position;
  int _ask = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _position) {
      _position?.removeListener(_check);
      _position = _asked ? null : p;
      _position?.addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didUpdateWidget(CardPageThumb old) {
    super.didUpdateWidget(old);
    if (old.resource.id != widget.resource.id) {
      _image?.dispose();
      _image = null;
      _asked = false;
      _ask++;
      WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    }
  }

  @override
  void dispose() {
    _ask++;
    _position?.removeListener(_check);
    _image?.dispose();
    super.dispose();
  }

  /// Near the screen (half a screen above, a screen below): ask for the page, once.
  void _check() {
    if (_asked || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    final double screen = MediaQuery.sizeOf(context).height;
    final double top = box.localToGlobal(Offset.zero).dy;
    if (top > screen * 2 || top + box.size.height < -screen * 0.5) return;
    _asked = true;
    _position?.removeListener(_check);
    _position = null;
    final ask = ++_ask;
    CardPageThumbs.load(widget.resource, cancelled: () => !mounted || ask != _ask).then((img) {
      if (img == null || !mounted || ask != _ask) return;
      setState(() {
        _image?.dispose();
        _image = img.clone();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    // a rebuild can bring it on screen without a scroll (a course unfolding under its tile)
    if (!_asked) WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    final img = _image;
    final Widget face = img == null
        ? CourseCover(key: const ValueKey('cover'), code: widget.resource.courseCode)
        : ColoredBox(
            key: const ValueKey('page'),
            color: PlixPalette.grey0, // paper is white in both themes
            child: SizedBox.expand(child: RawImage(image: img, fit: BoxFit.cover, alignment: Alignment.topCenter, filterQuality: FilterQuality.medium)),
          );
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
          border: Border.all(color: PlixTheme.of(context).line, width: 1),
        ),
        position: DecorationPosition.foreground,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
          // the page lands with a short cross-fade; reduced motion cuts straight to it
          child: reduce ? face : AnimatedSwitcher(duration: PlixMotion.stateChange.duration, child: face),
        ),
      ),
    );
  }
}

/// A designed stand-in for a page: the course code big ("EEE" over "302") on its subject's tint, the Plix symbol small
/// in the top corner. The tint is a Tag colour picked by the course's subject sticker, so every EEE course shares one.
class CourseCover extends StatelessWidget {
  const CourseCover({super.key, required this.code});

  final String code;

  static const List<PlixTagColor> _tints = [
    PlixTagColors.sky,
    PlixTagColors.butter,
    PlixTagColors.aqua,
    PlixTagColors.apricot,
    PlixTagColors.iris,
    PlixTagColors.sand,
    PlixTagColors.coral,
  ];

  /// The same tint for the same subject: keyed by the sticker the course wall already gives the code.
  static PlixTagColor tintFor(String code) {
    final key = code.trim().isEmpty ? '' : PlixCatalogueCourse.stickerFor(code, fallback: code.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase());
    var h = 0;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return _tints[h % _tints.length];
  }

  @override
  Widget build(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    final px = PlixTheme.of(context);
    final tint = tintFor(code);
    // Day: the Tag colour itself, ink on it. Night: the colour as a wash over a raised surface, so it doesn't glare.
    final Color ground = night ? Color.alphaBlend(tint.bg.withValues(alpha: 0.24), px.surfaceContainerHigh) : tint.bg;
    final Color ink = night ? px.ink : tint.on;
    final m = RegExp(r'^\s*([A-Za-z]+)\s*(\d+[A-Za-z]?)\s*$').firstMatch(code);
    final String top = m?.group(1)?.toUpperCase() ?? code.trim().toUpperCase();
    final String bottom = m?.group(2) ?? '';
    final style = PlixType.titleLarge.copyWith(color: ink, fontFeatures: PlixType.tabular, height: 1.0);
    return ColoredBox(
      color: ground,
      child: Padding(
        padding: const EdgeInsets.all(PlixSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SvgPicture.asset(
              night ? 'assets/images/logo/symbol/plix-symbol-small-reversed.svg' : 'assets/images/logo/symbol/plix-symbol-small.svg',
              width: PlixSpace.s6,
              height: PlixSpace.s6,
              excludeFromSemantics: true,
            ),
            const Spacer(),
            if (top.isNotEmpty)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.bottomStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(top, style: style, maxLines: 1),
                    if (bottom.isNotEmpty) Text(bottom, style: style, maxLines: 1),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Where a card's page comes from, cheapest first, and what it may cost:
/// 1. a thumbnail drawn before (`<tmp>/card-thumbs/<id>.png`, ~20–40 KB on disk): free;
/// 2. a copy already on the phone (the student's download, or S32's preview file): free;
/// 3. a file up to [wholeBytes] (3 MB; 75% of the live library, 0.7 MB on average) is fetched whole into S32's preview
///    file (so opening it later costs nothing more);
/// 4. a bigger PDF is read in pieces (HTTP Range), at most [rangeBudget] (1 MB), its first page only; a bigger file
///    that isn't a PDF by name, a video or audio fetches nothing and keeps its cover.
/// URLs come from `get_resource_url` (no open recorded). Pages are drawn [pixelWidth] px wide.
abstract final class CardPageThumbs {
  static const int maxRunning = 3;
  static const int wholeBytes = 3 * 1024 * 1024;
  static const int rangeBudget = 1024 * 1024;
  static const int pixelWidth = 180;
  static const int _keep = 60;

  static final RegExp _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
  static final RegExp _noPage = RegExp(r'\.(mp4|mov|m4v|webm|3gp|mp3|m4a|wav|aac|ogg|zip|apk|apkg)$', caseSensitive: false);

  static final LinkedHashMap<String, Future<ui.Image?>> _images = LinkedHashMap();

  /// Ids with no page to draw (not a document, or nothing came of a full try): asked again only on the next launch.
  static final Set<String> _none = {};

  static int _running = 0;
  static final Queue<void Function()> _waiting = Queue();

  /// The first page of [res], small; null when there's none to be had. [cancelled] drops it from the queue when the
  /// card has gone before its turn came.
  static Future<ui.Image?> load(PlixResource res, {required bool Function() cancelled}) {
    final id = res.id;
    if (!_uuid.hasMatch(id) || res.isVideo || _noPage.hasMatch(res.filePath.trim()) || _none.contains(id)) return Future.value();
    final hit = _images.remove(id);
    if (hit != null) return _images[id] = hit;
    final done = Completer<ui.Image?>();
    void start() {
      if (cancelled()) {
        done.complete(null);
        _next();
        return;
      }
      final made = _images[id] ??= _draw(res);
      while (_images.length > _keep) {
        _images.remove(_images.keys.first)?.then((i) => i?.dispose());
      }
      made.then((img) {
        if (img == null && _images[id] == made) _images.remove(id);
        done.complete(img);
      }, onError: (Object _) => done.complete(null)).whenComplete(_next);
    }

    if (_running < maxRunning) {
      _running++;
      start();
    } else {
      _waiting.add(start);
    }
    return done.future;
  }

  static void _next() {
    if (_waiting.isNotEmpty) {
      _waiting.removeFirst()();
    } else {
      _running--;
    }
  }

  static Future<ui.Image?> _draw(PlixResource res) async {
    final id = res.id;
    try {
      final tmp = (await getTemporaryDirectory()).path;
      final png = File('$tmp/card-thumbs/$id.png');
      if (png.existsSync() && png.lengthSync() > 0) {
        final img = await _decode(await png.readAsBytes(), null);
        if (img != null) return img;
      }

      // On the phone already: the download, or S32's preview of it.
      File? local = await MaterialDownloadService.getCachedFile(id);
      final preview = File('$tmp/preview/$id.file');
      if (local == null && preview.existsSync() && preview.lengthSync() > 0) local = preview;

      final int size = (res.mb * 1024 * 1024).round();
      ui.Image? img;
      var settled = false; // we saw the file (or its ends): a null here won't change on a retry
      if (local == null && size <= wholeBytes) {
        final path = await ResourcePreviewPdf.path(id, sizeBytes: size);
        if (path != null) local = File(path);
      }
      if (local != null) {
        (img, settled) = (await _drawLocal(id, local), true);
      } else if (size > wholeBytes && (res.filePath.isEmpty || res.filePath.toLowerCase().endsWith('.pdf'))) {
        (img, settled) = await _drawRange(id, size, '$tmp/card-thumbs/$id.range');
      } else if (size > wholeBytes) {
        settled = true; // a big Office file or image: its page needs the whole file, more than a card should cost
      }
      if (img == null) {
        if (settled) _none.add(id);
        return null;
      }
      unawaited(_save(img, png));
      return img;
    } catch (_) {
      return null;
    }
  }

  static Future<ui.Image?> _drawLocal(String id, File file) async {
    final kind = await ResourceFileType.of(file);
    ResourcePreviewPdf.noteKind(id, kind);
    if (kind.isPdf) {
      final doc = await PdfDocument.openFile(file.path);
      try {
        return await _render(doc);
      } finally {
        doc.dispose();
      }
    }
    if (kind.isImage) return _decode(await file.readAsBytes(), pixelWidth);
    if (kind.isOffice && QuickLook.available) {
      final typed = await ResourceFileType.typedCopy(file, kind);
      final bytes = await QuickLook.thumbnail(typed.path, w: pixelWidth, h: (pixelWidth * PlixC.cardThumbnailRatio).round());
      return bytes == null ? null : _decode(bytes, pixelWidth);
    }
    return null;
  }

  /// A big PDF's first page from the pieces pdfium asks for, never more than [rangeBudget].
  static Future<(ui.Image?, bool)> _drawRange(String id, int size, String cachePath) async {
    final cache = File(cachePath);
    cache.parent.createSync(recursive: true);
    final file = await RangeFile.open(
      sign: () async {
        final url = (await MaterialDownloadService.getDownloadInfo(id))?['url'];
        return url is String ? url : null;
      },
      cache: cache,
      expectedSize: size,
      blockSize: 64 * 1024,
      budget: rangeBudget,
    );
    if (file == null) return (null, false); // offline, most likely: try again next time
    try {
      final head = await file.bytes(0, 1024);
      if (ResourceFileType.sniffParts(head, Uint8List(0)) != ResourceFileKind.pdf) return (null, true);
      final doc = await PdfDocument.openCustom(read: file.read, fileSize: file.size, sourceName: 'card:$id', useProgressiveLoading: true);
      try {
        return (await _render(doc), true);
      } finally {
        doc.dispose();
      }
    } catch (_) {
      return (null, true); // past the budget, or a PDF pdfium can't open from pieces
    } finally {
      file.close();
      // the pieces were only for this one page; the thumbnail is kept instead
      for (final f in [cache, File('${cache.path}.blocks')]) {
        try {
          if (f.existsSync()) f.deleteSync();
        } catch (_) {}
      }
    }
  }

  static Future<ui.Image?> _render(PdfDocument doc) async {
    if (doc.pages.isEmpty || !doc.pages.first.isLoaded) return null;
    final page = doc.pages.first;
    final w = pixelWidth;
    final h = (w * page.height / page.width).round();
    final img = await page.render(width: w, height: h, fullWidth: w.toDouble(), fullHeight: h.toDouble(), backgroundColor: 0xffffffff);
    if (img == null) return null;
    try {
      return await img.createImage();
    } finally {
      img.dispose();
    }
  }

  static Future<ui.Image?> _decode(Uint8List bytes, int? width) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: width);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static Future<void> _save(ui.Image img, File png) async {
    try {
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      png.parent.createSync(recursive: true);
      await png.writeAsBytes(data.buffer.asUint8List(), flush: false);
    } catch (_) {}
  }

  @visibleForTesting
  static void reset() {
    _images.clear();
    _none.clear();
  }
}
