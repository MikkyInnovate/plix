import 'package:flutter_test/flutter_test.dart';
import 'package:plix/app.dart';
import 'package:plix/core/session.dart';

void main() {
  testWidgets('PlixApp boots and renders initial frame', (WidgetTester tester) async {
    final session = AppSession();
    await tester.pumpWidget(PlixApp(session: session));
    await tester.pump();
    expect(find.byType(PlixApp), findsOneWidget);
  });
}
