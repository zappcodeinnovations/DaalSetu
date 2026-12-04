import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:daalsetu/modules/admin_catalog/view/admin_drawer.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'user_role': 'seller', 'access_token': 'test-token'});
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('Seller Drawer renders modern hero header and all 5 role-based sections',
      (tester) async {
    tester.view.physicalSize = const Size(450, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          drawer: const AdminDrawer(activeKey: 'dashboard'),
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open drawer
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // 1. Verify Header
    expect(find.text('SELLER PANEL'), findsOneWidget);
    // The header's round button opens Settings (the drawer closes by tapping outside it).
    expect(find.byTooltip('Settings'), findsOneWidget);

    // 2. The same groups, names and order as the web sidebar (the top items have no title).
    final sellerItems = [
      'Dashboard',
      'My Analytic Dashboard',
      'Notifications',
      'My KYC',
      'Registered Company',
      'MASTERS',
      'Category Master',
      'Brand & Tag Master',
      'OFFER',
      'Create Offer',
      'My Products',
      'Buyer Requirements',
      'BRANCHES',
      'My Branches',
      'DEALS',
      'Contracts',
      'Consignment Management',
      'Delivery Challans',
      'SETTINGS',
      'Downloads',
      'Settings',
      'Logout',
    ];

    for (final item in sellerItems) {
      // The menu is a lazy list: scroll each item into view (they come in menu order).
      await tester.scrollUntilVisible(find.text(item), 80,
          scrollable: find.descendant(of: find.byType(AdminDrawer), matching: find.byType(Scrollable)).first);
      expect(find.text(item), findsOneWidget,
          reason: 'Seller Drawer must display $item');
    }
  });
}
