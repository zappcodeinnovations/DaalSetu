import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/view/transport_bids_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// ClickUp 14yjutqj49a: the Admin's Transport Bids sheet loaded once and never showed a new or
/// changed transporter bid until it was closed and opened again.
String _bids(List<String> transporters) => jsonEncode({
      'contract': {'max_bid': null, 'can_set_max_bid': false},
      'bids': [
        for (var i = 0; i < transporters.length; i++)
          {
            'bid_id': i + 1,
            'status': 'pending',
            'bid_amount': '600.00',
            'transporter_name': transporters[i],
            'transporter_company': '${transporters[i]} Logistics',
          },
      ],
    });

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test-token', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  testWidgets('a new bid shows by itself while the sheet is open, without a spinner', (tester) async {
    var requests = 0;
    var answer = _bids(['Ravi']);
    final client = MockClient((request) async {
      requests++;
      return http.Response(answer, 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const GetMaterialApp(
        home: Scaffold(body: TransportBidsSheet(contractId: 7, contractNumber: 'JBC2612101137')),
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(find.textContaining('Ravi'), findsWidgets);
      final firstRequests = requests;

      answer = _bids(['Ravi', 'Suresh']);
      await tester.pump(TransportBidsSheet.liveRefreshInterval);
      // The list stays on screen while the quiet reload runs.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();

      expect(requests, greaterThan(firstRequests));
      expect(find.textContaining('Suresh'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
    }, () => client);
  });
}
