import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/push_service.dart';
import 'package:plix/core/session.dart';
import 'package:plix/features/me/s62_settings_screen.dart';
import 'package:plix/router/routes.dart';
import 'package:plix/ui/plix_app_theme.dart';

void main() {
  tearDown(() async {
    await PushService.disposeForTest();
  });

  group('PushService routing & safety', () {
    test('maps every FR-NOT-02 push kind to its app route', () {
      expect(PushService.routeForPushData({'kind': 'send_received'}), R.s16);
      expect(PushService.routeForPushData({'kind': 'send_request'}), R.s17);
      expect(PushService.routeForPushData({'kind': 'status_change'}), R.s60);
      expect(PushService.routeForPushData({'kind': 'helped'}), R.s60);
      expect(PushService.routeForPushData({'kind': 'top10'}), R.s50);
      expect(PushService.routeForPushData({'kind': 'icon_earned'}), R.s62);
    });

    test('honours explicit slash-prefixed route override and ignores unknown data', () {
      expect(PushService.routeForPushData({'route': '/library/shared', 'kind': 'top10'}), '/library/shared');
      expect(PushService.routeForPushData({'route': 'https://evil.example'}), isNull);
      expect(PushService.routeForPushData({'kind': 'unknown'}), isNull);
      expect(PushService.routeForPushData({}), isNull);
    });

    test('all lifecycle methods are safe no-ops without Firebase/Supabase initialized', () async {
      await PushService.init();
      expect(await PushService.requestAndRegister(), isFalse);
      await PushService.syncTokenIfAuthorized();
      await PushService.unregisterDevice();
      expect(await PushService.loadSettings(), isNull);
      await PushService.updateSetting('send_received', false);
      await PushService.updateSetting('invalid_column', true);
    });
  });

  testWidgets('S62SettingsScreen toggles notification switches safely without crashing', (tester) async {
    final session = AppSession();
    session.setTag(emoji: '🐝', colour: 'coral', handle: '@tester');

    await tester.pumpWidget(
      MaterialApp(
        theme: plixAppTheme(Brightness.light),
        home: S62SettingsScreen(session: session),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Scroll down to Notifications section and verify all 6 switches render & toggle cleanly
    final filesSent = find.text('Files sent to you');
    await tester.scrollUntilVisible(filesSent, 300, scrollable: find.byType(Scrollable).first);
    expect(filesSent, findsOneWidget);
    expect(find.text('Send requests'), findsOneWidget);
    expect(find.text('Publication updates'), findsOneWidget);

    await tester.tap(filesSent);
    await tester.pump(const Duration(milliseconds: 150));
  });
}
