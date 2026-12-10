import 'dart:async';
import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/view/admin_brokerage_bills_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The server sends a draft bill with its billing company's id but an empty name (see bill_detail in
/// fixtures/seller_api_samples.json): the name then comes from the billing company choices.
void main() {
  setUp(() {
    Get.testMode = true;
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  const choices = [
    {'value': 'company:1', 'label': 'Other Traders'}, // The same number, but not the same company.
    {'value': 'settings:1', 'label': 'Admin Company'},
    {'value': 'settings:2', 'label': 'FARMLAND'},
  ];

  group('brokerageBillCompanyName', () {
    test('the name from the server always comes first', () {
      expect(brokerageBillCompanyName({'billing_company': 1, 'billing_company_name': 'Old Name'}, choices), 'Old Name');
    });
    test('an empty name is found by the exact choice', () {
      expect(brokerageBillCompanyName({'billing_company': 1, 'billing_company_name': ''}, choices), 'Admin Company');
      expect(brokerageBillCompanyName({'billing_company': 2, 'billing_company_name': null}, choices), 'FARMLAND');
    });
    test('choices that only have an id', () {
      expect(
        brokerageBillCompanyName({'billing_company': 7}, [
          {'id': 7, 'company_name': 'Seven'},
        ]),
        'Seven',
      );
    });
    test('unknown or no company: empty, never a number', () {
      expect(brokerageBillCompanyName({'billing_company': 9}, choices), '');
      expect(brokerageBillCompanyName({'billing_company': null}, choices), '');
    });
  });

  Future<void> run(
    WidgetTester tester,
    Widget screen, {
    required Map<String, dynamic> bill,
    required Future<void> Function(List<String> calls) check,
    int optionsStatus = 200,
    Future<void>? holdOptions,
  }) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <String>[];
    await http.runWithClient(() async {
      await tester.pumpWidget(GetMaterialApp(home: screen));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await check(calls);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    }, () => MockClient((request) async {
          http.Response json(Object body, [int status = 200]) =>
              http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
          if (request.url.queryParameters['view'] == 'options') {
            calls.add('options');
            if (holdOptions != null) await holdOptions;
            return json({'success': optionsStatus == 200, 'data': {'billing_companies': choices}}, optionsStatus);
          }
          if (request.url.path.endsWith('/brokerage-bills/5/')) return json({'success': true, 'data': bill});
          if (request.url.path.endsWith('/brokerage-bills/')) return json({'success': true, 'results': [bill]});
          return json({'success': true, 'results': <dynamic>[]});
        }));
  }

  Map<String, dynamic> bill({Object? company = 1, String name = ''}) => {
        'id': 5,
        'status': 'draft',
        'billing_company': company,
        'billing_company_name': name,
        'lines': <dynamic>[],
      };
  const details = AdminBrokerageBillDetailScreen(billId: '5');

  testWidgets('details: a draft shows the chosen company', (tester) async {
    await run(tester, details, bill: bill(), check: (calls) async {
      expect(find.text('Admin Company'), findsOneWidget);
      expect(calls, ['options']);
    });
  });

  testWidgets('details: the bill shows without waiting for the name', (tester) async {
    final gate = Completer<void>();
    await run(tester, details, bill: bill(), holdOptions: gate.future, check: (_) async {
      expect(find.text('Draft Bill'), findsOneWidget);
      expect(find.text('Loading…'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Loading…'), findsNothing);
      expect(find.text('Admin Company'), findsOneWidget);
    });
  });

  testWidgets('details: a name from the server needs no extra request', (tester) async {
    await run(tester, details, bill: bill(name: 'FARMLAND'), check: (calls) async {
      expect(find.text('FARMLAND'), findsOneWidget);
      expect(calls, isEmpty);
    });
  });

  testWidgets('details: the bill still opens when the choices fail, without a popup', (tester) async {
    await run(tester, details, bill: bill(), optionsStatus: 500, check: (_) async {
      expect(find.text('Draft Bill'), findsOneWidget);
      expect(find.text('Loading…'), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  testWidgets('list: the card shows the company of a draft', (tester) async {
    await run(tester, const AdminBrokerageBillsScreen(), bill: bill(), check: (_) async {
      expect(find.text('Admin Company'), findsOneWidget);
    });
  });
}
