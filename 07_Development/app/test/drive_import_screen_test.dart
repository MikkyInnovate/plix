// "From Google Drive" screen, offline: a fake DriveImport hands back fixture data. Nothing here talks to Google.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plix/core/services/drive_import.dart';
import 'package:plix/core/services/drive_link.dart';
import 'package:plix/core/session.dart';
import 'package:plix/features/capture/drive_import_screen.dart';
import 'package:plix_design_system/plix_design_system.dart';

class _FakeDrive extends DriveImport {
  _FakeDrive({this.folder, this.problem});
  final DriveFolder? folder;
  final DriveProblem? problem;

  @override
  Future<DriveFolder> listFolder(DriveLink link) async {
    if (problem != null) throw DriveImportException(problem!);
    return folder!;
  }

  @override
  Future<DriveDownload> download(DriveLink link,
      {required Directory into, String? nameHint, int? maxBytes, void Function(int received, int? total)? onProgress}) async {
    throw DriveImportException(problem ?? DriveProblem.failed);
  }
}

DriveEntry _e(String id, String name, DriveEntryType t) =>
    DriveEntry(link: DriveLink(id, t == DriveEntryType.folder ? DriveLinkKind.folder : DriveLinkKind.file), name: name, type: t);

final _folder = DriveFolder(id: '1FolderIdXXXXXXXX', title: 'CSC 201', entries: [
  _e('1aaaaaaaaaaaa', 'Week 1.pdf', DriveEntryType.pdf),
  _e('1bbbbbbbbbbbb', 'Board.jpg', DriveEntryType.image),
  _e('1cccccccccccc', 'Assignment.docx', DriveEntryType.word),
  _e('1dddddddddddd', 'Past questions', DriveEntryType.folder),
]);

Widget _app(String url, DriveImport drive, {Brightness brightness = Brightness.light}) {
  final router = GoRouter(
    initialLocation: '/start',
    routes: [
      GoRoute(path: '/start', builder: (c, s) => Scaffold(body: TextButton(onPressed: () => c.push('/d'), child: const Text('go')))),
      GoRoute(path: '/d', builder: (c, s) => DriveImportScreen(session: AppSession(), url: url, drive: drive)),
    ],
  );
  return MaterialApp.router(theme: plixTheme(brightness), routerConfig: router);
}

Future<void> _open(WidgetTester tester, String url, DriveImport drive, {Brightness brightness = Brightness.light}) async {
  await tester.pumpWidget(_app(url, drive, brightness: brightness));
  await tester.tap(find.text('go'));
  await tester.pump(const Duration(milliseconds: 400));
  // getTemporaryDirectory goes through a platform channel: let real async run, then settle on the final state.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('not a Drive link: says so', (tester) async {
    await _open(tester, 'enzymes', _FakeDrive());
    expect(find.text('That isn’t a Drive link'), findsOneWidget);
  });

  for (final b in Brightness.values) {
    testWidgets('folder: checklist with importable files picked, Word disabled, subfolder row ($b, 375 wide)', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _open(tester, 'https://drive.google.com/drive/folders/1FolderIdXXXXXXXX?usp=sharing', _FakeDrive(folder: _folder), brightness: b);
      expect(find.text('CSC 201'), findsOneWidget); // the folder's name heads the list
      expect(find.text('Week 1.pdf'), findsOneWidget);
      expect(find.text('Assignment.docx'), findsOneWidget);
      expect(find.textContaining('not on Android yet'), findsOneWidget);
      expect(find.text('Past questions'), findsOneWidget);
      expect(find.text('Import 2 files'), findsOneWidget);

      // all importable files start picked, so the header action clears them; the Import button then goes away
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('Select all'), findsOneWidget);
      expect(find.textContaining('Import '), findsNothing);

      await tester.tap(find.text('Week 1.pdf'));
      await tester.pumpAndSettle();
      expect(find.text('Import 1 file'), findsOneWidget);

      // the Word row can't be picked
      await tester.tap(find.text('Assignment.docx'));
      await tester.pumpAndSettle();
      expect(find.text('Import 1 file'), findsOneWidget);
    });
  }

  testWidgets('private folder: the Anyone-with-the-link message', (tester) async {
    await _open(tester, 'https://drive.google.com/drive/folders/1FolderIdXXXXXXXX', _FakeDrive(problem: DriveProblem.private));
    expect(find.text('This folder isn’t shared publicly. Ask for an ‘Anyone with the link’ share.'), findsOneWidget);
  });

  testWidgets('unreadable folder: says so honestly and offers Open in Drive', (tester) async {
    await _open(tester, 'https://drive.google.com/drive/folders/1FolderIdXXXXXXXX', _FakeDrive(problem: DriveProblem.unreadableFolder));
    expect(find.text('Couldn’t read this folder'), findsOneWidget);
    expect(find.text('Open in Drive'), findsOneWidget);
  });

  testWidgets('offline file: Try again', (tester) async {
    await _open(tester, 'https://drive.google.com/file/d/1FileIdXXXXXXXXXX/view', _FakeDrive(problem: DriveProblem.offline));
    expect(find.text('You’re offline'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('private file', (tester) async {
    await _open(tester, 'https://drive.google.com/file/d/1FileIdXXXXXXXXXX/view', _FakeDrive(problem: DriveProblem.private));
    expect(find.text('This file isn’t shared publicly. Ask for an ‘Anyone with the link’ share.'), findsOneWidget);
  });
}
