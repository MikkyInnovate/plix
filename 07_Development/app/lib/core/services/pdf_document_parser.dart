import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';

/// Represents a parsed page from a PDF document.
class PdfPageContent {
  const PdfPageContent({
    required this.pageNumber,
    required this.title,
    required this.paragraphs,
    this.imageBytes,
  });

  final int pageNumber;
  final String title;
  final List<String> paragraphs;
  final Uint8List? imageBytes;

  bool get hasContent => paragraphs.isNotEmpty || imageBytes != null;
}

/// Robust, pure-Dart PDF document parser that extracts readable text,
/// paragraphs, section titles, and embedded images from PDF files
/// without requiring any native plugins or platform views.
class PdfDocumentParser {
  /// Parses a PDF file and returns a list of pages with extracted content.
  static Future<List<PdfPageContent>> parseFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      return parseBytes(bytes);
    } catch (e) {
      debugPrint('Error parsing PDF file: $e');
      return [];
    }
  }

  /// Parses raw PDF bytes and extracts structured page content.
  static List<PdfPageContent> parseBytes(Uint8List bytes) {
    if (bytes.length < 10) return [];

    // Verify PDF header %PDF-
    if (bytes[0] != 0x25 || bytes[1] != 0x50 || bytes[2] != 0x44 || bytes[3] != 0x46) {
      return [];
    }

    // 1. Extract all stream blocks
    final streams = _extractStreams(bytes);

    // 2. Separate streams into page text streams and embedded image streams
    final textPages = <List<String>>[];
    final imagePages = <Uint8List>[];

    for (final stream in streams) {
      // Check if stream is a JPEG image (0xFFD8 ... 0xFFD9)
      if (_isJpeg(stream.bytes)) {
        imagePages.add(stream.bytes);
        continue;
      }

      // Check if it's a content stream (either plain text or decompressed FlateDecode)
      Uint8List? decompressedBytes;
      if (stream.isFlate) {
        try {
          decompressedBytes = Uint8List.fromList(
            ZLibDecoder().decodeBytes(stream.bytes, verify: false),
          );
        } catch (_) {
          // Some PDFs use raw deflate without zlib header
          try {
            decompressedBytes = Uint8List.fromList(
              Deflate(stream.bytes).getBytes(),
            );
          } catch (_) {}
        }
      } else {
        decompressedBytes = stream.bytes;
      }

      if (decompressedBytes != null && decompressedBytes.isNotEmpty) {
        final textLines = _extractTextFromContentStream(decompressedBytes);
        if (textLines.isNotEmpty) {
          textPages.add(textLines);
        }
      }
    }

    // 3. Construct pages
    final pages = <PdfPageContent>[];
    final totalCount = textPages.length > imagePages.length
        ? textPages.length
        : (imagePages.isNotEmpty ? imagePages.length : 1);

    for (int i = 0; i < totalCount; i++) {
      final pageNum = i + 1;
      final lines = i < textPages.length ? textPages[i] : <String>[];
      final img = i < imagePages.length ? imagePages[i] : null;

      String pageTitle = '';
      List<String> paragraphs = [];

      if (lines.isNotEmpty) {
        pageTitle = lines.first;
        paragraphs = lines.skip(1).toList();
      } else {
        pageTitle = 'Page $pageNum';
      }

      pages.add(PdfPageContent(
        pageNumber: pageNum,
        title: pageTitle,
        paragraphs: paragraphs,
        imageBytes: img,
      ));
    }

    // If no text or images were found, try fallback text extraction from entire binary
    if (pages.isEmpty || pages.every((p) => p.paragraphs.isEmpty && p.imageBytes == null)) {
      final fallbackLines = _fallbackStringExtraction(bytes);
      if (fallbackLines.isNotEmpty) {
        const perPage = 10;
        final count = (fallbackLines.length / perPage).ceil().clamp(1, 20);
        for (int i = 0; i < count; i++) {
          final chunk = fallbackLines.skip(i * perPage).take(perPage).toList();
          pages.add(PdfPageContent(
            pageNumber: i + 1,
            title: chunk.first,
            paragraphs: chunk.skip(1).toList(),
          ));
        }
      }
    }

    return pages;
  }

  /// Extracts stream chunks from PDF binary with their dictionary attributes.
  static List<_PdfStream> _extractStreams(Uint8List bytes) {
    final streams = <_PdfStream>[];
    final len = bytes.length;
    int idx = 0;

    final streamPattern = [0x73, 0x74, 0x72, 0x65, 0x61, 0x6D]; // "stream"
    final endstreamPattern = [0x65, 0x6E, 0x64, 0x73, 0x74, 0x72, 0x65, 0x61, 0x6D]; // "endstream"

    while (idx < len - 20) {
      // Find "stream"
      final streamPos = _indexOf(bytes, streamPattern, idx);
      if (streamPos == -1) break;

      // Check preceding dictionary for /FlateDecode or /Filter
      final dictStart = streamPos > 400 ? streamPos - 400 : 0;
      final dictStr = latin1.decode(bytes.sublist(dictStart, streamPos), allowInvalid: true);
      final isFlate = dictStr.contains('/FlateDecode');

      // Skip stream delimiter (\r\n or \n)
      int contentStart = streamPos + 6;
      if (contentStart < len && bytes[contentStart] == 0x0D) contentStart++;
      if (contentStart < len && bytes[contentStart] == 0x0A) contentStart++;

      // Find "endstream"
      final endPos = _indexOf(bytes, endstreamPattern, contentStart);
      if (endPos == -1) break;

      int contentEnd = endPos;
      if (contentEnd > contentStart && bytes[contentEnd - 1] == 0x0A) contentEnd--;
      if (contentEnd > contentStart && bytes[contentEnd - 1] == 0x0D) contentEnd--;

      if (contentEnd > contentStart) {
        streams.add(_PdfStream(
          bytes: bytes.sublist(contentStart, contentEnd),
          isFlate: isFlate,
        ));
      }

      idx = endPos + 9;
    }

    return streams;
  }

  /// Extracts text lines and paragraphs from a decoded PDF content stream.
  static List<String> _extractTextFromContentStream(Uint8List bytes) {
    final lines = <String>[];
    final str = latin1.decode(bytes, allowInvalid: true);

    // Matches both Tj and TJ in sequential order of appearance in the stream
    final tokenRegex = RegExp(r'(?:\[(.*?)\]\s*TJ|\(([^)]*)\)\s*(?:Tj|\x27|\x22)|<([0-9a-fA-F]+)>\s*Tj)', dotAll: true);

    for (final match in tokenRegex.allMatches(str)) {
      final tjArray = match.group(1);
      final tjString = match.group(2);
      final hexString = match.group(3);

      if (tjArray != null) {
        final buf = StringBuffer();
        final innerRegex = RegExp(r'(?:\((.*?)\)|(-?\d+(?:\.\d+)?))');
        for (final innerMatch in innerRegex.allMatches(tjArray)) {
          final text = innerMatch.group(1);
          final spacing = innerMatch.group(2);
          if (text != null) {
            buf.write(_unescapePdfString(text));
          } else if (spacing != null) {
            final val = double.tryParse(spacing) ?? 0.0;
            if (val <= -120) {
              // Kerning of -120 or lower indicates a word space in most PDF fonts
              buf.write(' ');
            }
          }
        }
        final result = buf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
        if (result.length >= 2 && !_isControlOrGarbage(result)) {
          lines.add(result);
        }
      } else if (tjString != null) {
        final text = _unescapePdfString(tjString).replaceAll(RegExp(r'\s+'), ' ').trim();
        if (text.length >= 2 && !_isControlOrGarbage(text)) {
          lines.add(text);
        }
      } else if (hexString != null) {
        final decoded = _decodeHexString(hexString).replaceAll(RegExp(r'\s+'), ' ').trim();
        if (decoded.length >= 2 && !_isControlOrGarbage(decoded)) {
          lines.add(decoded);
        }
      }
    }

    return lines;
  }

  /// Unescapes PDF string characters: \), \(, \\, \n, \r, \t, etc.
  static String _unescapePdfString(String input) {
    return input
        .replaceAll(r'\(', '(')
        .replaceAll(r'\)', ')')
        .replaceAll(r'\\', r'\')
        .replaceAll(r'\n', '\n')
        .replaceAll(r'\r', '')
        .replaceAll(r'\t', ' ');
  }

  /// Decodes ASCII hex string (<48656C6C6F>)
  static String _decodeHexString(String hex) {
    final buffer = StringBuffer();
    for (int i = 0; i < hex.length - 1; i += 2) {
      final part = hex.substring(i, i + 2);
      final byte = int.tryParse(part, radix: 16);
      if (byte != null && byte >= 32 && byte < 127) {
        buffer.writeCharCode(byte);
      }
    }
    return buffer.toString();
  }

  /// Checks if extracted text is binary control or unprintable garbage
  static bool _isControlOrGarbage(String text) {
    if (text.startsWith('/Font') || text.startsWith('/ProcSet')) return true;
    int unprintable = 0;
    for (final rune in text.runes) {
      if (rune < 32 && rune != 10 && rune != 9) unprintable++;
    }
    return unprintable > text.length * 0.3;
  }


  /// Fallback string extraction for PDFs with non-standard stream structures
  static List<String> _fallbackStringExtraction(Uint8List bytes) {
    final raw = latin1.decode(bytes, allowInvalid: true);
    final lines = <String>[];
    final regex = RegExp(r'\(([^)]{4,180})\)');

    for (final match in regex.allMatches(raw)) {
      final candidate = _unescapePdfString(match.group(1) ?? '').trim();
      if (candidate.length >= 4 &&
          !candidate.startsWith('%') &&
          !candidate.contains('ObjStm') &&
          !_isControlOrGarbage(candidate)) {
        lines.add(candidate);
        if (lines.length >= 80) break;
      }
    }

    return lines;
  }

  static bool _isJpeg(Uint8List bytes) {
    return bytes.length > 100 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[bytes.length - 2] == 0xFF &&
        bytes[bytes.length - 1] == 0xD9;
  }

  static int _indexOf(Uint8List source, List<int> pattern, int start) {
    final patternLen = pattern.length;
    final limit = source.length - patternLen;
    for (int i = start; i <= limit; i++) {
      bool found = true;
      for (int j = 0; j < patternLen; j++) {
        if (source[i + j] != pattern[j]) {
          found = false;
          break;
        }
      }
      if (found) return i;
    }
    return -1;
  }
}

class _PdfStream {
  const _PdfStream({required this.bytes, required this.isFlate});
  final Uint8List bytes;
  final bool isFlate;
}
