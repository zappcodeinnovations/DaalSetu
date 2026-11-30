import 'package:daalsetu/widgets/dispatch_bills_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// MoM point 6: the seller's bill is chosen at Consignment Ready (optional) or with Upload Bill (required);
/// Dispatch only confirms.
void main() {
  Future<void> open(WidgetTester tester, Future<List<String>?> Function() ask, void Function(List<String>?) done) async {
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async => done(await ask()),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('Ready for loading: choosing a file only lists it; Mark Ready & Upload sends it', (tester) async {
    List<String>? result = const ['not-answered'];
    await open(tester, () => askReadyBills(picker: () async => ['/storage/bill_1.pdf']), (value) => result = value);
    expect(find.text('Mark Ready without bill'), findsOneWidget);

    await tester.tap(find.text('Choose Files'));
    await tester.pumpAndSettle();
    expect(result, ['not-answered']);
    expect(find.text('bill_1.pdf'), findsOneWidget);
    expect(find.text('Mark Ready without bill'), findsNothing);

    await tester.tap(find.text('Mark Ready & Upload (1 file)'));
    await tester.pumpAndSettle();
    expect(result, ['/storage/bill_1.pdf']);
  });

  testWidgets('Ready for loading without a bill, and the buttons share one width', (tester) async {
    List<String>? result = const ['not-answered'];
    await open(tester, () => askReadyBills(picker: () async => ['/a/one.png']), (value) => result = value);
    final choose = tester.getSize(find.widgetWithText(OutlinedButton, 'Choose Files'));
    final skip = tester.getSize(find.widgetWithText(OutlinedButton, 'Mark Ready without bill'));
    expect(skip.width, choose.width);

    await tester.tap(find.text('Choose Files'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark Ready without bill'));
    await tester.pumpAndSettle();
    expect(result, isEmpty);
  });

  testWidgets('Upload Bill needs a file', (tester) async {
    List<String>? result = const ['not-answered'];
    await open(tester, () => askConsignmentBills(picker: () async => ['/b/bill.jpg']), (value) => result = value);
    expect(find.textContaining('without'), findsNothing); // no "continue without a bill"
    await tester.tap(find.text('Choose Files'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload (1 file)'));
    await tester.pumpAndSettle();
    expect(result, ['/b/bill.jpg']);
  });

  testWidgets('Dispatch only confirms; Cancel returns null', (tester) async {
    List<String>? result = const ['not-answered'];
    await open(tester, () => askDispatchBills(), (value) => result = value);
    expect(find.text('Choose Files'), findsNothing);
    await tester.tap(find.text('Confirm Dispatch'));
    await tester.pumpAndSettle();
    expect(result, isEmpty);

    await open(tester, () => askDispatchBills(), (value) => result = value);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });
}
