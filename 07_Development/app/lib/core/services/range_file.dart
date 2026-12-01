import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// A remote file read in pieces with HTTP Range requests, so a preview of a big file fetches only what it needs:
/// pdfium opening a PDF reads the header, the trailer and cross-reference table (at the end of a non-linearized file),
/// and the objects of the pages it draws, not the whole file. R2's signed URLs answer `Range` with 206 (checked
/// 2026-12-01 on the 19.3 MB "Bch 301 Prof Babalola").
///
/// Pieces are kept in a sparse cache file ([cache]) with a small `.blocks` sidecar saying which blocks it holds, so
/// memory stays flat and a second look costs nothing. A signed URL that has expired (403) is signed again once per
/// request through [sign]. Nothing past [budget] bytes is ever fetched: a read that would pass it fails instead.
///
/// Plain `dart:io`, no Flutter, so it runs in a host script too.
class RangeFile {
  RangeFile._(this.size, this.blockSize, this.budget, this._url, this._sign, this._raf, this._sidecar, this._have, this.timeout);

  /// Opens [cache] if it already holds this file (same [expectedSize] and block size), else asks for the first block
  /// to learn the size. Null when no URL can be had, the server ignores `Range`, or the network fails.
  static Future<RangeFile?> open({
    required Future<String?> Function() sign,
    required File cache,
    String? url,
    int? expectedSize,
    int blockSize = 128 * 1024,
    int budget = 12 * 1024 * 1024,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final sidecar = File('${cache.path}.blocks');
    try {
      final kept = _readSidecar(sidecar, blockSize);
      if (kept != null && (expectedSize == null || kept.$1 == expectedSize) && cache.existsSync()) {
        final raf = cache.openSync(mode: FileMode.append);
        return RangeFile._(kept.$1, blockSize, budget, url, sign, raf, sidecar, kept.$2, timeout);
      }
      if (sidecar.existsSync()) sidecar.deleteSync();
      if (cache.existsSync()) cache.deleteSync();

      // The first block tells the size (Content-Range) and is the file's head, which is wanted anyway.
      final probe = RangeFile._(0, blockSize, budget, url, sign, null, sidecar, {}, timeout);
      final first = await probe._get(0, blockSize - 1);
      probe._client.close(force: true);
      if (first == null) return null;
      cache.parent.createSync(recursive: true);
      final raf = cache.openSync(mode: FileMode.write);
      final file = RangeFile._(first.total, blockSize, budget, probe._url, sign, raf, sidecar, {}, timeout)
        ..bytesFetched = first.bytes.length
        ..requests = probe.requests;
      file._put(0, first.bytes, 0, 0);
      return file;
    } catch (_) {
      return null;
    }
  }

  /// The file's length in bytes.
  final int size;
  final int blockSize;
  final int budget;
  final Duration timeout;

  /// Bytes and requests this object has fetched (not counting what the cache already held).
  int bytesFetched = 0;
  int requests = 0;

  String? _url;
  final Future<String?> Function() _sign;
  RandomAccessFile? _raf;
  final File _sidecar;
  final Set<int> _have;
  final Map<int, Future<void>> _coming = {};
  HttpClient? _http;
  bool _closed = false;

  HttpClient get _client => _http ??= HttpClient()..connectionTimeout = timeout;

  /// Bytes [start, end) of the file.
  Future<Uint8List> bytes(int start, int end) async {
    start = start.clamp(0, size);
    end = end.clamp(start, size);
    final out = Uint8List(end - start);
    await read(out, start, out.length);
    return out;
  }

  /// pdfium's read callback ([PdfDocument.openCustom]): fills [buffer] with [length] bytes from [position].
  Future<int> read(Uint8List buffer, int position, int length) async {
    if (_closed) throw StateError('closed');
    final n = math.min(length, size - position);
    if (n <= 0) return 0;
    await _ensure(position ~/ blockSize, (position + n - 1) ~/ blockSize);
    final raf = _raf!;
    raf.setPositionSync(position);
    var got = 0;
    while (got < n) {
      final r = raf.readIntoSync(buffer, got, n);
      if (r <= 0) throw const FileSystemException('short read');
      got += r;
    }
    return n;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _http?.close(force: true);
    try {
      _raf?.closeSync();
    } catch (_) {}
    _raf = null;
  }

  Future<void> _ensure(int first, int last) async {
    final waits = <Future<void>>[];
    var b = first;
    while (b <= last) {
      if (_have.contains(b)) {
        b++;
        continue;
      }
      final coming = _coming[b];
      if (coming != null) {
        waits.add(coming);
        b++;
        continue;
      }
      // One request for the whole missing run.
      var e = b;
      while (e + 1 <= last && !_have.contains(e + 1) && !_coming.containsKey(e + 1)) {
        e++;
      }
      final run = _fetch(b, e);
      for (var k = b; k <= e; k++) {
        _coming[k] = run;
      }
      waits.add(run.whenComplete(() {
        for (var k = b; k <= e; k++) {
          _coming.remove(k);
        }
      }));
      b = e + 1;
    }
    await Future.wait(waits);
  }

  Future<void> _fetch(int firstBlock, int lastBlock) async {
    final start = firstBlock * blockSize;
    final end = math.min((lastBlock + 1) * blockSize, size) - 1;
    if (bytesFetched + end - start + 1 > budget) throw StateError('over the preview budget');
    final got = await _get(start, end);
    if (got == null || got.bytes.length != end - start + 1) throw const HttpException('range not served');
    bytesFetched += got.bytes.length;
    if (_closed) return;
    _put(start, got.bytes, firstBlock, lastBlock);
  }

  void _put(int offset, Uint8List data, int firstBlock, int lastBlock) {
    final raf = _raf!;
    raf.setPositionSync(offset);
    raf.writeFromSync(data);
    raf.flushSync();
    for (var k = firstBlock; k <= lastBlock; k++) {
      _have.add(k);
    }
    // Written after the data, so a block named in the sidecar is always on disk.
    try {
      _sidecar.writeAsStringSync('v1 $size $blockSize\n${(_have.toList()..sort()).join(',')}', flush: true);
    } catch (_) {}
  }

  /// GET bytes [start, end] (inclusive). Signs again once on 400/401/403, the answer R2 gives an expired URL. Null
  /// when the server sends the whole file (no `Range` support) or no URL can be had.
  Future<({Uint8List bytes, int total})?> _get(int start, int end) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      final url = _url ??= await _sign();
      if (url == null) return null;
      requests++;
      final req = await _client.getUrl(Uri.parse(url)).timeout(timeout);
      req.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-$end');
      final res = await req.close().timeout(timeout);
      if (res.statusCode == HttpStatus.partialContent) {
        final total = int.tryParse(RegExp(r'/(\d+)$').firstMatch(res.headers.value(HttpHeaders.contentRangeHeader) ?? '')?.group(1) ?? '');
        final b = BytesBuilder(copy: false);
        await res.timeout(timeout).forEach(b.add);
        if (total == null) return null;
        return (bytes: b.takeBytes(), total: total);
      }
      if (res.statusCode == HttpStatus.ok) {
        // The whole file is on its way: drop the connection rather than pull it all for a look.
        _http?.close(force: true);
        _http = null;
        return null;
      }
      await res.drain<void>().catchError((_) {});
      final expired = res.statusCode == HttpStatus.forbidden || res.statusCode == HttpStatus.unauthorized || res.statusCode == HttpStatus.badRequest;
      if (!expired) return null;
      _url = null; // sign again
    }
    return null;
  }

  static (int, Set<int>)? _readSidecar(File sidecar, int blockSize) {
    try {
      if (!sidecar.existsSync()) return null;
      final lines = sidecar.readAsStringSync().split('\n');
      final head = lines.first.split(' ');
      if (head.length != 3 || head[0] != 'v1' || int.parse(head[2]) != blockSize) return null;
      final size = int.parse(head[1]);
      final have = <int>{
        if (lines.length > 1)
          for (final s in lines[1].split(','))
            if (s.isNotEmpty) int.parse(s),
      };
      return (size, have);
    } catch (_) {
      return null;
    }
  }
}
