// Admin app tour: language can be changed inside the tour (welcome box and
// each step card), and the step counter reads naturally in every language.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/widgets/app_tour_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    AppTourController.setLanguage = (code) async {
      await AppPreferences.setLanguageCode(code);
      Get.locale = AppTranslations.localeForCode(code);
    };
    AppTourController.dismiss();
  });

  tearDown(() {
    AppTourController.setLanguage = AppTranslations.setLanguage;
    AppTourController.dismiss();
    Get.reset();
  });

  final key1 = GlobalKey();
  final key2 = GlobalKey();

  List<AppTourStep> steps() => [
        AppTourStep(
          targetKey: key1,
          titleKey: 'Admin Menu',
          descriptionKey:
              'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.',
        ),
        AppTourStep(
          targetKey: key2,
          titleKey: 'Trading KPIs',
          descriptionKey:
              'See key numbers at a glance: active contracts, trade value, brokerage, pending dispatches, and active sellers and buyers.',
        ),
      ];

  Future<void> pumpApp(
    WidgetTester tester, {
    required Locale locale,
    required void Function(BuildContext) onStart,
  }) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: AppTranslations.fallbackLocale,
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  key: key1,
                  onPressed: () => onStart(context),
                  child: const Text('Start'),
                ),
                SizedBox(key: key2, width: 100, height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> pickLanguage(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await settle(tester);
  }

  testWidgets('welcome box: picking हिन्दी switches the text and saves the language',
      (tester) async {
    await pumpApp(
      tester,
      locale: const Locale('en', 'US'),
      onStart: (context) => AppTourController.promptAndStart(
        context: context,
        steps: steps(),
        showLanguageSwitcher: true,
        onCompleteOrSkip: () => AppPreferences.setAdminTourCompleted(true),
      ),
    );
    await tester.tap(find.text('Start'));
    await settle(tester);

    expect(find.text('Welcome to DaalSetu'), findsOneWidget);
    for (final name in ['English', 'हिन्दी', 'मराठी', 'ગુજરાતી']) {
      expect(find.text(name), findsOneWidget, reason: '$name chip missing');
    }

    await pickLanguage(tester, 'हिन्दी');

    expect(find.text('दालसेतु में आपका स्वागत है'), findsOneWidget);
    expect(find.text('टूर लें'), findsOneWidget);
    expect(await AppPreferences.getLanguageCode(), 'hi');
  });

  testWidgets('step card: language button switches the card text live',
      (tester) async {
    await pumpApp(
      tester,
      locale: const Locale('en', 'US'),
      onStart: (context) => AppTourController.start(
        context: context,
        steps: steps(),
        showLanguageSwitcher: true,
      ),
    );
    await tester.tap(find.text('Start'));
    await settle(tester);

    expect(find.text('Admin Menu'), findsOneWidget);
    expect(find.text('ગુજરાતી'), findsNothing, reason: 'chips hidden until tapped');

    await tester.tap(find.byKey(const ValueKey('tour-language-toggle')));
    await settle(tester);
    await pickLanguage(tester, 'ગુજરાતી');

    expect(find.text('એડમિન મેનુ'), findsOneWidget);
    expect(find.text('પગલું ૧ / ૨'), findsOneWidget);
    expect(await AppPreferences.getLanguageCode(), 'gu');
  });

  testWidgets('step counter keeps natural word order in Hindi', (tester) async {
    await pumpApp(
      tester,
      locale: const Locale('hi', 'IN'),
      onStart: (context) =>
          AppTourController.start(context: context, steps: steps()),
    );
    await tester.tap(find.text('Start'));
    await settle(tester);

    expect(find.text('चरण १ / २'), findsOneWidget);
  });

  testWidgets('without the flag the tour shows no language switcher (Buyer unchanged)',
      (tester) async {
    await pumpApp(
      tester,
      locale: const Locale('en', 'US'),
      onStart: (context) => AppTourController.promptAndStart(
        context: context,
        steps: steps(),
        onCompleteOrSkip: () async {},
      ),
    );
    await tester.tap(find.text('Start'));
    await settle(tester);

    expect(find.text('Welcome to DaalSetu'), findsOneWidget);
    expect(find.text('हिन्दी'), findsNothing);

    await tester.tap(find.text('Take a Tour'));
    await settle(tester);
    expect(find.byKey(const ValueKey('tour-language-toggle')), findsNothing);
    expect(find.text('Step 1 of 2'), findsOneWidget);
  });
}
