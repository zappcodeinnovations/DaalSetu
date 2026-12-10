import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:daalsetu/modules/admin_catalog/view/approve_deal_dialog.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Transport bids confirmation dialog has Cancel left of Accept at matching size',
      (tester) async {
    bool? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Accept transport bid?'),
                    content: const Text(
                      'All other pending bids for this contract will be rejected.',
                    ),
                    actions: [
                      DialogActionPair(
                        cancel: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: const Text('Cancel'),
                        ),
                        primary: FilledButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: const Text('Accept'),
                        ),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Open Transport Bid Dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Transport Bid Dialog'));
    await tester.pumpAndSettle();

    final dialogFinder = find.byType(AlertDialog);
    expect(dialogFinder, findsOneWidget);

    final dialog = tester.widget<AlertDialog>(dialogFinder);
    expect(dialog.actions, isNotNull);
    expect(dialog.actions!.length, equals(1));
    expect(tester.takeException(), isNull);
    final acceptPos = tester.getTopLeft(find.text('Accept'));
    final cancelPos = tester.getTopLeft(find.text('Cancel'));
    expect(cancelPos.dx, lessThan(acceptPos.dx));
    expect(tester.getSize(find.widgetWithText(FilledButton, 'Accept')),
      tester.getSize(find.widgetWithText(OutlinedButton, 'Cancel')));

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });

  testWidgets('Negotiation chat confirmation dialog has Cancel left of Accept at matching size',
      (tester) async {
    bool? confirmed;
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                confirmed = await Get.dialog<bool>(
                  AlertDialog(
                    title: const Text('Accept buyer interest?'),
                    content: const Text(
                      'This will move the negotiation to the next confirmation step.',
                    ),
                    actions: [
                      DialogActionPair(
                        cancel: OutlinedButton(
                          onPressed: () => Get.back(result: false),
                          child: const Text('Cancel'),
                        ),
                        primary: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Get.back(result: true),
                          child: const Text('Accept'),
                        ),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Open Negotiation Dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Negotiation Dialog'));
    await tester.pumpAndSettle();

    final dialogFinder = find.byType(AlertDialog);
    expect(dialogFinder, findsOneWidget);

    final dialog = tester.widget<AlertDialog>(dialogFinder);
    expect(dialog.actions, isNotNull);
    expect(dialog.actions!.length, equals(1));
    expect(tester.takeException(), isNull);
    final acceptPos = tester.getTopLeft(find.text('Accept'));
    final cancelPos = tester.getTopLeft(find.text('Cancel'));
    expect(cancelPos.dx, lessThan(acceptPos.dx));
    expect(tester.getSize(find.widgetWithText(ElevatedButton, 'Accept')),
      tester.getSize(find.widgetWithText(OutlinedButton, 'Cancel')));

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });

  testWidgets('ApproveDealDialog renders Cancel left of Approve Deal at matching size',
      (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: Scaffold(
          body: ApproveDealDialog(
            buyerName: 'Test Buyer',
            offerTitle: 'Test Offer',
          ),
        ),
      ),
    );

    await tester.pump();

    final dialogFinder = find.byType(AlertDialog);
    expect(dialogFinder, findsOneWidget);

    final dialog = tester.widget<AlertDialog>(dialogFinder);
    expect(dialog.actions, isNotNull);
    expect(dialog.actions!.length, equals(1));

    final acceptPos = tester.getTopLeft(find.widgetWithText(FilledButton, 'Approve Deal'));
    final cancelPos = tester.getTopLeft(find.text('Cancel'));
    expect(cancelPos.dx, lessThan(acceptPos.dx));
    expect(tester.getSize(find.widgetWithText(FilledButton, 'Approve Deal')),
      tester.getSize(find.widgetWithText(OutlinedButton, 'Cancel')));
  });
}
