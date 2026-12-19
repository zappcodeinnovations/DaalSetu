import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Future<void> _pumpHindi(WidgetTester tester, VoidCallback onTap) async {
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: const Locale('hi', 'IN'),
      fallbackLocale: AppTranslations.fallbackLocale,
      home: Scaffold(
        body: Center(
          child: ElevatedButton(onPressed: onTap, child: const Text('go')),
        ),
      ),
    ),
  );
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
}

/// AppSnackbar allows one error dialog at a time (static flag): close it so
/// the next test can open its own.
Future<void> _closeDialog(WidgetTester tester) async {
  Get.back<void>();
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  testWidgets('error message shows in Hindi and is still treated as an error', (tester) async {
    await _pumpHindi(
      tester,
      () => AppSnackbar.showError(message: 'Please enter your current password.'),
    );
    // Errors open the centred error dialog; the text and heading are Hindi.
    expect(find.byKey(const Key('app-error-dialog')), findsOneWidget);
    expect(find.text('कृपया अपना अभी का पासवर्ड डालें।'), findsOneWidget);
    expect(find.text('कुछ गड़बड़ हो गई'), findsOneWidget);
    expect(find.text('ठीक है'), findsOneWidget);
    await _closeDialog(tester);
  });

  testWidgets('English error words still decide red vs green after translation', (tester) async {
    // snackbar(title, message) has no colour: AppSnackbar reads the English words.
    await _pumpHindi(tester, () => AppSnackbar.snackbar('', 'Failed to load menu.\n@error'));
    expect(find.byKey(const Key('app-error-dialog')), findsOneWidget);
    expect(find.text('मेनू लोड नहीं हो पाया।\n@error'), findsOneWidget);
    await _closeDialog(tester);
  });

  testWidgets('params are filled into the translated message', (tester) async {
    await _pumpHindi(
      tester,
      () => AppSnackbar.showError(
        message: 'Failed to load menu.\n@error',
        params: {'error': 'timeout'},
      ),
    );
    expect(find.byKey(const Key('app-error-dialog')), findsOneWidget);
    expect(find.text('मेनू लोड नहीं हो पाया।\ntimeout'), findsOneWidget);
    await _closeDialog(tester);
  });

  testWidgets('message without a key is shown unchanged', (tester) async {
    await _pumpHindi(tester, () => AppSnackbar.showSuccess(message: 'Seller ABC saved'));
    expect(find.text('Seller ABC saved'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('notice OK button is translated', (tester) async {
    await _pumpHindi(tester, () => AppSnackbar.showNotice('Unread'));
    expect(find.text('बिना पढ़े'), findsOneWidget);
    expect(find.text('ठीक है'), findsOneWidget);
    await _closeDialog(tester);
  });
}
