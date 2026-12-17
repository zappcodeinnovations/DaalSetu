import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/widgets/app_tour_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AppTourController.dismiss();
  });

  testWidgets('Buyer tour prompt -> Take a Tour -> Next -> Finish persists completion', (
    tester,
  ) async {
    final key1 = GlobalKey();
    final key2 = GlobalKey();

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: AppTranslations.fallbackLocale,
        fallbackLocale: AppTranslations.fallbackLocale,
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                IconButton(
                  key: key1,
                  onPressed: () {},
                  icon: const Icon(Icons.menu),
                ),
                ElevatedButton(
                  key: key2,
                  onPressed: () => AppTourController.promptAndStart(
                    context: context,
                    steps: [
                      AppTourStep(
                        targetKey: key1,
                        titleKey: 'Side Menu',
                        descriptionKey:
                            'Open the menu anytime to access My Categories, Contracts, Consignments, Analytics, and Language Settings.',
                      ),
                      AppTourStep(
                        targetKey: key2,
                        titleKey: 'Post a Requirement',
                        descriptionKey:
                            'Tap here to post your commodity requirement and receive quotes from verified sellers.',
                      ),
                    ],
                    onCompleteOrSkip: () =>
                        AppPreferences.setBuyerTourCompleted(true),
                  ),
                  child: const Text('Start'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to DaalSetu'), findsOneWidget);
    expect(find.text('Take a Tour'), findsOneWidget);

    await tester.tap(find.text('Take a Tour'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Side Menu'), findsOneWidget);
    expect(find.text('Step 1 of 2'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Post a Requirement'), findsOneWidget);
    expect(find.text('Step 2 of 2'), findsOneWidget);

    await tester.tap(find.text('Finish'));
    await tester.pump();

    expect(find.text('Post a Requirement'), findsNothing);
    expect(await AppPreferences.isBuyerTourCompleted(), isTrue);
  });
}
