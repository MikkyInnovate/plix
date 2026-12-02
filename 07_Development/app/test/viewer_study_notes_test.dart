import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/explore/widgets/viewer_jump_sheet.dart';
import 'package:plix/features/explore/widgets/viewer_study_notes.dart';
import 'package:plix/ui/plix_app_theme.dart';

/// S33 Study Notes: swipe, arrows, the jump sheet and "View original". Stub thumbnails stand in for PDFium.
void main() {
  late List<String> haptics;

  setUp(() {
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
  });

  final notes = [
    for (var i = 1; i <= 71; i++) StudyNote(number: i, title: 'Echinoderms $i', points: ['Point A of $i', 'Point B of $i']),
  ];

  Future<({List<int> pages, List<int> originals})> pump(WidgetTester t, {int initial = 13, bool reduce = false, Brightness b = Brightness.light}) async {
    final pages = <int>[];
    final originals = <int>[];
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: plixAppTheme(b),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: Scaffold(
            body: ViewerStudyNotes(
              notes: notes,
              initialPage: initial,
              noun: 'Slide',
              thumbBuilder: (context, n) => ColoredBox(color: Colors.white, child: Center(child: Text('thumb $n'))),
              onPage: pages.add,
              onOriginal: originals.add,
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    return (pages: pages, originals: originals);
  }

  testWidgets('opens on the slide, quiet number over a real title, counter in the bar', (t) async {
    final r = await pump(t);
    expect(find.text('Slide 13 of 71'), findsOneWidget);
    expect(find.text('Echinoderms 13'), findsOneWidget);
    expect(find.text('13 / 71'), findsOneWidget);
    expect(r.pages, [13]);
  });

  testWidgets('a swipe moves one card and ticks once; the arrows step too', (t) async {
    final r = await pump(t);
    await t.fling(find.text('Echinoderms 13'), const Offset(-300, 0), 1000);
    await t.pumpAndSettle();
    expect(find.text('14 / 71'), findsOneWidget);
    expect(r.pages.last, 14);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
    await t.tap(find.byTooltip('Previous slide'));
    await t.pumpAndSettle();
    expect(find.text('13 / 71'), findsOneWidget);
    expect(haptics.length, 2);
  });

  // Study Notes is retired from S33 (2026-12-01) but the widget is kept; these check it still drives the jump sheet
  // (look A, the release default). The three looks are tested in viewer_jump_sheet_test.dart.
  testWidgets('the counter opens the jump sheet; typing 50 goes straight there', (t) async {
    final r = await pump(t);
    await t.tap(find.byKey(const Key('notes-counter')));
    await t.pumpAndSettle();
    expect(find.byType(ViewerJumpSheet), findsOneWidget);
    expect(find.text('Go to slide'), findsOneWidget);
    expect(find.text('thumb 13'), findsOneWidget, reason: 'the preview opens on the current slide');
    await t.tap(find.byKey(const Key('jump-pill')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('jump-field')), '50');
    await t.testTextInput.receiveAction(TextInputAction.go);
    await t.pumpAndSettle();
    expect(find.byType(ViewerJumpSheet), findsNothing);
    expect(find.text('Slide 50 of 71'), findsOneWidget);
    expect(find.text('50 / 71'), findsOneWidget);
    expect(r.pages.last, 50);
    expect(haptics, ['HapticFeedbackType.selectionClick'], reason: 'a jump is one tick, not one per slide passed');
  });

  testWidgets('scrubbing to the end and letting go jumps there', (t) async {
    await pump(t);
    await t.tap(find.text('Slide 13 of 71')); // the card's own number opens it too
    await t.pumpAndSettle();
    final track = find.byKey(const Key('jump-track'));
    final box = t.getRect(track);
    final g = await t.startGesture(t.getCenter(track));
    for (var i = 0; i < 40; i++) {
      await g.moveBy(Offset(box.width / 40, 0));
      await t.pump();
    }
    expect(find.text('thumb 71'), findsOneWidget, reason: 'the preview follows the scrubber');
    await g.up();
    await t.pumpAndSettle();
    expect(find.text('71 / 71'), findsOneWidget);
    expect(haptics.length, greaterThan(3));
  });

  testWidgets('the scrubber is adjustable for screen readers', (t) async {
    final handle = t.ensureSemantics();
    await pump(t);
    await t.tap(find.byKey(const Key('notes-counter')));
    await t.pumpAndSettle();
    final node = t.getSemantics(find.byKey(const Key('jump-track')));
    expect(node.value, 'Slide 13 of 71');
    expect(node.getSemanticsData().hasAction(SemanticsAction.increase), isTrue);
    handle.dispose();
  });

  testWidgets('View original reports the card it was on', (t) async {
    final r = await pump(t, initial: 22);
    await t.tap(find.byKey(const Key('notes-original')));
    expect(r.originals, [22]);
  });

  testWidgets('reduce motion: an arrow lands in one frame', (t) async {
    await pump(t, reduce: true);
    await t.tap(find.byTooltip('Next slide'));
    await t.pump();
    expect(find.text('14 / 71'), findsOneWidget);
  });

  testWidgets('dark theme builds', (t) async {
    await pump(t, b: Brightness.dark);
    expect(find.text('13 / 71'), findsOneWidget);
  });
}
