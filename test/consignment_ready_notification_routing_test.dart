import 'package:daalsetu/modules/seller/notifications/model/notification_model.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/services/realtime_notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ClickUp 14yjutqj8g4: an Admin tapping "Consignment Ready" landed on the Negotiation page
/// (the notification also carries the offer / a negotiation link) instead of Consignment Management.
void main() {
  group('isConsignmentNotice', () {
    test('a consignment ready notice is recognised by its type, title or link', () {
      expect(RealtimeNotificationService.isConsignmentNotice(type: 'consignment'), isTrue);
      expect(RealtimeNotificationService.isConsignmentNotice(type: 'contract', title: 'Consignment Ready'), isTrue);
      expect(RealtimeNotificationService.isConsignmentNotice(title: 'Ready for loading'), isTrue);
      expect(RealtimeNotificationService.isConsignmentNotice(url: '/consignments/?contract_id=4'), isTrue);
    });

    test('offer, negotiation and challan notices are not consignment notices', () {
      expect(RealtimeNotificationService.isConsignmentNotice(type: 'interest', title: 'Counter Offer'), isFalse);
      expect(
        RealtimeNotificationService.isConsignmentNotice(url: '/products/5/interests/9/negotiation/'),
        isFalse,
      );
      expect(RealtimeNotificationService.isConsignmentNotice(title: 'Dispatch Bill Uploaded'), isFalse);
      expect(RealtimeNotificationService.isConsignmentNotice(), isFalse);
    });
  });

  testWidgets('the admin banner for a ready consignment opens Consignment Management', (tester) async {
    SharedPreferences.setMockInitialValues({'role': 'admin'});
    FlutterSecureStorage.setMockInitialValues({'user_role': 'admin', 'access_token': 'test-token'});
    Get.testMode = true;
    await tester.pumpWidget(GetMaterialApp(
      home: const Scaffold(body: Text('home')),
      getPages: [
        GetPage(
          name: AppRoutes.adminModule('consignments'),
          page: () => const Scaffold(body: Text('Consignment Management')),
        ),
      ],
    ));
    await tester.runAsync(() => RealtimeNotificationService.navigateToTarget(AppNotificationModel(
          id: 3,
          title: 'Consignment Ready',
          message: 'The seller marked the consignment ready for loading.',
          type: 'contract',
          referenceId: 9,
          relatedProduct: 5,
          redirectUrl: '/products/5/interests/9/negotiation/',
          isRead: false,
        )));
    await tester.pump();
    expect(Get.currentRoute, AppRoutes.adminModule('consignments'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));
    Get.reset();
  });
}
