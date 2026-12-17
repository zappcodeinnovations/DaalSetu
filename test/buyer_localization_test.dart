import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/l10n/buyer_translations.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/widgets/language_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.locale = null;
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
  });

  test('All supported languages have matching keys with English', () {
    final enKeys = BuyerTranslations.en.keys.toSet();
    expect(BuyerTranslations.hi.keys.toSet(), enKeys);
    expect(BuyerTranslations.mr.keys.toSet(), enKeys);
    expect(BuyerTranslations.gu.keys.toSet(), enKeys);
  });

  test('Language preference persists and resolves locale for EN, HI, MR, GU', () async {
    expect(await AppPreferences.getLanguageCode(), 'en');
    for (final lang in AppTranslations.supportedLanguages) {
      await AppPreferences.setLanguageCode(lang.code);
      expect(await AppPreferences.getLanguageCode(), lang.code);
      expect(AppTranslations.localeForCode(lang.code), lang.locale);
    }
  });

  testWidgets('Buyer UI strings render in English, Hindi, Marathi, and Gujarati', (
    tester,
  ) async {
    Future<void> pumpForLocale(Locale locale) async {
      Get.reset();
      Get.testMode = true;
      Get.locale = locale;
      await tester.pumpWidget(
        GetMaterialApp(
          key: ValueKey(locale.languageCode),
          translations: AppTranslations(),
          locale: locale,
          fallbackLocale: AppTranslations.fallbackLocale,
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  Text('Dashboard'.tr),
                  Text('Products'.tr),
                  Text('Challan'.tr),
                  Text('Branch'.tr),
                  Text('Add Requirement'.tr),
                  ElevatedButton(
                    onPressed: () => showLanguagePickerSheet(context),
                    child: Text('App Language'.tr),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await pumpForLocale(AppTranslations.localeForCode('en'));
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Add Requirement'), findsOneWidget);

    await pumpForLocale(AppTranslations.localeForCode('hi'));
    expect(find.text('डैशबोर्ड'), findsOneWidget);
    expect(find.text('आवश्यकता जोड़ें'), findsOneWidget);

    await pumpForLocale(AppTranslations.localeForCode('mr'));
    expect(find.text('डॅशबोर्ड'), findsOneWidget);
    expect(find.text('गरज जोडा'), findsOneWidget);

    await pumpForLocale(AppTranslations.localeForCode('gu'));
    expect(find.text('ડેશબોર્ડ'), findsOneWidget);
    expect(find.text('જરૂરિયાત ઉમેરો'), findsOneWidget);

    // Language picker sheet renders all 4 options without overflow
    await tester.tap(find.text('એપની ભાષા'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(find.text('मराठी'), findsOneWidget);
    expect(find.text('ગુજરાતી'), findsOneWidget);
  });
}
