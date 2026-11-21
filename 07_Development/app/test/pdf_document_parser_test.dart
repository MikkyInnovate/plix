import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/pdf_document_parser.dart';

void main() {
  group('PdfDocumentParser tests', () {
    test('Correctly rejects non-PDF binary', () {
      final nonPdf = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
      final pages = PdfDocumentParser.parseBytes(nonPdf);
      expect(pages, isEmpty);
    });

    test('Parses uncompressed PDF text stream', () {
      final content = '''
%PDF-1.4
1 0 obj
<< /Length 60 >>
stream
BT
/F1 14 Tf
(Neuroanatomy of the Brainstem) Tj
T*
[(Cranial) -10 ( ) 20 (Nerves) -5 ( ) 10 (Overview)] TJ
ET
endstream
endobj
%%EOF
''';
      final bytes = Uint8List.fromList(latin1.encode(content));
      final pages = PdfDocumentParser.parseBytes(bytes);
      expect(pages, isNotEmpty);
      expect(pages.first.title, contains('Neuroanatomy of the Brainstem'));
      expect(pages.first.paragraphs.any((p) => p.contains('Cranial Nerves Overview')), isTrue);
    });

    test('Parses FlateDecode compressed PDF text stream', () {
      final rawStream = '''
BT
/F2 16 Tf
(Clinical Neuroanatomy 310) Tj
T*
[(Module) -10 ( ) 15 (1:) -5 ( ) 10 (Cerebral) -10 ( ) 10 (Hemispheres)] TJ
ET
''';
      final compressed = Uint8List.fromList(ZLibEncoder().encode(latin1.encode(rawStream)));

      final before = latin1.encode('''
%PDF-1.5
2 0 obj
<< /Length ${compressed.length} /Filter /FlateDecode >>
stream
''');
      final after = latin1.encode('''
endstream
endobj
%%EOF
''');

      final pdfBytes = Uint8List.fromList([...before, ...compressed, ...after]);
      final pages = PdfDocumentParser.parseBytes(pdfBytes);
      expect(pages, isNotEmpty);
      expect(pages.first.title, contains('Clinical Neuroanatomy 310'));
      expect(pages.first.paragraphs.any((p) => p.contains('Cerebral Hemispheres')), isTrue);
    });

    test('Reassembles fragmented PDF tokens into clean sentences and paragraphs', () {
      final tokens = [
        'THE',
        'SCROTUM',
        r'(scrotal sac\)',
        'It is formed of pigmented skin.',
        'It has two compartments, each',
        'containing one',
        'testis',
        ', one',
        'epididymis',
        'and the testicular end of the',
        'spermatic',
        'cord',
        'It is a thin layer',
      ];

      final structured = PdfDocumentParser.structurePageContent(tokens, 4);

      expect(structured.title, equals('THE SCROTUM (scrotal sac)'));
      expect(structured.paragraphs, hasLength(3));
      expect(structured.paragraphs[0], equals('It is formed of pigmented skin.'));
      expect(
        structured.paragraphs[1],
        equals('It has two compartments, each containing one testis, one epididymis and the testicular end of the spermatic cord'),
      );
      expect(structured.paragraphs[2], equals('It is a thin layer'));
    });
  });
}
