import 'dart:convert';

import 'package:daalsetu/modules/seller/products/view/seller_stock_update_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test'});
  });
  tearDown(Get.reset);

  testWidgets('replace sends the quantity with its unit; increase / decrease / replace are offered', (tester) async {
    Map<String, dynamic>? sent;
    var refreshed = false;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => SellerStockUpdateDialog.show(
                  context,
                  7,
                  onSuccess: () => refreshed = true,
                  currentStock: '12000.000 TON',
                  currentUnit: 'ton',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Current stock: 12000.000 TON'), findsOneWidget);
        expect(find.text('TON'), findsOneWidget); // unit starts at the offer's unit

        await tester.tap(find.byKey(const Key('stock-operation')));
        await tester.pumpAndSettle();
        expect(find.text('Increase Stock'), findsWidgets);
        expect(find.text('Decrease Stock'), findsOneWidget);
        await tester.tap(find.text('Replace Quantity & Unit').last);
        await tester.pumpAndSettle();
        expect(find.textContaining('replace the current stock'), findsOneWidget);

        await tester.tap(find.byKey(const Key('stock-unit')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('QTL').last);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('stock-value')), '12000');
        await tester.tap(find.text('UPDATE STOCK'));
        await tester.pumpAndSettle();
        expect(sent, {'mode': 'quantity', 'operation': 'set', 'quantity': '12000', 'quantity_unit': 'qtl'});
        expect(refreshed, isTrue);
      },
      () => MockClient((request) async {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'success': true, 'message': 'Stock replaced: 12000 QTL.'}), 200);
      }),
    );
  });
}
