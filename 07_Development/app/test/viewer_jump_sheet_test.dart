import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/explore/widgets/viewer_focus_pages.dart';
import 'package:plix/features/explore/widgets/viewer_jump_sheet.dart';
import 'package:plix/ui/plix_app_theme.dart';

/// S33's jump sheet in its three looks, and the focus-mode counter that opens it. Stub pages stand in for PDFium.
void main() {
  late List<String> haptics;

  setUp(() {
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
  });

  Widget stub(BuildContext context, int n, double dpi) => ColoredBox(color: Colors.white, child: Center(child: Text('page $n')));

  Future<List<int>> pump(WidgetTester t, JumpLook look, {int total = 266, int current = 118, int? lastRead, bool reduce = false, Brightness b = Brightness.light}) async {
    final picks = <int>[];
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: plixAppTheme(b),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ViewerJumpSheet(look: look, current: current, total: total, lastRead: lastRead, page: stub, onPick: picks.add),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    return picks;
  }

  group('A · Scrubber', () {
    testWidgets('small header, the live preview and the number on the thumb', (t) async {
      await pump(t, JumpLook.a);
      expect(find.text('Go to page'), findsOneWidget);
      expect(find.text('266 pages'), findsOneWidget);
      expect(find.text('page 118'), findsOneWidget);
      expect(find.text('118'), findsOneWidget);
    });

    testWidgets('a drag ticks per ten crossed, the preview follows, letting go picks', (t) async {
      final picks = await pump(t, JumpLook.a);
      final track = find.byKey(const Key('jump-track'));
      final r = t.getRect(track);
      final g = await t.startGesture(t.getCenter(track));
      for (var i = 0; i < 20; i++) {
        await g.moveBy(Offset(-r.width / 40, 0));
        await t.pump();
      }
      expect(picks, isEmpty, reason: 'nothing opens until the finger lifts');
      expect(haptics.length, inInclusiveRange(5, 20), reason: 'a tick per ten, not one per page');
      await g.up();
      await t.pump();
      expect(picks, hasLength(1));
      expect(picks.single, lessThan(118));
      expect(find.text('page ${picks.single}'), findsOneWidget);
    });

    testWidgets('tap the number to type one', (t) async {
      final picks = await pump(t, JumpLook.a);
      await t.tap(find.byKey(const Key('jump-pill')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('jump-field')), '7');
      await t.testTextInput.receiveAction(TextInputAction.go);
      expect(picks, [7]);
    });

    testWidgets('a number out of range is ignored', (t) async {
      final picks = await pump(t, JumpLook.a, total: 19, current: 5);
      await t.tap(find.byKey(const Key('jump-pill')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('jump-field')), '0');
      await t.testTextInput.receiveAction(TextInputAction.go);
      await t.pump();
      expect(picks, isEmpty);
    });

    testWidgets('adjustable: increase moves one page', (t) async {
      final handle = t.ensureSemantics();
      await pump(t, JumpLook.a);
      final node = t.getSemantics(find.byKey(const Key('jump-track')));
      expect(node.value, 'Page 118 of 266');
      t.binding.rootPipelineOwner.semanticsOwner!.performAction(node.id, SemanticsAction.increase);
      await t.pump();
      expect(find.text('page 119'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a one-page PDF: no track, the page is the button', (t) async {
      final picks = await pump(t, JumpLook.a, total: 1, current: 1);
      expect(find.byKey(const Key('jump-track')), findsNothing);
      expect(find.text('1 page'), findsOneWidget);
      await t.tap(find.byKey(const Key('jump-preview')));
      expect(picks, [1]);
    });
  });

  group('B · Contact sheet', () {
    testWidgets('opens on the current ten, sticky range headers, tap a page to go', (t) async {
      final picks = await pump(t, JumpLook.b);
      expect(find.text('111–120'), findsWidgets);
      expect(find.text('page 118'), findsOneWidget);
      await t.tap(find.text('page 115'));
      expect(picks, [115]);
    });

    testWidgets('the rail scrubs by tens with a tick each and names the range', (t) async {
      await pump(t, JumpLook.b);
      final rail = find.byKey(const Key('jump-rail'));
      final r = t.getRect(rail);
      // 27 tens at 16 dp, centred in the list area: the top of the column is the first ten
      final g = await t.startGesture(Offset(r.center.dx, r.center.dy - 27 * 16 / 2 + 4));
      await t.pump();
      expect(find.text('1–10'), findsWidgets, reason: 'the bubble names the ten under the finger');
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(0, 16));
        await t.pump();
      }
      expect(haptics.length, greaterThan(3));
      await g.up();
      await t.pumpAndSettle();
    });

    testWidgets('ten pages or fewer: no rail, no headers', (t) async {
      await pump(t, JumpLook.b, total: 8, current: 3);
      expect(find.byKey(const Key('jump-rail')), findsNothing);
      expect(find.text('1–8'), findsNothing);
      expect(find.text('page 8'), findsOneWidget);
    });

    testWidgets('dark, reduce motion: builds and scrubs without the swell', (t) async {
      await pump(t, JumpLook.b, b: Brightness.dark, reduce: true);
      final rail = find.byKey(const Key('jump-rail'));
      final g = await t.startGesture(t.getCenter(rail));
      await t.pump();
      await g.up();
      await t.pumpAndSettle();
    });
  });

  group('C · Page wheel', () {
    testWidgets('the wheel starts on the page; chips spin it; Go picks', (t) async {
      final picks = await pump(t, JumpLook.c, lastRead: 12);
      expect(find.text('Go to page 118'), findsOneWidget);
      expect(find.text('Last read · 12'), findsOneWidget);
      await t.tap(find.text('End'));
      await t.pumpAndSettle();
      expect(find.text('Go to page 266'), findsOneWidget);
      expect(haptics, ['HapticFeedbackType.selectionClick'], reason: 'one tick when it lands, not one per number passed');
      await t.ensureVisible(find.text('Last read · 12'));
      await t.tap(find.text('Last read · 12'));
      await t.pumpAndSettle();
      await t.tap(find.text('Go to page 12'));
      expect(picks, [12]);
    });

    testWidgets('a fling on the wheel snaps to a number and ticks as it passes them', (t) async {
      await pump(t, JumpLook.c);
      await t.fling(find.byKey(const Key('jump-wheel')), const Offset(-200, 0), 800);
      await t.pumpAndSettle();
      expect(haptics.length, greaterThan(2));
      expect(find.text('Go to page 118'), findsNothing);
    });

    testWidgets('adjustable, and reduce motion lands chips at once', (t) async {
      final handle = t.ensureSemantics();
      await pump(t, JumpLook.c, reduce: true);
      await t.tap(find.text('Start'));
      await t.pump();
      expect(find.text('Go to page 1'), findsOneWidget);
      final node = t.getSemantics(find.byKey(const Key('jump-wheel')));
      expect(node.value, 'Page 1 of 266');
      handle.dispose();
    });

    testWidgets('two pages: no chips, still a wheel', (t) async {
      await pump(t, JumpLook.c, total: 2, current: 1);
      expect(find.text('Start'), findsNothing);
      expect(find.text('Go to page 1'), findsOneWidget);
    });
  });

  testWidgets('focus mode: the strip label ("5 / 19") opens the jump and goes there in one tick', (t) async {
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final pages = <int>[];
    await t.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      home: Scaffold(
        body: ViewerFocusPages(
          pageCount: 19,
          initialPage: 5,
          onPage: (p, _) => pages.add(p),
          onJump: (current) async => 17,
          pageBuilder: (context, n, boost) => AspectRatio(aspectRatio: 1 / 1.414, child: ColoredBox(color: Colors.white, child: Text('page $n'))),
        ),
      ),
    ));
    await t.pumpAndSettle();
    // the counter now sits at the end of the page strip (viewer_page_strip.dart)
    await t.tap(find.byKey(const Key('strip-label')));
    await t.pumpAndSettle();
    expect(find.text('17 / 19'), findsOneWidget);
    expect(pages.last, 17);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
  });
}
