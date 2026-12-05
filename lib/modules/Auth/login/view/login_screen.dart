import 'package:daalsetu/utils/mobile_number_formatter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';

import '../../../../routes/app_routes.dart';
import '../../widgets/auth_ui.dart';
import '../controller/login_controller.dart';

/// Sign in with the mobile number and password (the server's only sign-in method), as on the website.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final LoginController controller;

  /// Each login screen owns its controller. After sign-up the app opens a new login screen while the old
  /// one is being removed; sharing one controller let the old route close it (disposing the text fields)
  /// under the new screen ("TextEditingController was used after being disposed").
  late final String _tag = 'login_${identityHashCode(this)}';

  /// Opened right after creating an account.
  bool _justRegistered = false;

  @override
  void initState() {
    super.initState();
    // permanent: GetX would otherwise tie the controller to the route that is current right now - on a
    // fresh start that is the splash route - and close it when that route goes, emptying the text fields
    // behind the screen (the first login then sent a blank mobile number). This screen deletes it in dispose.
    controller = Get.put(LoginController(), tag: _tag, permanent: true);
    final arguments = Get.arguments;
    if (arguments is Map && arguments['mobile'] != null) {
      controller.usernameController.text = arguments['mobile'].toString();
    }
    _justRegistered = arguments is Map && arguments['registered'] == true;
  }

  @override
  void dispose() {
    if (Get.isRegistered<LoginController>(tag: _tag)) Get.delete<LoginController>(tag: _tag, force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Sign in',
      subtitle: 'Use the mobile number and password of your DaalSetu account.',
      child: AutofillGroup(
        child: Form(
          key: controller.formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(() {
                final error = controller.errorMessage.value;
                if (error.isNotEmpty) return AuthBanner(error);
                if (_justRegistered) {
                  return const AuthBanner(
                    'Your account is created. Sign in with your mobile number and password.',
                    kind: AuthBannerKind.success,
                  );
                }
                return const SizedBox.shrink();
              }),
              AuthField(
                label: 'Mobile number',
                controller: controller.usernameController,
                prefixIcon: IconlyLight.call,
                prefixText: '+91  ',
                keyboardType: TextInputType.phone,
                // 10 digits only: an autofilled +91 / 0 is dropped, not cut into a wrong number.
                inputFormatters: const [MobileNumberFormatter()],
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber, AutofillHints.username],
                onChanged: (_) => controller.errorMessage.value = '',
                validator: (value) {
                  final mobile = value?.trim() ?? '';
                  if (mobile.isEmpty) return 'Enter your mobile number.';
                  if (!RegExp(r'^\d{10}$').hasMatch(mobile)) return 'Enter a valid 10-digit mobile number.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Obx(() {
                final visible = controller.isPasswordVisible.value;
                return AuthField(
                  label: 'Password',
                  controller: controller.passwordController,
                  prefixIcon: IconlyLight.lock,
                  obscure: !visible,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onChanged: (_) => controller.errorMessage.value = '',
                  onSubmitted: (_) => controller.login(),
                  suffix: IconButton(
                    key: const Key('login_password_visibility_toggle'),
                    tooltip: visible ? 'Hide password' : 'Show password',
                    focusNode: FocusNode(skipTraversal: true),
                    onPressed: controller.togglePasswordVisibility,
                    icon: Icon(
                      visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: AuthColors.muted,
                      size: 20,
                    ),
                  ),
                  validator: (value) => (value?.isEmpty ?? true) ? 'Enter your password.' : null,
                );
              }),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Obx(
                      () => InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => controller.rememberMobile.toggle(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Checkbox(
                                key: const Key('login_remember_mobile'),
                                value: controller.rememberMobile.value,
                                onChanged: (v) => controller.rememberMobile.value = v ?? false,
                                activeColor: AuthColors.action,
                                side: const BorderSide(color: AuthColors.fieldLine, width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                visualDensity: VisualDensity.compact,
                              ),
                              Flexible(
                                child: Text('Remember my number',
                                    style: GoogleFonts.inter(fontSize: 14, color: AuthColors.ink)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  AuthLink('Forgot password?', onTap: () => Get.toNamed(AppRoutes.forgotPassword)),
                ],
              ),
              const SizedBox(height: 14),
              Obx(
                () => AuthButton(
                  label: 'Sign in',
                  busyLabel: 'Signing in…',
                  loading: controller.isLoading.value,
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    controller.login();
                  },
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('New to DaalSetu?', style: GoogleFonts.inter(fontSize: 14.5, color: AuthColors.muted)),
                  AuthLink('Create an account', onTap: () => Get.toNamed(AppRoutes.register)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
