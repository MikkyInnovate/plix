import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// "Upload all kinds of docs, not just PDF" (Mikky, 2026-12-01): Word, PowerPoint, Excel, Keynote, Pages, Numbers,
/// RTF, text, HTML and CSV become a PDF on the iPhone, then go through the ordinary PDF import (S21).
///
/// The work is native, in "plix/convert" (ios/Runner/AppDelegate.swift, DocumentPdfConverter): iOS's own WebKit draws
/// the file (Office and iWork through the converter QuickLook and Safari use) in an offscreen web view, and UIKit's
/// print renderer cuts it into A4 pages; a presentation's slides become one page each, at the slide's size. No server,
/// no AI, nothing leaves the phone. Android has no such converter: [available] is false there and callers refuse
/// politely.
enum ConvertProblem {
  /// Not a type Plix converts, or iOS can't draw it.
  unsupported,

  /// iOS tried and failed (a damaged or password-locked file, or nothing drawn).
  failed,

  /// Took longer than 30 s.
  timeout,

  /// Not on this platform (Android, web, tests without a fake).
  unavailable,
}

class DocumentConvertException implements Exception {
  const DocumentConvertException(this.problem, [this.detail]);
  final ConvertProblem problem;
  final String? detail;

  @override
  String toString() => 'DocumentConvertException($problem${detail == null ? '' : ': $detail'})';
}

/// What a convertible file is, for the progress copy ("Converting your slides…").
enum ConvertKind {
  document('Converting your document…'),
  slides('Converting your slides…'),
  sheet('Converting your spreadsheet…');

  const ConvertKind(this.progressLabel);
  final String progressLabel;
}

class DocumentConverter {
  const DocumentConverter({MethodChannel channel = _channel, bool? available}) : _ch = channel, _available = available;

  static const MethodChannel _channel = MethodChannel('plix/convert');

  /// Tests set this to pretend the platform has (or hasn't) a converter. Null: iOS only.
  @visibleForTesting
  static bool? debugAvailable;

  final MethodChannel _ch;
  final bool? _available;

  /// The extensions the iOS converter takes (kept in step with DocumentPdfConverter.supported in AppDelegate.swift).
  static const extensions = {
    'doc', 'docx', 'ppt', 'pptx', 'pps', 'ppsx', 'xls', 'xlsx', 'key', 'pages', 'numbers', //
    'rtf', 'txt', 'text', 'html', 'htm', 'csv',
  };

  static const _slides = {'ppt', 'pptx', 'pps', 'ppsx', 'key'};
  static const _sheets = {'xls', 'xlsx', 'numbers', 'csv'};

  /// This platform can convert (iOS).
  static bool get platformAvailable => debugAvailable ?? (!kIsWeb && Platform.isIOS);

  bool get available => _available ?? platformAvailable;

  /// The lower-case extension of [name] ("Week 3.PPTX" → "pptx"); '' when there's none.
  static String extensionOf(String name) {
    final base = name.split(RegExp(r'[/\\]')).last;
    final dot = base.lastIndexOf('.');
    return dot <= 0 ? '' : base.substring(dot + 1).toLowerCase();
  }

  /// [name] (a file name or path) is a type Plix converts.
  static bool convertible(String name) => extensions.contains(extensionOf(name));

  static ConvertKind kindOf(String name) {
    final ext = extensionOf(name);
    if (_slides.contains(ext)) return ConvertKind.slides;
    if (_sheets.contains(ext)) return ConvertKind.sheet;
    return ConvertKind.document;
  }

  /// Converts [path] (its extension says what it is) into a PDF at [outPath]; returns the page count. [path] is only
  /// read. Throws [DocumentConvertException].
  Future<int> toPdf(String path, String outPath) async {
    if (!available) throw const DocumentConvertException(ConvertProblem.unavailable);
    if (!convertible(path)) throw const DocumentConvertException(ConvertProblem.unsupported);
    try {
      final r = await _ch.invokeMapMethod<String, Object?>('toPdf', {'path': path, 'outPath': outPath});
      final pages = (r?['pages'] as num?)?.toInt() ?? 0;
      if (pages <= 0 || !File(outPath).existsSync()) throw const DocumentConvertException(ConvertProblem.failed, 'no pages');
      return pages;
    } on PlatformException catch (e) {
      throw DocumentConvertException(
        switch (e.code) {
          'unsupported' => ConvertProblem.unsupported,
          'timeout' => ConvertProblem.timeout,
          _ => ConvertProblem.failed,
        },
        e.message,
      );
    } on MissingPluginException {
      throw const DocumentConvertException(ConvertProblem.unavailable);
    }
  }
}
