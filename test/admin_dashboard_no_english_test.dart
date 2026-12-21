import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/modules/admin_notifications/controller/admin_notification_controller.dart';
import 'package:daalsetu/modules/dashboard/controller/dashboard_controller.dart';
import 'package:daalsetu/modules/dashboard/model/dashboard_model.dart';
import 'package:daalsetu/modules/dashboard/view/dashboard_page.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/modules/profile/model/profile_model.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Dashboard extends DashboardController {
  @override
  Future<void> fetchDashboard({bool silent = false}) async {}
}

class _Profile extends ProfileController {
  @override
  Future<void> fetchProfile({bool showError = false, bool silent = false}) async {}
}

class _Notifications extends AdminNotificationController {
  @override
  Future<void> fetchNotifications({bool isRefresh = false}) async {}
  @override
  Future<void> fetchUnreadCount() async {}
}

/// Names a user typed: the only English allowed. Everything else here is what the server really sends.
const _names = ['Zqname'];

final _json = <String, dynamic>{
  'header': {'name': 'Zqname', 'branch_code': '821', 'branch_name': 'Zqname', 'branch_location': 'Zqname'},
  'kpis': {'active_contracts': 2, 'gtv_mtd': 500000, 'at_risk_amount': 250000, 'deals_in_negotiation': 1},
  'overview': {'registered_users': 12, 'platform_revenue': 2500},
  'approvals': [
    for (final key in ['kyc', 'companies', 'category_requests', 'categories', 'brands', 'branch_requests'])
      {'key': key, 'label': 'English label', 'count': 1},
  ],
  'growth': {
    'labels': ['Nov 26', 'Dec 26'],
    'new_users': [1, 4],
    'new_buyers': [1, 2],
    'new_sellers': [0, 2],
    'new_companies': [1, 1],
    'transactions': [1, 1],
    'revenue': [45000, 250000],
  },
  'charts': {
    'gtv_deals': {'labels': ['15 Dec', '16 Dec'], 'gtv_values': [100000, 200000], 'deals_values': [1, 2]},
    'pipeline_by_stage': {
      'labels': ['Negotiation', 'Seller Confirmed', 'Buyer Confirmed', 'Deal Confirmed'],
      'counts': [1, 1, 1, 2],
      'values': [1, 1, 1, 2],
    },
    'commodity_mix': {'labels': ['Zqname'], 'volumes': [12000]},
    'top_buyers': {'labels': ['Zqname'], 'gtv_values': [146482.5]},
    'transporter_sla': {'labels': ['Zqname'], 'otd_percentages': [100]},
    'payments_receivables': {
      'labels': ['Current (0-15D)', '16-30 Days', '31-60 Days', 'Overdue 60D+'],
      'received': [540000, 1, 1, 1],
      'outstanding': [280000, 1, 1, 1],
    },
    'user_distribution': {'labels': ['Sellers', 'Buyers', 'Transporters', 'Admins'], 'counts': [5, 4, 2, 1]},
  },
  'branch_performance': [
    {'name': 'Zqname', 'admin': 'Zqname', 'sellers': 6, 'buyers': 4, 'contracts': 2, 'gtv_mtd': 1000, 'status': 'ACTIVE'},
    {'name': 'Zqname', 'admin': 'Zqname', 'sellers': 6, 'buyers': 4, 'contracts': 2, 'gtv_mtd': 1000, 'status': 'watchlist'},
  ],
  'recent_activities': [
    {'title': 'Deal Finalized', 'description': 'Zqname • Buyer: Zqname • Seller: Zqname', 'time': '10:53 14/12'},
  ],
  'admin_actions': [
    {'action': 'Category approved', 'object': 'Zqname', 'actor': 'Zqname', 'at': '2026-12-05T10:15:00+05:30'},
  ],
  'recent_contracts': [
    for (final status in ['Not tracked', 'Fully Paid'])
      {
        'id': '1', 'seller': 'Zqname', 'buyer': 'Zqname', 'commodity': 'Zqname', 'bag_count': '2000',
        'packing_weight_kg': '50.000', 'quantity': '1000.000 QTL', 'payment_status': status,
      },
  ],
};

/// KYC and GTV are written the same way in every language here.
Iterable<String> _english(String text) {
  var t = text;
  for (final name in _names) {
    t = t.replaceAll(name, '');
  }
  t = t.replaceAll(RegExp(r'\b(KYC|GTV)\b'), '');
  return RegExp(r'[A-Za-z]+').hasMatch(t) ? [text] : const [];
}

Set<String> _onScreen(WidgetTester tester) => {
      for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText, skipOffstage: false)))
        // Icons are text in their own font.
        if (!RegExp(r'^[\uE000-\uF8FF]|^[\u{F0000}-\u{10FFFF}]', unicode: true).hasMatch(p.text.toPlainText()))
          ..._english(p.text.toPlainText()),
    };

void main() {
  setUp(() {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({'admin_tour_completed_guest': true});
    FlutterSecureStorage.setMockInitialValues({'user_role': 'admin'});
  });
  tearDown(Get.reset);

  for (final code in ['hi', 'mr', 'gu']) {
    testWidgets('the whole admin dashboard shows no English in $code', (tester) async {
      Get.put<DashboardController>(_Dashboard())
        ..isLoading.value = false
        ..dashboardData.value = DashboardModel.fromJson(_json);
      Get.put<ProfileController>(_Profile()).profile.value =
          ProfileModel.fromJson({'id': 1, 'username': 'Zqname', 'first_name': 'Zqname', 'role': 'admin'});
      Get.put<AdminNotificationController>(_Notifications());
      tester.view.physicalSize = const Size(360, 7000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final locale = AppTranslations.supportedLanguages.firstWhere((l) => l.code == code).locale;
      await tester.pumpWidget(GetMaterialApp(
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: AppTranslations.fallbackLocale,
        home: AdminDashboardScreen(),
      ));
      await tester.pump(const Duration(seconds: 1));
      final found = _onScreen(tester);

      // Every tab of the growth and activity panels.
      for (final tab in ['Companies', 'Contracts', 'Revenue', 'Admin actions']) {
        await tester.tap(find.text(tab.tr).first);
        await tester.pump(const Duration(milliseconds: 400));
        found.addAll(_onScreen(tester));
      }

      // The bubbles that open when a bar is tapped.
      for (final chart in tester.widgetList<BarChart>(find.byType(BarChart))) {
        final data = chart.data;
        final group = data.barGroups.first;
        final tip = data.barTouchData.touchTooltipData.getTooltipItem(group, 0, group.barRods.first, 0);
        if (tip != null) found.addAll(_english(tip.text));
      }
      expect(found, isEmpty, reason: found.join('\n'));
    });
  }

  test('only labels, months and units are translated, never names', () {
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('hi', 'IN');
    expect(trActivityDetail('Buyer Brand • Buyer: Seller Ram'), 'Buyer Brand • खरीदार: Seller Ram');
    expect(trMonths('15 Dec'), '15 दिस');
    expect(trUnits('1000.000 QTL'), '1000.000 क्विंटल');
    Get.locale = const Locale('en', 'US');
    expect(trUnits('1000.000 QTL'), '1000.000 QTL');
    expect(trMonths('15 Dec'), '15 Dec');
  });
}
