// Buyer Offers was merged into Buyer Requirements (web and app): deal approvals are its second tab.
import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/repository/drawer_menu_service.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_module_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'access_token': 'dummy_token'});
  });

  test('the approvals module is Deal Approvals: awaiting / approved and Approve Deal', () {
    final config = AdminModules.byKey('buyer_offers');
    expect(config.title, 'Deal Approvals');
    expect(config.listEndpoint, '/api/buyer-offers/');
    expect(config.staticQuery, {'tab': 'approvals'});
    expect(config.filterOptions, ['buyer_confirmed', 'deal_confirmed']);
    final approve = config.customActions.singleWhere((action) => action.title == 'Approve Deal');
    expect(approve.isVisible!({'status': 'buyer_confirmed'}), isTrue);
    expect(approve.isVisible!({'status': 'deal_confirmed'}), isFalse);
  });

  test('the admin menu has Buyer Requirements and no separate Buyer Offers', () async {
    final sections = await DrawerMenuService().fetchMenu();
    final keys = [for (final section in sections) ...section.items.map((item) => item.key)];
    expect(keys, contains('buyer_requirements'));
    expect(keys, isNot(contains('buyer_offers')));
  });

  testWidgets('Buyer Requirements shows All Broadcasts and Deal Approvals, and the tab switches the list',
      (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: AdminModuleListScreen(moduleKey: 'buyer_requirements', showAdminDrawer: false),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Buyer Requirements'), findsOneWidget);
    expect(find.text('All Broadcasts'), findsOneWidget);
    expect(find.text('Deal Approvals'), findsOneWidget);

    await tester.tap(find.text('Deal Approvals'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    final approvals = find.byWidgetPredicate(
      (widget) => widget is AdminModuleListScreen && widget.moduleKey == 'buyer_offers',
    );
    expect(approvals, findsOneWidget);
    // Same page, its second tab: the title stays Buyer Requirements and the filters are the approval states.
    expect(find.text('Buyer Requirements'), findsOneWidget);
    expect(find.text('Awaiting Approval'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
  });
}
