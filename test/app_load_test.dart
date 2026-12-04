import 'dart:convert';

import 'package:daalsetu/modules/buyer/offers/controller/buyer_offers_controller.dart';
import 'package:daalsetu/modules/nav_bar/controller/nav_controller.dart';
import 'package:daalsetu/modules/nav_bar/view/nav_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opening the app loads only the tab on screen; another tab loads when it is first opened.
void main() {
  testWidgets('a buyer app start asks the server only for the dashboard; Products loads when opened', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'buyer', 'user_id': '1'});
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(Get.reset);
    final calls = <String>[];
    final offers = [
      for (var i = 1; i <= 12; i++)
        {'id': i, 'title': 'Lot $i', 'category': {'id': 1, 'name': 'Dal'}, 'is_active': true, 'amount': '10',
         'remaining_quantity': '5', 'quantity_unit': 'qtl', 'status': 'available'},
    ];
    await http.runWithClient(() async {
      await tester.pumpWidget(GetMaterialApp(home: MainNavigationScreen()));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      int count(String path) => calls.where((c) => c.split('?').first == path).length;
      for (final path in ['/api/offers/today/', '/api/offers/pending/', '/api/offers/previous/',
          '/api/buyer/delivery-challans/', '/api/seller/branches/']) {
        expect(count(path), 0, reason: path);
      }
      expect(calls.where((c) => RegExp(r'^/api/products/\d+/').hasMatch(c)), isEmpty);
      expect(calls.length, lessThanOrEqualTo(8), reason: calls.join(' '));

      Get.find<BottomNavController>().changeIndex(1);
      await tester.pumpAndSettle();
      // Only the "All" list; every photo asked for once, also after a refresh.
      expect(count('/api/offers/today/'), 0);
      expect(calls.where((c) => RegExp(r'^/api/products/\d+/').hasMatch(c)).length, 10);
      await Get.find<BuyerOffersController>(tag: 'all').fetchOffers(silent: true);
      await tester.pumpAndSettle();
      await Get.find<BuyerOffersController>(tag: 'all').fetchOffers(silent: true);
      await tester.pumpAndSettle();
      final details = calls.where((c) => RegExp(r'^/api/products/\d+/').hasMatch(c)).toList();
      expect(details.length, details.toSet().length);
      tester.takeException();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 20));
    }, () => MockClient((request) async {
      calls.add('${request.url.path}${request.url.query.isEmpty ? '' : '?${request.url.query}'}');
      final path = request.url.path;
      Object body = {'success': true, 'results': [], 'data': []};
      if (path == '/api/products/') body = offers;
      if (RegExp(r'^/api/products/\d+/$').hasMatch(path)) body = {'id': 1, 'title': 'Lot', 'images': []};
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
    }));
  });
}
