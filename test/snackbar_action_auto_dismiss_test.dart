import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// ClickUp 14yjutqhhbf: the "Delivery challan saved in Downloads." toast has an OPEN action.
/// A SnackBar with an action persists by default (Flutter 3.41 SDK), so it stayed on screen after
/// logout and showed on the Sign In screen.
void main() {
  tearDown(Get.reset);

  testWidgets('a toast with an action still closes after its duration', (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (_) => TextButton(
              onPressed: () => AppSnackbar.showInfo(
                message: 'Delivery challan saved in Downloads.',
                duration: const Duration(seconds: 6),
                actionLabel: 'OPEN',
                onAction: () {},
              ),
              child: const Text('Download'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Download'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Delivery challan saved in Downloads.'), findsOneWidget);
    expect(find.text('OPEN'), findsOneWidget);

    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('Delivery challan saved in Downloads.'), findsNothing);
  });
}
