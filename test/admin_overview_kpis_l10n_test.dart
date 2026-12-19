import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/modules/dashboard/model/dashboard_model.dart';
import 'package:daalsetu/modules/dashboard/view/admin_overview_kpis_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('KPI category tabs show Hindi but still filter', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('hi', 'IN'),
        fallbackLocale: AppTranslations.fallbackLocale,
        home: AdminOverviewKpisView(kpis: KpiModel.fromJson(const {})),
      ),
    );
    await tester.pumpAndSettle();

    // Tab text is Hindi (Buyer key 'Contracts' = अनुबंध), English is gone.
    expect(find.widgetWithText(ChoiceChip, 'अनुबंध'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Contracts'), findsNothing);

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'अनुबंध'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'अनुबंध'));
    await tester.pumpAndSettle();

    // Only the Contracts section remains, its title translated.
    expect(find.text('Contracts & Deals'.tr), findsOneWidget);
    expect(find.text('Contracts & Deals'), findsNothing);
    // 'Trading & Finance' is also a tab: only the chip remains, not the section.
    expect(find.text('Trading & Finance'.tr), findsOneWidget);
    expect(find.text('Logistics & Operations'.tr), findsNothing);
  });
}
