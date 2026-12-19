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
    AppTourController.dismiss();
  });

  tearDown(() {
    AppTourController.dismiss();
    Get.reset();
  });

  testWidgets(
    'Admin tour skips unmounted steps, advances Next -> Finish, and persists completion',
    (tester) async {
      final mountedKey1 = GlobalKey();
      final unmountedKey = GlobalKey();
      final mountedKey2 = GlobalKey();

      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ElevatedButton(
                    key: mountedKey1,
                    onPressed: () {
                      AppTourController.promptAndStart(
                        context: context,
                        subtitleKey:
                            'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.',
                        steps: [
                          AppTourStep(
                            targetKey: mountedKey1,
                            titleKey: 'Admin Menu',
                            descriptionKey:
                                'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.',
                          ),
                          AppTourStep(
                            targetKey: unmountedKey,
                            titleKey: 'Platform Overview',
                            descriptionKey:
                                'Monitor total users, active companies, live offers, and pending approvals at a glance.',
                          ),
                          AppTourStep(
                            targetKey: mountedKey2,
                            titleKey: 'Trading KPIs',
                            descriptionKey:
                                'See key numbers at a glance: active contracts, trade value, brokerage, pending dispatches, and active sellers and buyers.',
                          ),
                        ],
                        onCompleteOrSkip: () =>
                            AppPreferences.setAdminTourCompleted(true),
                      );
                    },
                    child: const Text('Start'),
                  ),
                  Container(
                    key: mountedKey2,
                    width: 100,
                    height: 40,
                    color: Colors.orange,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(await AppPreferences.isAdminTourCompleted(), isFalse);

      await tester.tap(find.text('Start'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Welcome to DaalSetu'), findsOneWidget);
      expect(
        find.text(
          'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Take a Tour'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 350));

      // Unmounted step was skipped, so total is 2 instead of 3.
      expect(find.text('Step 1 of 2'), findsOneWidget);
      expect(find.text('Admin Menu'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Step 2 of 2'), findsOneWidget);
      expect(find.text('Trading KPIs'), findsOneWidget);

      await tester.tap(find.text('Finish'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Trading KPIs'), findsNothing);
      expect(await AppPreferences.isAdminTourCompleted(), isTrue);
    },
  );

  testWidgets(
    'Back button dismisses active tour overlay without popping underlying route',
    (tester) async {
      final mountedKey = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                key: mountedKey,
                onPressed: () {
                  AppTourController.start(
                    context: context,
                    steps: [
                      AppTourStep(
                        targetKey: mountedKey,
                        titleKey: 'Admin Menu',
                        descriptionKey:
                            'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.',
                      ),
                    ],
                  );
                },
                child: const Text('Open Tour'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Tour'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Admin Menu'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Admin Menu'), findsNothing);
      expect(find.text('Open Tour'), findsOneWidget);
    },
  );
}
