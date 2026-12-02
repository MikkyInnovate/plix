import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

void main() {
  testWidgets('PlixScanButton renders Add (+) icon and expands options with bounce on tap',
      (WidgetTester tester) async {
    bool uploadTapped = false;
    bool captureTapped = false;
    bool? expandedState;

    final key = GlobalKey<PlixScanButtonState>();

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: Scaffold(
          body: Center(
            child: PlixScanButton(
              key: key,
              onExpandedChanged: (v) => expandedState = v,
              onUploadPressed: () => uploadTapped = true,
              onCapturePressed: () => captureTapped = true,
            ),
          ),
        ),
      ),
    );

    // Initial state: Add (+) icon is rendered, options are not visible
    expect(find.byIcon(PhosphorIconsBold.plus), findsOneWidget);
    expect(find.text('Upload material'), findsNothing);
    expect(find.text('Capture material'), findsNothing);
    expect(key.currentState?.isExpanded, isFalse);

    // Tap Add button to expand
    await tester.tap(find.byType(PlixScanButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Options are now visible and expanded
    expect(key.currentState?.isExpanded, isTrue);
    expect(expandedState, isTrue);
    expect(find.text('Upload material'), findsOneWidget);
    expect(find.text('Capture material'), findsOneWidget);

    // Tap "Upload material"
    await tester.tap(find.text('Upload material'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(uploadTapped, isTrue);
    expect(key.currentState?.isExpanded, isFalse);
    expect(expandedState, isFalse);

    // Re-expand
    await tester.tap(find.byType(PlixScanButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(key.currentState?.isExpanded, isTrue);

    // Tap "Capture material"
    await tester.tap(find.text('Capture material'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(captureTapped, isTrue);
    expect(key.currentState?.isExpanded, isFalse);

    // Re-expand and test collapse via method or toggling main button
    await tester.tap(find.byType(PlixScanButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(key.currentState?.isExpanded, isTrue);

    // Tap main button again to close
    key.currentState?.collapse();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(key.currentState?.isExpanded, isFalse);
    expect(find.text('Upload material'), findsNothing);
  });
}
