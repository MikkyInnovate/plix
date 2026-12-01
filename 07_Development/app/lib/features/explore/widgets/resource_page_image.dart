import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/material_download_service.dart';
import '../../../core/services/range_file.dart';
import '../../../core/services/resource_file_type.dart';
import '../../../annotate/annotate.dart';
import '../../library/widgets/document_page_image.dart';
import 'loading/loading_kit.dart';
import 'loading/page_loading.dart';
import 'resource_file_card.dart';

/// A page of a shared resource as it really is, for the S32 preview (FR-EXP-04, the first 3 pages): drawn from the
/// resource's own PDF with pdfrx. The loading look on trial while it comes ([loadingLook]: A ruled paper under the
/// sweep, B a sheet peeling off the pad, C the real download on a hairline); plain paper only when it can't be had (offline,
/// a page past the end). Paper is white in both themes.
///
/// The library is mixed, not all PDF (2026-12-01), so the file's type comes from its bytes ([ResourceFileType]): a
/// PDF is drawn by pdfrx, an image is the image, and on iPhone a Word / PowerPoint / Excel file's first page is drawn
/// by Apple's QuickLook. What can't be drawn (Android Office files, video, audio, unknown) shows [ResourceFileCard],
/// its type and size, never blank paper.
///
/// The PDF comes from, in order: the student's download, an earlier preview kept in the cache folder, else the signed
/// URL from `get_resource_url`. That is the read-only signer: unlike `record_open` it records no open and awards no
/// point (07_Development/HANDOFF-upload.md, "Live database drift"), so looking at a preview never counts as a download.
/// No resource has a `thumb_path` yet (0 of 13,096 live rows, 2026-11-30) and there is no signer for thumbnails, so
/// the PDF is the only source of real pages today.
///
/// A file over [ResourcePreviewPdf.maxPreviewBytes] isn't fetched whole: it is read in pieces with HTTP Range
/// ([RangeFile]). Its type comes from its first 4 KB and last 64 KB; a PDF's pages are drawn from just the pieces pdfium
/// asks for (the 19.3 MB "Bch 301 Prof Babalola" draws its first 3 pages from 2.4 MB, 2026-12-01); anything else gets
/// the file card.
class ResourcePageImage extends StatefulWidget {
  const ResourcePageImage({super.key, required this.resourceId, required this.page, this.sizeBytes, this.downloaded, this.compact = false});

  final String resourceId;

  /// From 0.
  final int page;

  /// The file's size, when known: a file too big to fetch whole for a look is read in pieces instead.
  final int? sizeBytes;

  /// The downloaded copy, when there is one.
  final File? downloaded;

  /// A small thumbnail (S32's page switcher): a skeleton under loading look A's sweep while it comes, no picker.
  final bool compact;

  @override
  State<ResourcePageImage> createState() => _ResourcePageImageState();
}

class _ResourcePageImageState extends State<ResourcePageImage> {
  ui.Image? _drawn; // this widget's own clone, disposed with it
  bool _failed = false;
  ResourceFileKind? _kind;
  int? _bytes;
  int _ask = 0;
  bool _replaying = false; // test builds: the picker shows the loading state again
  final ReplayTimer _replay = ReplayTimer();

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void didUpdateWidget(ResourcePageImage old) {
    super.didUpdateWidget(old);
    if (old.resourceId != widget.resourceId || old.page != widget.page || old.downloaded?.path != widget.downloaded?.path) _find();
  }

  @override
  void dispose() {
    _replay.cancel();
    _drawn?.dispose();
    super.dispose();
  }

  /// Test builds only: a long-press on the page moves to the next loading look and replays it for 3 s.
  void _pick() {
    if (!cycleLoadingLook(context)) return;
    setState(() => _replaying = true);
    _replay.start(() {
      if (mounted) setState(() => _replaying = false);
    });
  }

  Future<void> _find() async {
    final ask = ++_ask;
    bool stale() => !mounted || ask != _ask;
    final path = await ResourcePreviewPdf.path(widget.resourceId, sizeBytes: widget.sizeBytes, downloaded: widget.downloaded);
    if (stale()) return;
    if (path == null && ResourcePreviewPdf.isBig(widget.resourceId)) return _findInPieces(stale);
    final kind = path == null ? null : await ResourceFileType.of(File(path));
    if (stale()) return;
    if (kind != null) ResourcePreviewPdf.noteKind(widget.resourceId, kind);
    final image = path == null ? null : await ResourcePreviewPdf.page(path, widget.page);
    if (stale()) return;
    setState(() {
      _drawn?.dispose();
      _drawn = image?.clone();
      _failed = image == null;
      _kind = kind;
      _bytes = path == null ? null : (File(path).existsSync() ? File(path).lengthSync() : null);
    });
  }

  /// A file too big to fetch whole: its type from its two ends, and a PDF's page from the pieces it needs.
  Future<void> _findInPieces(bool Function() stale) async {
    final remote = await ResourcePreviewPdf.remote(widget.resourceId, sizeBytes: widget.sizeBytes);
    if (stale()) return;
    final kind = remote?.kind;
    if (kind != null) ResourcePreviewPdf.noteKind(widget.resourceId, kind);
    final image = kind != null && kind.isPdf ? await ResourcePreviewPdf.remotePage(widget.resourceId, widget.page) : null;
    if (stale()) return;
    setState(() {
      _drawn?.dispose();
      _drawn = image?.clone();
      _failed = image == null;
      _kind = kind;
      _bytes = remote?.file.size ?? widget.sizeBytes;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) return _thumb(context);
    final Widget shown = ValueListenableBuilder<LoadingLook>(valueListenable: loadingLook, builder: (context, look, _) => _face(context, look));
    if (!annotateOn) return shown;
    return GestureDetector(onLongPress: _pick, child: shown);
  }

  /// Not a PDF and nothing drawn: the file's type and size instead of paper.
  bool get _fileCard => _failed && _kind != null && !_kind!.isPdf;

  Widget _thumb(BuildContext context) {
    final px = PlixTheme.of(context);
    final drawn = _drawn;
    final Widget face;
    if (drawn != null) {
      face = ColoredBox(
        key: const ValueKey('page'),
        color: PlixPalette.grey0,
        child: SizedBox.expand(child: RawImage(image: drawn, fit: BoxFit.cover, alignment: Alignment.topCenter, filterQuality: FilterQuality.medium)),
      );
    } else if (_fileCard) {
      face = ResourceFileCard(key: const ValueKey('file'), kind: _kind!, compact: true);
    } else if (_failed) {
      face = const DocumentPageImage(key: ValueKey('paper'), docId: null, page: 0);
    } else {
      // Loading look A's sweep over the slot, at the thumbnail's own size, so nothing moves when the page lands.
      face = LoadSweep(key: const ValueKey('wait'), child: ColoredBox(color: px.skeleton, child: const SizedBox.expand()));
    }
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context) ? PlixMotion.reduced.duration : PlixMotion.stateChange.duration,
      child: face,
    );
  }

  Widget _face(BuildContext context, LoadingLook look) {
    final drawn = _drawn;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final bool topDown = look == LoadingLook.c; // C: the page comes in top to bottom, as it renders
    final Widget face;
    if (drawn != null && !_replaying) {
      face = ColoredBox(
        key: const ValueKey('page'),
        color: PlixPalette.grey0,
        child: SizedBox.expand(
          child: RawImage(image: drawn, fit: BoxFit.contain, alignment: Alignment.topCenter, filterQuality: FilterQuality.medium),
        ),
      );
    } else if (_fileCard && !_replaying) {
      face = ResourceFileCard(key: const ValueKey('file'), kind: _kind!, bytes: _bytes);
    } else if (_failed && !_replaying) {
      face = const DocumentPageImage(key: ValueKey('paper'), docId: null, page: 0);
    } else {
      face = PageLoading(
        key: ValueKey('loading-${look.name}'),
        look: look,
        page: widget.page,
        progress: ResourcePreviewPdf.progressOf(widget.resourceId),
      );
    }
    return AnimatedSwitcher(
      duration: LoadReveal.duration(look, reduce: reduce, topDown: topDown),
      layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, if (current != null) current]),
      transitionBuilder: (child, animation) {
        if (child.key == const ValueKey('page')) {
          return AnimatedBuilder(
            animation: animation,
            builder: (context, _) => LoadReveal.content(look, animation.value, child, reduce: reduce, ground: PlixPalette.grey0, topDown: topDown),
          );
        }
        if (child is PageLoading) {
          // going out, [animation] runs 1 → 0 while the page comes in
          return AnimatedBuilder(
            animation: animation,
            builder: (context, _) => Opacity(
              opacity: animation.status == AnimationStatus.reverse
                  ? LoadReveal.loaderOpacity(look, 1 - animation.value, reduce: reduce, topDown: topDown).clamp(0.0, 1.0)
                  : 1,
              child: child,
            ),
          );
        }
        return FadeTransition(opacity: animation, child: child);
      },
      child: face,
    );
  }
}

/// Where a resource's PDF is on this phone for a preview, and its pages drawn small. Kept while the app runs; the
/// fetched files stay in the cache folder, which the system may clear.
abstract final class ResourcePreviewPdf {
  /// A preview never fetches more than this. A bigger file is read in pieces ([remote]) and those pieces are held to
  /// the same budget.
  static const int maxPreviewBytes = 12 * 1024 * 1024;

  /// Read in pieces: pdfium asks for at least a page's objects at a time, so 128 KB blocks keep requests few (6–8 for
  /// 3 pages) without fetching much it doesn't need (measured 2026-12-01: 64 KB saves ~3%, 1 MB costs up to 4x more).
  static const int _blockSize = 128 * 1024;

  /// Wide enough for the S32 page (about 300 dp) at 3x.
  static const int _width = 900;
  static const int _keep = 24;

  static final Map<String, Future<String?>> _paths = {};
  static final Map<String, (String, Future<PdfDocument?>)> _docs = {};
  static final LinkedHashMap<String, Future<ui.Image?>> _pages = LinkedHashMap();
  static final Map<String, ValueNotifier<(int, int)?>> _progress = {};
  static final Map<String, ValueNotifier<ResourceFileKind?>> _kinds = {};

  /// Too big to fetch whole: the signed URL and size when [_fetch] had them, for [remote] to start from.
  static final Map<String, (String?, int?)> _big = {};
  static final Map<String, Future<({RangeFile file, ResourceFileKind kind})?>> _remotes = {};
  static final Map<String, Future<PdfDocument?>> _remoteDocs = {};
  static final Map<String, Future<void>> _remoteLoading = {};

  /// What the resource's file really is, once its preview has looked (null until then). S32 shows one page for a
  /// file that isn't a PDF and names its type.
  static ValueListenable<ResourceFileKind?> kindOf(String id) => _kinds.putIfAbsent(id, () => ValueNotifier(null));

  static void noteKind(String id, ResourceFileKind kind) => _kinds.putIfAbsent(id, () => ValueNotifier(null)).value = kind;

  /// Bytes in and bytes expected while a preview's file downloads; null when unknown or not downloading.
  static ValueListenable<(int, int)?> progressOf(String id) => _progress.putIfAbsent(id, () => ValueNotifier(null));

  static Future<String?> path(String id, {int? sizeBytes, File? downloaded}) async {
    if (downloaded != null && downloaded.existsSync() && downloaded.lengthSync() > 0) return downloaded.path;
    final had = _paths[id];
    if (had != null) return had;
    final made = _fetch(id, sizeBytes);
    _paths[id] = made;
    final p = await made;
    if (p == null) _paths.remove(id); // try again next time (back online, downloaded since)
    return p;
  }

  static Future<String?> _fetch(String id, int? sizeBytes) async {
    try {
      final cached = await MaterialDownloadService.getCachedFile(id);
      if (cached != null) return cached.path;
      final dir = Directory('${(await getTemporaryDirectory()).path}/preview');
      // Kept whatever it is (a .docx stored under a .pdf name is common); its type is read from its bytes.
      final file = File('${dir.path}/$id.file');
      if (file.existsSync() && file.lengthSync() > 0) return file.path;
      if (sizeBytes != null && sizeBytes > maxPreviewBytes) {
        _big[id] = (null, sizeBytes);
        return null;
      }
      final info = await MaterialDownloadService.getDownloadInfo(id);
      final url = info?['url'];
      if (url is! String) return null;
      final size = info?['size_bytes'];
      if (size is int && size > maxPreviewBytes) {
        _big[id] = (url, size);
        return null;
      }
      dir.createSync(recursive: true);
      final part = File('${file.path}.part');
      final client = HttpClient();
      try {
        final res = await (await client.getUrl(Uri.parse(url))).close();
        if (res.statusCode != 200) return null;
        final sink = part.openWrite();
        var got = 0;
        final int total = res.contentLength > 0 ? res.contentLength : (size is int ? size : sizeBytes ?? 0);
        final progress = _progress.putIfAbsent(id, () => ValueNotifier(null));
        try {
          await for (final chunk in res) {
            got += chunk.length;
            if (got > maxPreviewBytes) {
              _big[id] = (url, total > 0 ? total : null);
              return null;
            }
            sink.add(chunk);
            if (total > 0) progress.value = (math.min(got, total), total);
          }
        } finally {
          await sink.close();
          progress.value = null;
        }
        if (got == 0) return null;
        part.renameSync(file.path);
        return file.path;
      } finally {
        client.close(force: true);
        if (part.existsSync()) part.deleteSync();
      }
    } catch (_) {
      return null;
    }
  }

  /// The file is too big to fetch whole for a look (known once [path] has answered null for it).
  static bool isBig(String id) => _big.containsKey(id);

  /// A too-big file opened for reading in pieces, and its type from its first 4 KB and last 64 KB. Null when it can't
  /// be had (offline, no Range support); asked again next time then. The pieces are kept in the cache folder.
  static Future<({RangeFile file, ResourceFileKind kind})?> remote(String id, {int? sizeBytes}) async {
    final had = _remotes[id];
    if (had != null) return had;
    final made = _openRemote(id, sizeBytes);
    _remotes[id] = made;
    final r = await made;
    if (r == null) _remotes.remove(id);
    return r;
  }

  static Future<({RangeFile file, ResourceFileKind kind})?> _openRemote(String id, int? sizeBytes) async {
    try {
      final hint = _big[id];
      final dir = '${(await getTemporaryDirectory()).path}/preview';
      final file = await RangeFile.open(
        // get_resource_url, never record_open: a look is not a download. Asked again when a signed URL has expired.
        sign: () async {
          final url = (await MaterialDownloadService.getDownloadInfo(id))?['url'];
          return url is String ? url : null;
        },
        cache: File('$dir/$id.range'),
        url: hint?.$1,
        expectedSize: hint?.$2 ?? sizeBytes,
        blockSize: _blockSize,
        budget: maxPreviewBytes,
      );
      if (file == null) return null;
      try {
        final head = await file.bytes(0, 4096);
        final tail = await file.bytes(file.size - 64 * 1024, file.size);
        return (file: file, kind: ResourceFileType.sniffParts(head, tail));
      } catch (_) {
        file.close();
        return null;
      }
    } catch (_) {
      return null;
    }
  }

  /// Page [index] of a too-big PDF, drawn from the pieces pdfium asks for.
  static Future<ui.Image?> remotePage(String id, int index) {
    final key = 'range:$id|$index';
    final hit = _pages.remove(key);
    if (hit != null) return _pages[key] = hit;
    final made = _renderRemote(id, index);
    _pages[key] = made;
    while (_pages.length > _keep) {
      _pages.remove(_pages.keys.first)?.then((i) => i?.dispose());
    }
    made.then((i) {
      if (i == null && _pages[key] == made) _pages.remove(key); // try again next time
    });
    return made;
  }

  static Future<ui.Image?> _renderRemote(String id, int index) async {
    try {
      final r = await remote(id);
      if (r == null || !r.kind.isPdf) return null;
      final doc = await _remoteDocs.putIfAbsent(
        id,
        () => PdfDocument.openCustom(
          read: r.file.read,
          fileSize: r.file.size,
          sourceName: 'range:$id',
          // Only the first page is loaded on open: loading them all would read most of the file.
          useProgressiveLoading: true,
        ).then<PdfDocument?>((d) => d, onError: (Object _) => null),
      );
      if (doc == null) {
        _remoteDocs.remove(id);
        return null;
      }
      if (index >= doc.pages.length) return null;
      if (!doc.pages[index].isLoaded) {
        // One loader at a time per document, one page per step (a zero time slice; the default 250 ms runs on into
        // pages nobody asked for once the early ones are cached), stopping once this page is in.
        final prior = _remoteLoading[id] ?? Future<void>.value();
        final next = prior.then(
          (_) => doc.loadPagesProgressively<void>(loadUnitDuration: Duration.zero, onPageLoadProgress: (loaded, total, _) => loaded <= index),
        );
        _remoteLoading[id] = next.catchError((Object _) {});
        await next;
      }
      final page = doc.pages[index];
      if (!page.isLoaded) return null;
      final h = (_width * page.height / page.width).round();
      final img = await page.render(width: _width, height: h, fullWidth: _width.toDouble(), fullHeight: h.toDouble(), backgroundColor: 0xffffffff);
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

  /// Open documents kept for the next page; each one holds PDFium memory, so only the last few resources' stay open.
  static const int _keepDocs = 4;

  static Future<PdfDocument?> _doc(String path, String version) {
    final had = _docs.remove(path);
    if (had != null && had.$1 == version) return (_docs[path] = had).$2; // most recent last
    had?.$2.then((d) => d?.dispose());
    final opened = PdfDocument.openFile(path).then<PdfDocument?>((d) => d, onError: (Object _) => null);
    _docs[path] = (version, opened);
    while (_docs.length > _keepDocs) {
      final old = _docs.remove(_docs.keys.first)!.$2;
      // closed a moment later, so a page render already under way on it can finish
      old.then((d) => Future<void>.delayed(const Duration(seconds: 10), () => d?.dispose()));
    }
    return opened;
  }

  static Future<ui.Image?> _render(String path, String version, int index) async {
    final kind = await ResourceFileType.of(File(path));
    if (kind.isPdf) return _renderPdf(path, version, index);
    if (index > 0) return null; // an image or QuickLook gives one face: the first page or slide
    try {
      Uint8List? bytes;
      if (kind.isImage) {
        bytes = await File(path).readAsBytes();
      } else if (kind.quickLookable && QuickLook.available) {
        final typed = await ResourceFileType.typedCopy(File(path), kind);
        bytes = await QuickLook.thumbnail(typed.path, w: _width, h: (_width * PlixC.cardThumbnailRatio).round());
      }
      if (bytes == null || bytes.isEmpty) return null;
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: _width);
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } catch (_) {
      return null;
    }
  }

  static Future<ui.Image?> _renderPdf(String path, String version, int index) async {
    try {
      final doc = await _doc(path, version);
      if (doc == null || index >= doc.pages.length) return null;
      final page = doc.pages[index];
      final h = (_width * page.height / page.width).round();
      final img = await page.render(width: _width, height: h, fullWidth: _width.toDouble(), fullHeight: h.toDouble(), backgroundColor: 0xffffffff);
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
