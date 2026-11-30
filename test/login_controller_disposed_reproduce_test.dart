import 'package:daalsetu/modules/Auth/login/controller/login_controller.dart';
import 'package:daalsetu/modules/Auth/login/view/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('after sign-up the new login screen keeps working text fields (old route removed)',
      (WidgetTester tester) async {
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/login',
      getPages: [
        GetPage(name: '/login', page: () => const LoginScreen()),
        GetPage(name: '/register', page: () => const Scaffold(body: Text('register'))),
      ],
    ));
    await tester.pumpAndSettle();
    Get.toNamed('/register');
    await tester.pumpAndSettle();
    // The register page sends the user back to a fresh login screen with the new mobile number.
    Get.offAllNamed('/login', arguments: {'mobile': '1472583690', 'registered': true});
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('1472583690'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('each login screen owns its controller and removes it when closed', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: LoginScreen()));
    await tester.pump();
    final state = tester.state(find.byType(LoginScreen));
    expect(Get.isRegistered<LoginController>(tag: 'login_${identityHashCode(state)}'), isTrue);
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
    await tester.pump();
    expect(Get.isRegistered<LoginController>(tag: 'login_${identityHashCode(state)}'), isFalse);
  });
}
