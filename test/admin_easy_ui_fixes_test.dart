import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/view/admin_module_list_screen.dart';
import 'package:daalsetu/modules/admin_catalog/view/approve_deal_dialog.dart';
import 'package:daalsetu/modules/admin_dc/view/admin_dc_list_view.dart';
import 'package:daalsetu/modules/analytics/view/my_analytics_screen.dart';
import 'package:daalsetu/modules/seller/company/controller/seller_company_controller.dart';
import 'package:daalsetu/modules/seller/company/view/seller_company_view.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Six small Admin UI tickets (ClickUp, 8-10 Dec 2026).
class _Reviewer extends SellerCompanyController {
  @override
  // ignore: must_call_super
  void onInit() {
    isLoading.value = false;
    isReviewer.value = true;
    fetchApprovals();
  }

  @override
  Future<void> fetchCompanies() async {}

  @override
  Future<Map<String, dynamic>> loadApprovals({required String status, required String search, required int page}) async => {
        'status': status,
        'counts': {'all': 1, 'pending': 1, 'approved': 0, 'rejected': 0},
        'page': 1,
        'total_pages': 1,
        'results': [
          {
            'id': 1,
            'legal_name': 'ABC Traders',
            'documents': [
              {'label': 'PAN Card', 'url': ''},
            ],
            'approval_status': 'pending',
            'approval_status_label': 'Pending Approval',
          },
        ],
      };
}

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Color? _iconColor(WidgetTester tester, Finder button) =>
    IconTheme.of(tester.element(find.descendant(of: button, matching: find.byType(Icon)))).color;

Color? _foreground(WidgetTester tester, String label) => tester
    .widget<ButtonStyleButton>(find.ancestor(of: find.text(label), matching: find.bySubtype<OutlinedButton>()))
    .style
    ?.foregroundColor
    ?.resolve({});

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test'});
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(Get.reset);

  for (final name in ['light', 'dark']) {
    testWidgets('company document preview has a white close button that closes it ($name)', (tester) async {
      _size(tester, const Size(900, 2400));
      Get.put<SellerCompanyController>(_Reviewer());
      await tester.pumpWidget(GetMaterialApp(
        theme: name == 'light' ? AppTheme.lightTheme : AppTheme.darkTheme,
        home: const SellerCompanyView(),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PAN Card'));
      await tester.pumpAndSettle();
      expect(find.byType(CloseButton), findsOneWidget);
      expect(_iconColor(tester, find.byType(CloseButton)), Colors.white);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.byType(CloseButton), findsNothing);
      expect(find.text('ABC Traders'), findsOneWidget);
    });
  }

  testWidgets('Approve company explains what approval does', (tester) async {
    _size(tester, const Size(900, 2400));
    Get.put<SellerCompanyController>(_Reviewer());
    await tester.pumpWidget(const GetMaterialApp(home: SellerCompanyView()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(
      find.text('Approve "ABC Traders"? Once approved, the user can start using this company immediately.'),
      findsOneWidget,
    );
  });

  testWidgets('empty Delivery Challans has no Refresh List button; the header refresh stays', (tester) async {
    _size(tester, const Size(450, 1200));
    await http.runWithClient(() async {
      await tester.pumpWidget(const GetMaterialApp(home: AdminChallanListView()));
      await tester.pumpAndSettle();
      expect(find.text('No Delivery Challans Yet'), findsOneWidget);
      expect(find.text('Refresh List'), findsNothing);
      expect(find.byTooltip('Refresh List'), findsOneWidget);
    }, () => MockClient((_) async => http.Response('{"success": true, "results": [], "data": []}', 200)));
  });

  testWidgets('Analytics filter shows dd/MM/yyyy and still sends yyyy-MM-dd', (tester) async {
    _size(tester, const Size(540, 1200));
    final asked = <Uri>[];
    await http.runWithClient(() async {
      await tester.pumpWidget(const GetMaterialApp(home: MyAnalyticsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('analytics-filters')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('From date'));
      await tester.tap(find.text('From date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final iso = DateTime.now().toIso8601String().substring(0, 10);
      expect(find.text(AppDate.date(iso)), findsOneWidget);
      expect(find.text(iso), findsNothing);
      await tester.tap(find.byKey(const Key('filters-apply')));
      await tester.pumpAndSettle();
      expect(asked.last.queryParameters['date_from'], iso);
      expect(find.text('${AppDate.date(iso)} to today'), findsOneWidget);
    }, () => MockClient((request) async {
          asked.add(request.url);
          return http.Response('{"kpis": [], "results": []}', 200);
        }));
  });

  testWidgets('Approve Deal button matches the title, on one centred line on a small phone', (tester) async {
    _size(tester, const Size(360, 800));
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(body: ApproveDealDialog(buyerName: 'Kisan Traders', offerTitle: 'Desi Chana')),
    ));
    await tester.pump();
    expect(find.text('Accept Interest'), findsNothing);
    final button = find.widgetWithText(FilledButton, 'Approve Deal');
    final label = find.descendant(of: button, matching: find.text('Approve Deal'));
    expect(tester.getSize(label).height, lessThan(30));
    expect((tester.getCenter(label).dx - tester.getCenter(button).dx).abs(), lessThan(1));
    expect(find.text('Enter remarks (optional)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> openModule(WidgetTester tester, String key, Future<void> Function() check) async {
    _size(tester, const Size(900, 2000));
    await http.runWithClient(() async {
      await tester.pumpWidget(GetMaterialApp(
        theme: AppTheme.lightTheme,
        home: AdminModuleListScreen(key: ValueKey(key), moduleKey: key),
      ));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await check();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }, () => MockClient((_) async => http.Response(
          jsonEncode({
            'success': true,
            'count': 1,
            'results': [
              {'id': 7, 'status': 'pending', 'buyer': {'name': 'Mariegold farm'}, 'categories': []},
            ],
          }),
          200,
        )));
  }

  testWidgets('Category Requests: Approve is green and Reject is red', (tester) async {
    await openModule(tester, 'category_requests', () async {
      expect(_foreground(tester, 'Approve'), AppTheme.successGreen);
      expect(_foreground(tester, 'Reject'), AppTheme.errorRed);
      expect(_foreground(tester, 'View'), isNot(AppTheme.successGreen));
    });
  });

  testWidgets('other modules keep their button colours', (tester) async {
    await openModule(tester, 'branch_requests', () async {
      expect(_foreground(tester, 'Approve'), _foreground(tester, 'View'));
      expect(_foreground(tester, 'Reject'), _foreground(tester, 'View'));
    });
  });
}
