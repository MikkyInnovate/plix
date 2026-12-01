import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/drive_link.dart';

void main() {
  const id = '1AbCdEfGhIjKlMnOpQrStUvWxYz_0123-';

  group('DriveLink.parse accepts files', () {
    final cases = <String, DriveLink>{
      'https://drive.google.com/file/d/$id/view': const DriveLink(id, DriveLinkKind.file),
      'https://drive.google.com/file/d/$id/view?usp=sharing': const DriveLink(id, DriveLinkKind.file),
      'https://drive.google.com/file/d/$id/view?usp=drive_link': const DriveLink(id, DriveLinkKind.file),
      'https://drive.google.com/file/d/$id': const DriveLink(id, DriveLinkKind.file),
      'https://drive.google.com/file/d/$id/edit': const DriveLink(id, DriveLinkKind.file),
      'https://drive.google.com/file/u/0/d/$id/view': const DriveLink(id, DriveLinkKind.file),
      'drive.google.com/file/d/$id/view': const DriveLink(id, DriveLinkKind.file),
      'http://drive.google.com/file/d/$id/view': const DriveLink(id, DriveLinkKind.file),
      'HTTPS://DRIVE.GOOGLE.COM/file/d/$id/view': const DriveLink(id, DriveLinkKind.file),
      '  https://drive.google.com/file/d/$id/view  ': const DriveLink(id, DriveLinkKind.file),
      'https://drive.google.com/uc?id=$id': const DriveLink(id, DriveLinkKind.file),
      'https://drive.google.com/uc?export=download&id=$id': const DriveLink(id, DriveLinkKind.file),
      'https://drive.usercontent.google.com/download?id=$id&export=download': const DriveLink(id, DriveLinkKind.file),
      'https://docs.google.com/uc?id=$id': const DriveLink(id, DriveLinkKind.file),
      'https://docs.google.com/file/d/$id/edit': const DriveLink(id, DriveLinkKind.file),
      'https://drive.google.com/open?id=$id': const DriveLink(id, DriveLinkKind.file, ambiguous: true),
      'https://drive.google.com/file/d/$id/view?resourcekey=0-abcDEF': const DriveLink(id, DriveLinkKind.file, resourceKey: '0-abcDEF'),
    };
    cases.forEach((input, expected) => test(input, () => expect(DriveLink.parse(input), expected)));
  });

  group('DriveLink.parse accepts Google Docs, Slides and Sheets', () {
    final cases = <String, DriveLink>{
      'https://docs.google.com/document/d/$id/edit': const DriveLink(id, DriveLinkKind.document),
      'https://docs.google.com/document/d/$id/edit?usp=sharing': const DriveLink(id, DriveLinkKind.document),
      'https://docs.google.com/document/u/0/d/$id/edit': const DriveLink(id, DriveLinkKind.document),
      'https://docs.google.com/document/d/$id': const DriveLink(id, DriveLinkKind.document),
      'https://docs.google.com/presentation/d/$id/edit#slide=id.p': const DriveLink(id, DriveLinkKind.presentation),
      'https://docs.google.com/presentation/d/$id/view': const DriveLink(id, DriveLinkKind.presentation),
      'https://docs.google.com/spreadsheets/d/$id/edit#gid=0': const DriveLink(id, DriveLinkKind.spreadsheet),
      'docs.google.com/spreadsheets/d/$id/edit': const DriveLink(id, DriveLinkKind.spreadsheet),
    };
    cases.forEach((input, expected) => test(input, () => expect(DriveLink.parse(input), expected)));
  });

  group('DriveLink.parse accepts folders', () {
    final cases = <String, DriveLink>{
      'https://drive.google.com/drive/folders/$id': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/drive/folders/$id?usp=sharing': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/drive/folders/$id?usp=drive_link': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/drive/u/0/folders/$id': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/drive/u/1/folders/$id?usp=sharing': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/drive/mobile/folders/$id': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/drive/folders/$id/': const DriveLink(id, DriveLinkKind.folder),
      'drive.google.com/drive/folders/$id': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/folderview?id=$id': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/embeddedfolderview?id=$id#list': const DriveLink(id, DriveLinkKind.folder),
      'https://drive.google.com/drive/folders/$id?resourcekey=0-xyz': const DriveLink(id, DriveLinkKind.folder, resourceKey: '0-xyz'),
    };
    cases.forEach((input, expected) => test(input, () => expect(DriveLink.parse(input), expected)));
  });

  group('DriveLink.parse refuses', () {
    for (final input in [
      '',
      'enzymes',
      'CSC 201 past questions',
      'https://drive.google.com/',
      'https://drive.google.com/drive/my-drive',
      'https://drive.google.com/drive/folders/',
      'https://drive.google.com/file/d/short/view',
      'https://drive.google.com/open',
      'https://docs.google.com/forms/d/$id/viewform',
      'https://docs.google.com/document/d/',
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      'https://evil.example.com/file/d/$id/view',
      'https://drive.google.com.evil.com/file/d/$id/view',
      'ftp://drive.google.com/file/d/$id/view',
      'https://drive.google.com/file/d/$id/view extra words',
    ]) {
      test('"$input"', () => expect(DriveLink.parse(input), isNull));
    }
  });

  group('DriveLink.find', () {
    test('finds a link inside text', () {
      expect(DriveLink.find('Notes for CSC 201: https://drive.google.com/file/d/$id/view?usp=sharing thanks!'), const DriveLink(id, DriveLinkKind.file));
    });
    test('strips surrounding punctuation', () {
      expect(DriveLink.find('(https://drive.google.com/drive/folders/$id).'), const DriveLink(id, DriveLinkKind.folder));
    });
    test('null without one', () => expect(DriveLink.find('no link here https://example.com'), isNull));
  });

  group('DriveLink.url', () {
    test('file', () => expect(const DriveLink(id, DriveLinkKind.file).url, 'https://drive.google.com/file/d/$id/view'));
    test('folder with resource key', () {
      expect(const DriveLink(id, DriveLinkKind.folder, resourceKey: '0-a').url, 'https://drive.google.com/drive/folders/$id?resourcekey=0-a');
    });
    test('open?id stays ambiguous', () {
      final l = DriveLink.parse(const DriveLink(id, DriveLinkKind.file, ambiguous: true).url);
      expect(l, const DriveLink(id, DriveLinkKind.file, ambiguous: true));
    });
    test('doc round-trips', () {
      for (final k in [DriveLinkKind.document, DriveLinkKind.presentation, DriveLinkKind.spreadsheet, DriveLinkKind.folder, DriveLinkKind.file]) {
        expect(DriveLink.parse(DriveLink(id, k).url), DriveLink(id, k));
      }
    });
    test('export segments', () {
      expect(DriveLinkKind.document.exportSegment, 'document');
      expect(DriveLinkKind.presentation.exportSegment, 'presentation');
      expect(DriveLinkKind.spreadsheet.exportSegment, 'spreadsheets');
      expect(DriveLinkKind.file.exportSegment, isNull);
      expect(DriveLinkKind.folder.exportSegment, isNull);
    });
  });
}
