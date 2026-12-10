import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/view/admin_brokerage_bills_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Create Brokerage Bill: the optional line rate starts empty and then means the default rate, and the bill date
/// cannot be in the past.
void main() {
  setUp(() {
    Get.testMode = true;
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  Future<void> choose(WidgetTester tester, String label, String option) async {
    final field = find.ancestor(of: find.text(label), matching: find.byType(DropdownButtonFormField<String>)).first;
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Finder input(String label) => find.ancestor(of: find.text(label), matching: find.byType(TextFormField)).first;

  Future<void> run(WidgetTester tester, Future<void> Function(List<Map<String, dynamic>> posts) body) async {
    tester.view.physicalSize = const Size(420, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final posts = <Map<String, dynamic>>[];
    await http.runWithClient(() async {
      await tester.pumpWidget(const GetMaterialApp(home: AdminCreateBrokerageBillScreen()));
      await tester.pumpAndSettle();
      await body(posts);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    }, () => MockClient((request) async {
          http.Response json(Object body) =>
              http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
          if (request.method == 'POST') {
            posts.add(jsonDecode(request.body) as Map<String, dynamic>);
            return json({'success': true, 'message': 'Created'});
          }
          if (request.url.queryParameters['view'] == 'eligible_challans') {
            return json({
              'success': true,
              'results': [
                for (final id in [1, 2])
                  {'delivery_challan': id, 'challan_number': 'DC-$id', 'product_name': 'Toor', 'brokerage_rate': '200.0000'},
              ],
            });
          }
          return json({
            'success': true,
            'data': {
              'billing_companies': [{'value': 'settings:1', 'label': 'Admin Company'}],
              'sellers': [{'id': 3, 'username': 'Seller Three'}],
              'commission_types': [{'value': 'per_quantity', 'label': 'Per quantity'}],
            },
          });
        }));
  }

  Future<void> fill(WidgetTester tester, {required String rate}) async {
    await choose(tester, 'Seller *', 'Seller Three');
    await choose(tester, 'Billing company *', 'Admin Company');
    await tester.enterText(input('Default brokerage rate *'), rate);
    await tester.tap(find.text('DC-1'));
    await tester.tap(find.text('DC-2'));
    await tester.pumpAndSettle();
  }

  Future<void> create(WidgetTester tester) async {
    await tester.tap(find.text('Create Draft Bill'));
    await tester.pumpAndSettle();
  }

  testWidgets('line rates start empty; an empty one is billed at the default, a typed one at its own', (tester) async {
    await run(tester, (posts) async {
      await fill(tester, rate: '100');
      expect(find.text('200.0000'), findsNothing);
      expect(find.text('Default rate: 100'), findsNWidgets(2));
      final lines = find.ancestor(of: find.text('Default rate: 100'), matching: find.byType(TextFormField));
      await tester.enterText(lines.last, '150');
      await create(tester);
      expect(posts.single['default_brokerage_rate'], '100');
      expect(posts.single['line_overrides'], {
        '1': {'brokerage_rate': '100'},
        '2': {'brokerage_rate': '150'},
      });
    });
  });

  testWidgets('a default changed later is the one that is shown and billed', (tester) async {
    await run(tester, (posts) async {
      await fill(tester, rate: '200');
      await tester.enterText(input('Default brokerage rate *'), '100');
      await tester.pumpAndSettle();
      expect(find.text('Default rate: 100'), findsNWidgets(2));
      await create(tester);
      expect(posts.single['line_overrides']['1'], {'brokerage_rate': '100'});
    });
  });

  testWidgets('no rate at all: nothing is sent, so no bill of 0 by mistake', (tester) async {
    await run(tester, (posts) async {
      await fill(tester, rate: '0');
      await create(tester);
      expect(posts, isEmpty);
      expect(find.text('Enter a default brokerage rate, or a line rate for each selected challan.'), findsOneWidget);

      await tester.tap(find.text('OK')); // Close the message.
      await tester.pumpAndSettle();

      // With a rate on every line the default is not needed.
      final lines = find.ancestor(of: find.text('Default rate: 0'), matching: find.byType(TextFormField));
      await tester.enterText(lines.first, '12');
      await tester.enterText(lines.last, '15');
      await create(tester);
      expect(posts.single['line_overrides'], {
        '1': {'brokerage_rate': '12'},
        '2': {'brokerage_rate': '15'},
      });
    });
  });

  testWidgets('the bill date starts today; the period may be in the past', (tester) async {
    await run(tester, (_) async {
      final today = DateUtils.dateOnly(DateTime.now());
      Future<DatePickerDialog> open(String label) async {
        await tester.tap(input(label));
        await tester.pumpAndSettle();
        final picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        return picker;
      }

      expect((await open('Bill date *')).firstDate, today);
      expect((await open('Period From')).firstDate, DateTime(2020));
      expect((await open('Period To')).firstDate, DateTime(2020));
    });
  });
}
