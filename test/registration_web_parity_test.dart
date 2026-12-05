import 'package:daalsetu/modules/Auth/register/controller/register_controller.dart';
import 'package:daalsetu/modules/Auth/register/view/register_page.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  test('registration payload matches the web/API contract', () {
    final controller = RegisterController();
    addTearDown(controller.dispose);
    controller.firstNameController.text = 'Test';
    controller.lastNameController.text = 'Buyer';
    controller.emailController.text = 'buyer@example.com';
    controller.mobileController.text = '9876543210';
    controller.companyNameController.text = 'Test Trading';
    controller.branchCodeController.text = ' ama462m ';
    controller.passwordController.text = 'password123';
    controller.confirmPasswordController.text = 'password123';
    controller.selectedRole = 'buyer';
    controller.selectedGender = 'male';
    controller.acceptTerms = true;

    expect(controller.buildFields(), {
      'mobile': '9876543210',
      'email': 'buyer@example.com',
      'first_name': 'Test',
      'last_name': 'Buyer',
      'company_name': 'Test Trading',
      'role': 'buyer',
      'branch_code': 'AMA462M',
      'gender': 'male',
      'password': 'password123',
      'confirm_password': 'password123',
      'accept_terms': 'true',
    });
  });

  testWidgets('mobile registration renders the same fields as web', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.lightTheme, home: const RegisterScreen()),
    );
    await tester.pump();

    expect(find.text('Create account'), findsNWidgets(2));   // title and button
    expect(find.byType(TextFormField), findsNWidgets(8));
    expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));
    for (final label in [
      'First name *', 'Last name *', 'Email *', 'Mobile number *', 'Company name *', 'I am a *',
      'Branch code *', 'Password *', 'Confirm password *',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Gender  (optional)'), findsOneWidget);
    expect(find.text('Already have an account?'), findsOneWidget);
    expect(find.byKey(const Key('register_accept_terms')), findsOneWidget);
    expect(find.textContaining('PAN'), findsNothing);
    expect(find.textContaining('GST'), findsNothing);
    expect(find.textContaining('Date of Birth'), findsNothing);
  });

  testWidgets('the branch code is required to create an account', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.lightTheme, home: const RegisterScreen()),
    );
    await tester.pump();
    final submit = find.text('Create account').last;
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Branch code is required.'), findsOneWidget);
    expect(find.text('Please accept the Terms & Conditions.'), findsOneWidget);
  });
}
