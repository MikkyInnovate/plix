import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';

// The text of a PowerPoint or Word file, read in pure Dart. S33 used it for "Study Notes", retired on 2026-12-01 (Mikky:
// "some are unable to extract"); Office files now open in QuickLook (iPhone) or the file card. Kept, not wired to any
// screen, for a later feature (search inside a deck, a summary) that wants the words.

/// Parsed presentation slide from PPTX or DOCX study material
class PresentationSlide {
  const PresentationSlide({
    required this.slideNumber,
    required this.title,
    required this.bulletPoints,
  });

  final int slideNumber;
  final String title;
  final List<String> bulletPoints;
}

/// The slides of a PPTX (title + bullets per slide), or a DOCX cut into six-paragraph pages. Empty if neither parses.
List<PresentationSlide> extractSlidesFromArchive(Uint8List bytes) {
  try {
    final archive = ZipDecoder().decodeBytes(bytes);

    // 1. Check PPTX slides
    final slideFiles = archive.files
        .where((f) => f.name.startsWith('ppt/slides/slide') && f.name.endsWith('.xml'))
        .toList();

    if (slideFiles.isNotEmpty) {
      slideFiles.sort((a, b) {
        final numA = int.tryParse(RegExp(r'slide(\d+)\.xml').firstMatch(a.name)?.group(1) ?? '0') ?? 0;
        final numB = int.tryParse(RegExp(r'slide(\d+)\.xml').firstMatch(b.name)?.group(1) ?? '0') ?? 0;
        return numA.compareTo(numB);
      });

      final slides = <PresentationSlide>[];
      final textRegex = RegExp(r'<a:t[^>]*>(.*?)</a:t>');
      final pRegex = RegExp(r'<a:p[^>]*>.*?</a:p>', dotAll: true);

      for (int i = 0; i < slideFiles.length; i++) {
        final file = slideFiles[i];
        final contentStr = utf8.decode(file.content as List<int>, allowMalformed: true);
        final paragraphs = <String>[];

        for (final pMatch in pRegex.allMatches(contentStr)) {
          final pXml = pMatch.group(0) ?? '';
          final textSegments = textRegex
              .allMatches(pXml)
              .map((m) => m.group(1) ?? '')
              .where((s) => s.trim().isNotEmpty)
              .join(' ');
          if (textSegments.trim().isNotEmpty) {
            paragraphs.add(textSegments.trim());
          }
        }

        String slideTitle = '';
        List<String> bullets = [];
        if (paragraphs.isNotEmpty) {
          slideTitle = paragraphs.first;
          bullets = paragraphs.skip(1).toList();
        } else {
          slideTitle = 'Slide ${i + 1}';
        }

        slides.add(PresentationSlide(
          slideNumber: i + 1,
          title: slideTitle,
          bulletPoints: bullets,
        ));
      }
      return slides;
    }

    // 2. Check DOCX document
    final docFile = archive.files.firstWhere(
      (f) => f.name == 'word/document.xml',
      orElse: () => ArchiveFile('', 0, []),
    );
    if (docFile.content.isNotEmpty) {
      final contentStr = utf8.decode(docFile.content as List<int>, allowMalformed: true);
      final pRegex = RegExp(r'<w:p[^>]*>.*?</w:p>', dotAll: true);
      final textRegex = RegExp(r'<w:t[^>]*>(.*?)</w:t>');

      final paragraphs = <String>[];
      for (final pMatch in pRegex.allMatches(contentStr)) {
        final pXml = pMatch.group(0) ?? '';
        final textSegments = textRegex
            .allMatches(pXml)
            .map((m) => m.group(1) ?? '')
            .where((s) => s.trim().isNotEmpty)
            .join('');
        if (textSegments.trim().isNotEmpty) {
          paragraphs.add(textSegments.trim());
        }
      }

      final pages = <PresentationSlide>[];
      const perPage = 6;
      for (int i = 0; i < paragraphs.length; i += perPage) {
        final chunk = paragraphs.skip(i).take(perPage).toList();
        pages.add(PresentationSlide(
          slideNumber: pages.length + 1,
          title: chunk.first,
          bulletPoints: chunk.skip(1).toList(),
        ));
      }
      return pages;
    }
  } catch (e) {
    debugPrint('Error parsing presentation archive: $e');
  }
  return [];
}
