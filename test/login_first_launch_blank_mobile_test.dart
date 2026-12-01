import 'package:daalsetu/modules/Auth/login/controller/login_controller.dart';
import 'package:daalsetu/modules/Auth/login/view/login_screen.dart';
import 'package:daalsetu/modules/onboarding/controller/onboarding_controller.dart';
import 'package:daalsetu/routes/app_pages.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// First launch: onboarding opens the login screen (Get.offAllNamed) and is removed. The login controller
/// must survive that, or login() reads new empty text fields and the server gets a blank mobile number
/// ("Sign-in failed. Please verify your details"; it worked only after restarting the app).
void main() {
  tearDown(Get.reset);

  testWidgets('typed mobile and password reach the controller after onboarding -> login', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(GetMaterialApp(initialRoute: AppRoutes.onboarding, getPages: AppPages.routes));
    await tester.pump();
    await tester.runAsync(() => Get.find<OnboardingController>().completeOnboarding());
    await tester.pumpAndSettle();

    final state = tester.state(find.byType(LoginScreen));
    final controller = Get.find<LoginController>(tag: 'login_${identityHashCode(state)}');
    await tester.enterText(find.byType(TextFormField).first, '9876543210');
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tester.pump();

    expect(controller.usernameController.text.replaceAll(RegExp(r'\D'), ''), '9876543210');
    expect(controller.passwordController.text, 'secret123');
    expect(tester.takeException(), isNull);
  });
}
