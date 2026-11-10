import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'pdf_engine.dart';

class StandardPdfEngine implements PdfEngine {
  @override
  Future<int> appendJpegPages({
    required String pdfPath,
    required List<String> jpegPaths,
  }) async {
    final pdf = pw.Document();
    for (final path in jpegPaths) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final image = pw.MemoryImage(bytes);
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (context) => pw.FullPage(
              ignoreMargins: true,
              child: pw.Image(image, fit: pw.BoxFit.contain),
            ),
          ),
        );
      }
    }
    final file = File(pdfPath);
    await file.writeAsBytes(await pdf.save());
    return jpegPaths.length;
  }

  @override
  Future<void> createFromJpegs({
    required String outPath,
    required List<String> jpegPaths,
  }) async {
    final pdf = pw.Document();
    for (final path in jpegPaths) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final image = pw.MemoryImage(bytes);
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (context) => pw.FullPage(
              ignoreMargins: true,
              child: pw.Image(image, fit: pw.BoxFit.contain),
            ),
          ),
        );
      } else {
        // Fallback placeholder note page
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (context) => pw.Center(
              child: pw.Text('Plix Class Note Page', style: const pw.TextStyle(fontSize: 24)),
            ),
          ),
        );
      }
    }
    final file = File(outPath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(await pdf.save());
  }

  @override
  Future<void> snapshot({required String pdfPath, required String outPath}) async {
    final source = File(pdfPath);
    if (await source.exists()) {
      await source.copy(outPath);
    }
  }

  @override
  Future<PdfInspection> inspect(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      return const PdfInspection(pageCount: 0, sizeBytes: 0, problem: PdfProblem.damaged);
    }
    final size = await file.length();
    if (size > 50 * 1024 * 1024) {
      return PdfInspection(pageCount: 0, sizeBytes: size, problem: PdfProblem.tooLarge);
    }
    return PdfInspection(pageCount: 1, sizeBytes: size, problem: PdfProblem.none);
  }
}

