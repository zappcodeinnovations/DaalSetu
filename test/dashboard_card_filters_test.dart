import 'dart:convert';

import 'package:daalsetu/modules/dashboard/controller/dashboard_controller.dart';
import 'package:daalsetu/modules/dashboard/model/dashboard_model.dart';
import 'package:daalsetu/modules/dashboard/view/admin_dashboard_sections.dart';
import 'package:daalsetu/modules/dashboard/view/dashboard_page.dart';
import 'package:daalsetu/modules/seller/company/controller/seller_company_controller.dart';
import 'package:daalsetu/modules/seller/company/view/seller_company_view.dart';
import 'package:daalsetu/modules/users/controller/user_controller.dart';
import 'package:daalsetu/modules/users/view/user_view.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A Platform overview card opens its page on the matching tab; every other way in keeps the usual tab.
class _Dashboard extends DashboardController {
  @override
  Future<void> fetchDashboard({bool silent = false}) async {
    isLoading.value = false;
    dashboardData.value ??= DashboardModel.fromJson({
      'overview': {
        'registered_users': 3,
        'active_companies': 1,
        'total_buyers': 1,
        'total_sellers': 1,
        'total_transporters': 1,
      },
      'approvals': [
        {'key': 'companies', 'label': 'Company approvals', 'count': 1},
      ],
    });
  }
}

void main() {
  late List<Uri> asked;

  setUp(() {
    Get.testMode = true;
    asked = [];
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'role': 'admin', 'user_role': 'admin'});
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(Get.reset);

  http.Response answer(http.Request request) {
    asked.add(request.url);
    final path = request.url.path;
    if (path.endsWith('/api/users/')) {
      return http.Response(
        jsonEncode([
          for (final (id, role) in [(1, 'buyer'), (2, 'seller'), (3, 'transporter')])
            {'id': id, 'username': '$role-user', 'mobile': '900000000$id', 'role': role, 'is_active': true},
        ]),
        200,
      );
    }
    if (path.endsWith('/approvals/')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'results': [],
            'counts': {'all': 2, 'pending': 1, 'approved': 1, 'rejected': 0},
            'page': 1,
            'total_pages': 1,
          },
        }),
        200,
      );
    }
    if (path.contains('/notifications/')) {
      return http.Response('{"success": true, "results": [], "data": [], "count": 0, "unread_count": 0}', 200);
    }
    return http.Response('[]', 200);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> withDashboard(WidgetTester tester, Future<void> Function() body) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await http.runWithClient(() async {
      Get.put<DashboardController>(_Dashboard());
      await tester.pumpWidget(GetMaterialApp(
        initialRoute: '/dash',
        getPages: [
          GetPage(name: '/dash', page: () => AdminDashboardScreen()),
          GetPage(name: AppRoutes.users, page: () => const UserScreen()),
          GetPage(name: AppRoutes.sellerCompany, page: () => const SellerCompanyView()),
        ],
      ));
      await settle(tester);
      await body();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    }, () => MockClient((request) async => answer(request)));
  }

  Future<void> tapCard(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(PlatformOverviewPanel), matching: find.text(label)));
    await settle(tester);
  }

  Future<void> back(WidgetTester tester) async {
    Get.back<void>();
    await settle(tester);
  }

  testWidgets('Buyers, Sellers and Transporters open their own tab, one after the other; Registered users opens All',
      (tester) async {
    await withDashboard(tester, () async {
      for (final (card, role, shown) in [
        ('Buyers', 'buyer', 1),
        ('Sellers', 'seller', 1),
        ('Transporters', 'transporter', 1),
        ('Registered users', 'all', 3),
      ]) {
        await tapCard(tester, card);
        final users = Get.find<UserController>();
        expect(users.selectedRole.value, role, reason: card);
        expect(users.filteredUsers, hasLength(shown), reason: card);
        await back(tester);
      }
    });
  });

  testWidgets('Active companies opens Approved; the approvals list still opens Pending', (tester) async {
    await withDashboard(tester, () async {
      await tapCard(tester, 'Active companies');
      expect(Get.find<SellerCompanyController>().approvalFilter.value, 'approved');
      expect(tester.widget<ChoiceChip>(find.byKey(const Key('approval-filter-approved'))).selected, isTrue);
      expect(asked.lastWhere((u) => u.path.endsWith('/approvals/')).queryParameters['status'], 'approved');
      await back(tester);

      await tester.tap(find.text('Company approvals'));
      await settle(tester);
      expect(Get.find<SellerCompanyController>().approvalFilter.value, 'pending');
      expect(asked.lastWhere((u) => u.path.endsWith('/approvals/')).queryParameters['status'], 'pending');
    });
  });

  testWidgets('an unknown tab is ignored', (tester) async {
    await withDashboard(tester, () async {
      Get.toNamed(AppRoutes.users, arguments: {'role': 'nobody'});
      await settle(tester);
      expect(Get.find<UserController>().selectedRole.value, 'all');
      await back(tester);
      Get.toNamed(AppRoutes.sellerCompany, arguments: {'approval_status': 'nothing'});
      await settle(tester);
      expect(Get.find<SellerCompanyController>().approvalFilter.value, 'pending');
    });
  });
}
