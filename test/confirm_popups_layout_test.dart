import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/view/admin_brokerage_bills_screen.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';
import 'package:daalsetu/widgets/dispatch_bills_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The Issue Bill and Dispatch confirmations: an icon beside the title, clear text and two equal buttons whose
/// labels stay on one line on a small phone.
void main() {
  setUp(() {
    Get.testMode = true;
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  void expectEqualButtons(WidgetTester tester, String cancel, String primary) {
    final dialog = find.byType(AlertDialog);
    final left = find.descendant(of: dialog, matching: find.widgetWithText(OutlinedButton, cancel));
    final right = find.descendant(of: dialog, matching: find.widgetWithText(FilledButton, primary));
    expect(tester.getSize(left), tester.getSize(right));
    expect(tester.getCenter(left).dx, lessThan(tester.getCenter(right).dx));
    final label = find.descendant(of: right, matching: find.text(primary));
    expect(tester.widget<Text>(label).maxLines, 1);
    expect((tester.getCenter(label).dx - tester.getCenter(right).dx).abs(), lessThan(1));
  }

  void smallPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('Issue Bill', () {
    Future<void> openBill(
      WidgetTester tester, {
      required String status,
      required Future<void> Function(List<Map<String, dynamic>> posts) check,
    }) async {
      smallPhone(tester);
      final posts = <Map<String, dynamic>>[];
      await http.runWithClient(() async {
        await tester.pumpWidget(const GetMaterialApp(home: AdminBrokerageBillDetailScreen(billId: '5')));
        await tester.pumpAndSettle();
        await check(posts);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
      }, () => MockClient((request) async {
            if (request.method == 'POST') posts.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'id': 5, 'status': status, 'lines': <dynamic>[]},
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }));
    }

    Future<void> tapAction(WidgetTester tester, String label) async {
      await tester.scrollUntilVisible(find.text(label), 200, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    testWidgets('new text and layout; Back sends nothing, Issue Bill issues it', (tester) async {
      await openBill(tester, status: 'draft', check: (posts) async {
        await tapAction(tester, 'Issue Bill');
        expect(find.text('Issue Final Bill?'), findsOneWidget);
        expect(
          find.text('Please confirm you want to issue this bill. Once issued, it cannot be edited.'),
          findsOneWidget,
        );
        expect(
          find.descendant(of: find.byType(AlertDialog), matching: find.byIcon(Icons.receipt_long_outlined)),
          findsOneWidget,
        );
        expectEqualButtons(tester, 'Back', 'Issue Bill');

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(posts, isEmpty);

        await tapAction(tester, 'Issue Bill');
        await tester.tap(find.widgetWithText(FilledButton, 'Issue Bill').last);
        await tester.pumpAndSettle();
        expect(posts.single, {'action': 'issue'});
      });
    });

    testWidgets('the other bill popups stay as they were', (tester) async {
      await openBill(tester, status: 'issued', check: (posts) async {
        await tapAction(tester, 'Generate PDF');
        expect(find.text('Generate a PDF for this issued bill?'), findsOneWidget);
        expect(find.descendant(of: find.byType(AlertDialog), matching: find.byType(Icon)), findsNothing);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(posts, isEmpty);
      });
    });
  });

  testWidgets('Dispatch: new text and layout', (tester) async {
    smallPhone(tester);
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(body: TextButton(onPressed: askDispatchBills, child: const Text('open'))),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm Shipment Dispatch'), findsOneWidget);
    expect(
      find.text("Ready to dispatch this shipment? The seller's bill has already been attached to this consignment."),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.local_shipping_outlined), findsOneWidget);
    expectEqualButtons(tester, 'Cancel', 'Dispatch');
    expect(tester.getCenter(find.byType(DialogActionPair)).dx, closeTo(180, 1)); // In the middle of the popup.
  });
}
