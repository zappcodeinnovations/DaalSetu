import 'package:daalsetu/modules/seller/notifications/model/notification_model.dart';
import 'package:daalsetu/services/realtime_notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Requirement notifications open Buyer Requirements (the web Buyer Offers page was merged into it), also when
/// the requirement they name was deleted since.
void main() {
  Future<String> routeFor(WidgetTester tester, String role, String url, {String title = 'Buyer Offer Accepted'}) async {
    SharedPreferences.setMockInitialValues({'role': role});
    FlutterSecureStorage.setMockInitialValues({'user_role': role, 'access_token': 'test-token'});
    Get.testMode = true;
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: Text('home'))));
    // a tap within 500 ms of the last one is ignored (double-tap guard), so each test waits it out
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.runAsync(() => RealtimeNotificationService.navigateToTarget(AppNotificationModel(
          id: 3,
          title: title,
          message: 'A requirement notification.',
          type: 'system',
          redirectUrl: url,
          isRead: false,
        )));
    await tester.pump();
    final route = Get.currentRoute;
    // leave the opened page before its controllers start polling
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));
    Get.reset();
    return route;
  }

  testWidgets('a seller opens a new requirement notification on Buyer Requirements', (tester) async {
    final route = await routeFor(tester, 'seller', '/rfq/RFQ-20261204-0001/', title: 'New Broadcast Requirement (RFQ)');
    expect(route, contains('SellerRfqListView'));
  });

  testWidgets('a buyer opens an accepted deal notification on their requirements', (tester) async {
    final route = await routeFor(tester, 'buyer', '/rfqs/');
    expect(route, contains('BuyerRequestManagementView'));
  });

  testWidgets('an admin opens a deal waiting for approval on Deal Approvals', (tester) async {
    final route = await routeFor(tester, 'admin', '/rfqs/?tab=approvals', title: 'Final Confirmation Required');
    expect(route, contains('AdminModuleListScreen'));
  });
}
