import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../theme/glass_widgets.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import '../controller/change_password_controller.dart';

class ChangePasswordScreen extends StatelessWidget {
  ChangePasswordScreen({super.key});

  final controller = Get.put(ChangePasswordController());

  final RxBool _isOldPassHidden = true.obs;
  final RxBool _isNewPassHidden = true.obs;
  final RxBool _isConfirmPassHidden = true.obs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: AppBarLeading(
          child: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(IconlyLight.arrow_left_2, color: Colors.white, size: 20),
                  onPressed: () => Get.back(),
                )
              : null,
        ),
        title: "Change Password".tr,
        subtitle: "Update and secure your account credentials".tr,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Please enter your current password and your new desired password to update your account security.".tr,
                style: GoogleFonts.inter(
                  color: theme.textTheme.bodyMedium?.color,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),

                      // Glass Form Card
                      GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildPasswordField(
                              context: context,
                              label: "Old Password".tr,
                              hint: "Enter old password".tr,
                              controller: controller.oldPasswordController,
                              obscureText: _isOldPassHidden,
                            ),
                            const SizedBox(height: 20),
                            _buildPasswordField(
                              context: context,
                              label: "New Password".tr,
                              hint: "Enter new password".tr,
                              controller: controller.newPasswordController,
                              obscureText: _isNewPassHidden,
                            ),
                            const SizedBox(height: 20),
                            _buildPasswordField(
                              context: context,
                              label: "Confirm Password".tr,
                              hint: "Confirm new password".tr,
                              controller:
                                  controller.confirmPasswordController,
                              obscureText: _isConfirmPassHidden,
                            ),
                            const SizedBox(height: 16),

                            // Dynamic Password Requirements Card
                            Obx(() {
                              final hasMinLength = controller.hasMinLength;
                              final hasLetter = controller.hasLetter;
                              final hasNumber = controller.hasNumber;
                              final hasSymbol = controller.hasSymbol;
                              final isAllValid = controller.isNewPasswordValid;

                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isAllValid
                                      ? Colors.green.withValues(alpha: 0.08)
                                      : theme.colorScheme.primary
                                          .withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isAllValid
                                        ? Colors.green.withValues(alpha: 0.3)
                                        : theme.colorScheme.primary
                                            .withValues(alpha: 0.15),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          isAllValid
                                              ? IconlyBold.shield_done
                                              : IconlyLight.info_square,
                                          color: isAllValid
                                              ? Colors.green
                                              : theme.colorScheme.primary,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          "Password Requirements".tr,
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isAllValid
                                                ? Colors.green
                                                : theme.textTheme.bodyLarge?.color,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    _buildRequirementItem(
                                      theme: theme,
                                      isValid: hasMinLength,
                                      text: "At least 8 characters".tr,
                                    ),
                                    const SizedBox(height: 6),
                                    _buildRequirementItem(
                                      theme: theme,
                                      isValid: hasLetter,
                                      text: "Contains at least 1 letter (a-z, A-Z)".tr,
                                    ),
                                    const SizedBox(height: 6),
                                    _buildRequirementItem(
                                      theme: theme,
                                      isValid: hasNumber,
                                      text: "Contains at least 1 number (0-9)".tr,
                                    ),
                                    const SizedBox(height: 6),
                                    _buildRequirementItem(
                                      theme: theme,
                                      isValid: hasSymbol,
                                      text: "Contains at least 1 symbol (!@#\$%)".tr,
                                    ),
                                  ],
                                ),
                              );
                            }),

                            const SizedBox(height: 28),

                            // Button
                            Obx(
                              () => GlassButton(
                                isLoading: controller.isLoading.value,
                                onPressed: controller.changePassword,
                                gradientColors: [
                                  theme.colorScheme.primary,
                                  const Color(0xFFFF8F00),
                                ],
                                child: Text(
                                  "Update Password".tr,
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
  }

  Widget _buildPasswordField({
    required BuildContext context,
    required String label,
    required String hint,
    required TextEditingController controller,
    required RxBool obscureText,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.bodyLarge?.color,
          ),
        ),
        const SizedBox(height: 8),
        Obx(
          () => GlassTextField(
            controller: controller,
            obscureText: obscureText.value,
            hintText: hint,
            prefixIcon: IconlyLight.lock,
            suffixIcon: IconButton(
              icon: Icon(
                obscureText.value ? IconlyLight.hide : IconlyLight.show,
                color: theme.textTheme.bodyMedium?.color,
                size: 20,
              ),
              onPressed: () => obscureText.value = !obscureText.value,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRequirementItem({
    required ThemeData theme,
    required bool isValid,
    required String text,
  }) {
    final activeColor = const Color(0xFF2E7D32);
    final isDark = theme.brightness == Brightness.dark;
    final inactiveColor = isDark
        ? Colors.white38
        : theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6) ??
            Colors.grey;

    return Row(
      children: [
        Icon(
          isValid ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 15,
          color: isValid ? activeColor : inactiveColor,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: isValid ? FontWeight.w500 : FontWeight.w400,
            color: isValid ? activeColor : inactiveColor,
          ),
        ),
      ],
    );
  }
}

