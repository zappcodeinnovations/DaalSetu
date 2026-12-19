// Dashboard texts that come from the server or from date filters must still
// show in the chosen language: approval queues are matched by their fixed
// key, and month names in the period label are translated.
import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/modules/dashboard/model/dashboard_model.dart';
import 'package:daalsetu/modules/dashboard/view/admin_dashboard_sections.dart';
import 'package:daalsetu/utils/dashboard_filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Widget _host(Widget child, Locale locale) => GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: AppTranslations.fallbackLocale,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  testWidgets('approval queues show Hindi by key; an unknown queue keeps the server label',
      (tester) async {
    await tester.pumpWidget(_host(
      ApprovalsPanel(
        items: const [
          ApprovalItem(key: 'kyc', label: 'KYC approvals', count: 1),
          ApprovalItem(key: 'companies', label: 'Company approvals', count: 0),
          ApprovalItem(key: 'category_requests', label: 'Buyer category requests', count: 0),
          ApprovalItem(key: 'categories', label: 'Category approvals', count: 0),
          ApprovalItem(key: 'brands', label: 'Brand approvals', count: 0),
          ApprovalItem(key: 'branch_requests', label: 'Branch requests', count: 0),
          ApprovalItem(key: 'new_queue', label: 'Server only queue', count: 0),
        ],
        onOpened: () {},
      ),
      const Locale('hi', 'IN'),
    ));

    for (final english in [
      'KYC approvals',
      'Company approvals',
      'Buyer category requests',
      'Category approvals',
      'Brand approvals',
      'Branch requests',
    ]) {
      expect(find.text(english), findsNothing, reason: '"$english" still English');
    }
    expect(find.text('KYC मंज़ूरी'), findsOneWidget);
    expect(find.text('ब्रांच रिक्वेस्ट'), findsOneWidget);
    expect(find.text('Server only queue'), findsOneWidget);
  });

  testWidgets('period label translates the month name', (tester) async {
    late String shown;
    await tester.pumpWidget(_host(
      Builder(builder: (context) {
        shown = const DashboardFilterValue(month: '2026-03').displayLabel;
        return const SizedBox();
      }),
      const Locale('hi', 'IN'),
    ));
    expect(shown, 'मार्च 2026');
    expect(const DashboardFilterValue(month: '2026-03').label, 'March 2026',
        reason: 'the English label stays the same');
  });
}
