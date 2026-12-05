import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';
import 'package:daalsetu/modules/Auth/login/model/login_model.dart';
import '../../../../services/auth_services.dart';
import '../../../../services/realtime_notification_service.dart';
import '../../../../utils/app_preferences.dart';
import '../../../../routes/app_routes.dart';

class LoginController extends GetxController {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  // The fields' own controllers. They are never swapped for new ones: a new, empty controller here would
  // not be the one the text field shows, and login would send a blank mobile number / password.
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  TextEditingController get usernameController => _usernameController;

  TextEditingController get passwordController => _passwordController;

  var isLoading = false.obs;
  final RxBool isPasswordVisible = false.obs;

  /// "Remember my number": the mobile number is kept on this phone for the next sign in (never the password).
  final rememberMobile = true.obs;

  /// Why the last sign in failed, shown above the form ('' when none).
  final errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    AppPreferences.getSavedMobile().then((saved) {
      if (saved != null && saved.isNotEmpty && _usernameController.text.isEmpty && !isClosed) {
        _usernameController.text = saved;
      }
    });
  }

  void togglePasswordVisibility() {
    isPasswordVisible.toggle();
    final text = passwordController.text;
    final currentOffset = passwordController.selection.baseOffset;
    final targetOffset = (currentOffset >= 0 && currentOffset <= text.length)
        ? currentOffset
        : text.length;
    passwordController.selection = TextSelection.fromPosition(
      TextPosition(offset: targetOffset),
    );
  }

  Future<void> login() async {
    final form = formKey.currentState;

    if (isLoading.value || form == null || !form.validate()) return;

    try {
      errorMessage.value = '';
      isLoading.value = true;

      final LoginResponse response = await AuthService.login(
        mobile: usernameController.text.trim(),
        password: passwordController.text.trim(),
      );

      final accountStatus = response.user.accountStatus.trim().toLowerCase();
      final status = response.user.status.trim().toLowerCase();
      final role = response.user.role.trim().toLowerCase();

      if (accountStatus != "active" || status != "active") {
        await AppPreferences.logout();
        if (Get.isRegistered<RealtimeNotificationService>()) {
          RealtimeNotificationService.to.clearOnLogout();
        }

        Get.defaultDialog(
          title: "Account Inactive",
          middleText: "Your account is not active.",
          textConfirm: "OK",
          confirmTextColor: Colors.white,
          onConfirm: () => Get.back(),
        );

        return;
      }

      final allowedRoles = [
        "super_admin",
        "admin",
        "seller",
        "transporter",
        "buyer",
        "both_sellerandbuyer",
        "sub_admin",
      ];
      if (!allowedRoles.contains(role)) {
        await AppPreferences.logout();
        if (Get.isRegistered<RealtimeNotificationService>()) {
          RealtimeNotificationService.to.clearOnLogout();
        }

        Get.dialog(
          Dialog(
            backgroundColor: const Color(0xFF151A27),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 70,
                    width: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1661EF).withValues(alpha: 0.15),
                    ),
                    child: const Icon(
                      IconlyLight.shield_done,
                      size: 40,
                      color: Color(0xFF1661EF),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Access Denied",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Your role does not have access to this portal.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF8A94A6),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1661EF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Get.back(),
                      child: const Text(
                        "OK",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        return;
      }

      await AppPreferences.setSavedMobile(rememberMobile.value ? usernameController.text.trim() : null);

      // Save tokens
      await AppPreferences.saveLoginData(
        accessToken: response.access,
        refreshToken: response.refresh,
        role: response.user.role,
        userId: response.user.id.toString(),
        username: response.user.username,
        activeBranchId: response.user.activeBranchId?.toString(),
        activeBranchCode: response.user.activeBranchCode,
        accountRole: response.user.accountRole,
        activePanel: response.user.activePanel,
      );

      if (Get.isRegistered<RealtimeNotificationService>()) {
        RealtimeNotificationService.to.startPolling();
      }

      // A Buyer & Seller account picks its panel on every login.
      if (response.user.requiresPanelSelection) {
        Get.offAllNamed(AppRoutes.choosePanel);
      } else {
        Get.offAllNamed(AppRoutes.mainNav);
      }
    } catch (e) {
      errorMessage.value = _friendlyError(e);
    } finally {
      isLoading.value = false;
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString().toLowerCase();
    // Too many wrong passwords: the server says how long the number is locked.
    if (text.contains('too many')) return error.toString();
    if (text.contains('suspended') || text.contains('deactivated')) return error.toString();
    if (text.contains("unauthorized") || text.contains("401")) {
      return "The mobile number or password is incorrect.";
    }
    if (text.contains("socket") || text.contains("internet")) {
      return "Check your internet connection and try again.";
    }
    if (text.contains("timeout")) {
      return "The server took too long to respond. Please try again.";
    }
    if (text.contains("server error") || text.contains("500")) {
      return "The server is temporarily unavailable. Please try again later.";
    }
    return "Sign-in failed. Please verify your details and try again.";
  }

  @override
  void onClose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.onClose();
  }
}
