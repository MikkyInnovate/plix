import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/explore/widgets/viewer_focus_pages.dart';
import 'package:plix/features/explore/widgets/viewer_page_strip.dart';
import 'package:plix/ui/plix_app_theme.dart';

/// S33 focus mode, with a stub page in place of PDFium (which doesn't run in Mac widget tests).
void main() {
  late List<String> haptics;

  setUp(() {
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
  });

  Future<({List<int> pages, List<int> taps})> pump(WidgetTester t, {bool reduce = false, int initial = 5, int count = 19}) async {
    final pages = <int>[];
    final taps = <int>[];
    await t.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      home: MediaQuery(
        data: MediaQueryData(size: const Size(390, 844), disableAnimations: reduce),
        child: Scaffold(
          body: ViewerFocusPages(
            pageCount: count,
            initialPage: initial,
            onPage: (p, _) => pages.add(p),
            onTap: () => taps.add(1),
            pageBuilder: (context, n, boost) => AspectRatio(
              aspectRatio: 1 / 1.414,
              child: ColoredBox(color: Colors.white, child: Center(child: Text('page $n'))),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    return (pages: pages, taps: taps);
  }

  double scaleOf(WidgetTester t) {
    final iv = t.widget<InteractiveViewer>(find.byType(InteractiveViewer).hitTestable().first);
    return iv.transformationController!.value.getMaxScaleOnAxis();
  }

  Future<void> doubleTap(WidgetTester t) async {
    final c = t.getCenter(find.byType(Scaffold));
    await t.tapAt(c);
    await t.pump(const Duration(milliseconds: 80));
    await t.tapAt(c);
    await t.pumpAndSettle();
  }

  testWidgets('opens on the page you were on, with the counter', (t) async {
    final r = await pump(t);
    expect(find.text('page 5'), findsOneWidget);
    expect(find.text('5 / 19'), findsOneWidget);
    expect(r.pages, [5]);
  });

  testWidgets('a swipe snaps to the next page, ticks once and reports it', (t) async {
    final r = await pump(t);
    await t.fling(find.text('page 5'), const Offset(-300, 0), 1000);
    await t.pumpAndSettle();
    expect(find.text('6 / 19'), findsOneWidget);
    expect(find.text('page 6').hitTestable(), findsOneWidget);
    expect(r.pages.last, 6);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
    await t.fling(find.text('page 6'), const Offset(300, 0), 1000);
    await t.pumpAndSettle();
    expect(find.text('5 / 19'), findsOneWidget);
    expect(r.pages.last, 5);
  });

  testWidgets('a single tap leaves full screen, once, after the double-tap window', (t) async {
    final r = await pump(t);
    await t.tapAt(t.getCenter(find.byType(Scaffold)));
    await t.pump(const Duration(milliseconds: 50));
    expect(r.taps, isEmpty);
    await t.pump(kDoubleTapTimeout);
    expect(r.taps, [1]);
  });

  testWidgets('double-tap zooms to 2x and back without leaving full screen; zoomed, a swipe pans instead', (t) async {
    final r = await pump(t);
    await doubleTap(t);
    expect(scaleOf(t), closeTo(2, 0.001));
    await t.pump(kDoubleTapTimeout);
    expect(r.taps, isEmpty);

    await t.fling(find.byType(Scaffold), const Offset(-300, 0), 1000);
    await t.pumpAndSettle();
    expect(find.text('5 / 19'), findsOneWidget, reason: 'zoomed in, the pager is locked');

    await doubleTap(t);
    expect(scaleOf(t), closeTo(1, 0.001));
    await t.pump(kDoubleTapTimeout);
    expect(r.taps, isEmpty);
    await t.fling(find.byType(Scaffold), const Offset(-300, 0), 1000);
    await t.pumpAndSettle();
    expect(find.text('6 / 19'), findsOneWidget);
  });

  testWidgets('reduce motion: double-tap zoom jumps, one frame, not tweened', (t) async {
    await pump(t, reduce: true);
    final c = t.getCenter(find.byType(Scaffold));
    await t.tapAt(c);
    await t.pump(const Duration(milliseconds: 80));
    await t.tapAt(c);
    await t.pump();
    expect(scaleOf(t), closeTo(2, 0.001));
    await t.pumpAndSettle();
  });

  testWidgets('first and last pages clamp', (t) async {
    await pump(t, initial: 40);
    expect(find.text('19 / 19'), findsOneWidget);
  });

  group('page strip', () {
    // the thumbs row (the strip minus its end label); for a sampled strip the thumbs fill it edge to edge
    Rect row(WidgetTester t) => t.getRect(find.byKey(const Key('strip-row')));

    testWidgets('one thumb per page when they fit; the label at the end at rest', (t) async {
      await pump(t, count: 13, initial: 2);
      expect(find.byType(ViewerPageStrip), findsOneWidget);
      expect(find.text('2 / 13'), findsOneWidget);
      expect(find.byKey(const ValueKey('slot-12')), findsOneWidget);
      expect(find.byKey(const ValueKey('slot-13')), findsNothing);
    });

    testWidgets('dragging along it jumps the page, a tick per page, the bubble follows; letting go lands', (t) async {
      final r = await pump(t, count: 13, initial: 1);
      final strip = t.getRect(find.byType(ViewerPageStrip));
      final g = await t.startGesture(Offset(strip.left + 20, strip.center.dy));
      await t.pump();
      for (var i = 1; i <= 10; i++) {
        await g.moveBy(const Offset(14, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      final mid = r.pages.last;
      expect(mid, greaterThan(1));
      expect(find.text('Page $mid'), findsOneWidget, reason: 'the bubble names the page under the finger');
      expect(find.text('page $mid'), findsOneWidget, reason: 'the big page follows live');
      // one selection tick per page change, none extra
      expect(haptics.length, r.pages.length - 1);
      await g.up();
      await t.pumpAndSettle();
      expect(r.pages.last, mid);
      expect(find.text('$mid / 13'), findsOneWidget);
    });

    testWidgets('a long document: the strip samples, the finger still maps linearly to every page', (t) async {
      final r = await pump(t, count: 240, initial: 1);
      expect(find.byKey(const ValueKey('slot-239')), findsNothing, reason: 'thumbs stand for runs of pages');
      final before = row(t);
      Future<int> at(double f) async {
        final rr = row(t); // the label's width doesn't move the row, but measure fresh anyway
        final g = await t.startGesture(Offset(rr.left + rr.width * f, rr.center.dy));
        await t.pump();
        await g.up();
        await t.pumpAndSettle();
        return r.pages.last;
      }

      expect(await at(0.5), inInclusiveRange(119, 122));
      expect(await at(0.999), 240);
      expect(await at(0.001), 1);
      expect(row(t), before, reason: 'the label keeps its width whatever the page, so the row never shifts');
    });

    testWidgets('fades after 2.5 s; a tap brings it back; another tap leaves full screen', (t) async {
      final r = await pump(t);
      await t.pump(const Duration(milliseconds: 2600));
      await t.pumpAndSettle();
      final fade = t.widget<AnimatedOpacity>(
        find.ancestor(of: find.byType(ViewerPageStrip), matching: find.byType(AnimatedOpacity)).first,
      );
      expect(fade.opacity, 0);
      await t.tapAt(t.getCenter(find.byType(Scaffold)));
      await t.pump(kDoubleTapTimeout);
      await t.pumpAndSettle();
      expect(r.taps, isEmpty, reason: 'the first tap only shows the strip');
      expect(
        t.widget<AnimatedOpacity>(find.ancestor(of: find.byType(ViewerPageStrip), matching: find.byType(AnimatedOpacity)).first).opacity,
        1,
      );
      await t.tapAt(t.getCenter(find.byType(Scaffold)));
      await t.pump(kDoubleTapTimeout);
      expect(r.taps, [1]);
      await t.pump(const Duration(seconds: 3));
    });

    testWidgets('one adjustable slider, "Page 5 of 19"; increase steps a page', (t) async {
      final handle = t.ensureSemantics();
      final r = await pump(t);
      final node = t.getSemantics(find.byType(ViewerPageStrip));
      expect(node.value, 'Page 5 of 19');
      expect(node.getSemanticsData().hasAction(SemanticsAction.increase), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await t.pumpAndSettle();

      expect(r.pages.last, 6);
      expect(t.getSemantics(find.byType(ViewerPageStrip)).value, 'Page 6 of 19');
      handle.dispose();
      await t.pump(const Duration(seconds: 3));
    });

    testWidgets('reduce motion: scrubbing builds and lands without the swell', (t) async {
      final r = await pump(t, reduce: true, count: 13, initial: 1);
      final rr = row(t);
      final g = await t.startGesture(Offset(rr.left + rr.width * 0.6, rr.center.dy));
      await t.pump();
      expect(r.pages.last, 8);
      await g.up();
      await t.pump();
      expect(find.text('8 / 13'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
    });
  });
}
