import 'dart:ui';
import 'package:iconly/iconly.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/glass_widgets.dart';
import '../../../theme/theme_controller.dart';
import '../../../utils/app_preferences.dart';
import '../../../services/realtime_notification_service.dart';
import '../../../services/auth_services.dart';
import '../../admin_catalog/view/admin_module_list_screen.dart';
import '../../admin_catalog/view/admin_roles_screen.dart';
import '../../seller/common/seller_ui.dart';
import '../../../services/seller_services.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import '../../../utils/app_snackbar.dart';
import '../../../widgets/app_shell.dart';
import 'package:daalsetu/modules/dashboard/view/simplified_trading_demo_view.dart';
import 'package:daalsetu/widgets/confirm_actions.dart';
import 'package:daalsetu/services/panel_service.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_drawer.dart' show switchPanelFromMenu;

class SettingsScreen extends StatelessWidget {
  SettingsScreen({super.key});

  final ThemeController themeController = Get.find<ThemeController>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: "Settings",
        subtitle: "Manage your administrative preferences",
        leading: const AppBarLeading(),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            /// ACCOUNT SECTION
            _sectionLabel(context, "ACCOUNT"),
            const SizedBox(height: 10),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildTile(
                    context,
                    icon: IconlyLight.profile,
                    title: "Profile",
                    subtitle: "View and edit profile details",
                    onTap: () => Get.toNamed(AppRoutes.profile_page),
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: IconlyLight.work,
                    title: "Register Company",
                    subtitle: "Add or update your company profile",
                    // Company registration opens once the KYC is approved.
                    onTap: () {
                      if (KycLock.guard(context, 'company')) return;
                      Get.toNamed(AppRoutes.sellerCompany);
                    },
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: IconlyLight.lock,
                    title: "Change Password",
                    subtitle: "Update your account password",
                    onTap: () => Get.toNamed(AppRoutes.change_password),
                  ),
                  FutureBuilder<String?>(
                    future: AppPreferences.getRole(),
                    builder: (context, snapshot) {
                      const managerRoles = {
                        'super_admin',
                        'admin',
                        'seller',
                        'buyer',
                        'transporter',
                        'both_sellerandbuyer',
                      };
                      final role = (snapshot.data ?? '').toLowerCase();
                      if (!managerRoles.contains(role)) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        children: [
                          _glassDivider(context),
                          _buildTile(
                            context,
                            icon: Icons.admin_panel_settings_outlined,
                            title: "Sub Admins",
                            subtitle: "Create and manage your team accounts",
                            // Locked until KYC approval and company registration (as in the menu).
                            onTap: () => KycLock.guard(context, 'salesman') ? null : Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminModuleListScreen(
                                  moduleKey: 'salesman',
                                  showAdminDrawer: false,
                                ),
                              ),
                            ),
                          ),
                          _glassDivider(context),
                          _buildTile(
                            context,
                            icon: Icons.badge_outlined,
                            title: "Roles",
                            subtitle: "Create and manage Sub Admin roles",
                            onTap: () => KycLock.guard(context, 'roles') ? null : Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminRolesScreen(
                                  showAdminDrawer: false,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  // Buyer & Seller account: switch panel without logging out.
                  FutureBuilder<List<String?>>(
                    future: Future.wait([AppPreferences.getAccountRole(), AppPreferences.getActivePanel()]),
                    builder: (context, snapshot) {
                      final data = snapshot.data;
                      if (data == null || data[0] != AppPreferences.combinedRole) {
                        return const SizedBox.shrink();
                      }
                      final current = (data[1] == null || data[1]!.isEmpty) ? AppPreferences.defaultPanel : data[1]!;
                      final other = PanelService.other(current);
                      return Column(
                        children: [
                          _glassDivider(context),
                          _buildTile(
                            context,
                            icon: Icons.swap_horiz_rounded,
                            title: "Switch to ${PanelService.label(other)} panel",
                            subtitle: "You are in the ${PanelService.label(current)} panel",
                            onTap: () => switchPanelFromMenu(other),
                          ),
                        ],
                      );
                    },
                  ),
                  // Re-approval request is only for party users; the server accepts it only for rejected KYC.
                  FutureBuilder<String?>(
                    future: AppPreferences.getRole(),
                    builder: (context, snapshot) {
                      const partyRoles = {'seller', 'buyer', 'transporter', 'both_sellerandbuyer'};
                      if (!partyRoles.contains(snapshot.data)) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        children: [
                          _glassDivider(context),
                          _buildTile(
                            context,
                            icon: IconlyLight.shield_done,
                            title: "Request KYC Re-approval",
                            subtitle: "Ask admin to review your rejected KYC again",
                            onTap: () async {
                              final ok = await SellerUi.confirm(
                                "KYC Re-approval",
                                "Send your KYC to the admin for review again?",
                                confirmText: "Send Request",
                              );
                              if (ok) {
                                await SellerUi.run(SellerServices.requestKycApproval);
                              }
                            },
                          ),
                        ],
                      );
                    },
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: Icons.delete_outline_rounded,
                    title: "Delete Account",
                    subtitle: "Deactivate your account and sign out",
                    foregroundColor: theme.colorScheme.error,
                    onTap: () => _showDeleteAccountDialog(context),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 26),

            /// PREFERENCES SECTION
            _sectionLabel(context, "PREFERENCES"),
            const SizedBox(height: 10),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Obx(
                () => _buildSwitchTile(
                  context,
                  icon: themeController.isDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  iconColor: AppTheme.secondaryOrange,
                  title: "Dark Theme",
                  subtitle: themeController.isDark
                      ? "Dark background with high contrast"
                      : "Light background with fresh tones",
                  value: themeController.isDark,
                  onChanged: (val) {
                    if (val) {
                      themeController.setDarkTheme();
                    } else {
                      themeController.setLightTheme();
                    }
                  },
                ),
              ),
            ),

            const SizedBox(height: 26),

            /// APP INFO
            _sectionLabel(context, "APP INFORMATION"),
            const SizedBox(height: 10),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildTile(
                    context,
                    icon: IconlyLight.info_square,
                    title: "About App",
                    subtitle: "DaalSetu v1.0 • Enterprise Agritech Platform",
                    onTap: () => _showInfoDialog(
                      context,
                      "About App",
                      "DaalSetu is an enterprise agritech marketplace empowering Buyers, Sellers, and Transporters with seamless commodities trading and logistics.",
                    ),
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: IconlyLight.document,
                    title: "Terms & Conditions",
                    onTap: () => _showUrlDialog(
                      context,
                      "Terms & Conditions",
                      "https://www.daall-setu.com/terms-and-conditions/",
                    ),
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: IconlyLight.shield_done,
                    title: "Privacy Policy",
                    onTap: () => _showUrlDialog(
                      context,
                      "Privacy Policy",
                      "https://www.daall-setu.com/privacy-policy/",
                    ),
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: Icons.preview_outlined,
                    title: "UI Prototype Preview",
                    subtitle: "Experience the simplified Mandi Trading layout",
                    onTap: () => Get.to(() => const SimplifiedTradingDemoView()),
                  ),
                ],
              ),
            ),

            // const SizedBox(height: 26),
            // /// SUPPORT
            // _sectionLabel(context, "SUPPORT"),
            // const SizedBox(height: 10),
            // GlassCard(
            //   padding: EdgeInsets.zero,
            //   child: _buildTile(
            //     context,
            //     icon: IconlyLight.call,
            //     title: "Help & Support",
            //     subtitle: "Contact support team",
            //     onTap: () {},
            //   ),
            // ),

            const SizedBox(height: 32),

            /// LOGOUT BUTTON
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: theme.colorScheme.error.withValues(alpha: 0.08),
                border: Border.all(
                  color: theme.colorScheme.error.withValues(alpha: 0.2),
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Get.defaultDialog(
                      title: "Log Out",
                      middleText: "Do you want to log out?",
                      actions: confirmActions(
                        confirmText: "OK",
                        cancelText: "NO",
                        color: theme.colorScheme.error,
                        onConfirm: () async {
                          Get.back();
                          await AppPreferences.logout();
                          if (Get.isRegistered<RealtimeNotificationService>()) {
                            RealtimeNotificationService.to.clearOnLogout();
                          }
                          Get.offAllNamed(AppRoutes.login);
                        },
                      ),
                    );
                  },
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          IconlyLight.logout,
                          color: theme.colorScheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Log Out",
                          style: GoogleFonts.poppins(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
            Center(
              child: Text(
                "Version 1.0.0",
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: Theme.of(context).textTheme.bodySmall?.color,
      ),
    );
  }

  Widget _glassDivider(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: Theme.of(context).dividerColor,
      indent: 64,
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Color? foregroundColor,
  }) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              GlassIconBox(icon: icon, color: foregroundColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                        color: foregroundColor ?? theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ]
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Icon(
                IconlyLight.arrow_right_2,
                size: 16,
                color: foregroundColor ?? theme.iconTheme.color,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteAccountDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DeleteAccountDialog(),
    );
  }

  Widget _buildSwitchTile(
    BuildContext context, {
    required IconData icon,
    Color? iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              GlassIconBox(icon: icon, color: iconColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: AppTheme.secondaryOrange,
                activeTrackColor: AppTheme.secondaryOrange.withValues(alpha: 0.38),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInfoDialog(BuildContext context, String title, String content) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? AppTheme.borderColor : AppTheme.borderLight,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    content,
                    style: GoogleFonts.inter(
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Get.back(),
                      child: Text(
                        "Close",
                        style: GoogleFonts.inter(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showUrlDialog(BuildContext context, String title, String url) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? AppTheme.borderColor : AppTheme.borderLight,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryOrange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          IconlyLight.document,
                          color: AppTheme.secondaryOrange,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Click Open to view the official $title in your browser:",
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: theme.textTheme.bodyMedium?.color,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.bgSecondary : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? AppTheme.borderColor : const Color(0xFFFFE0B2),
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      url,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.secondaryOrange,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.secondaryOrange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        onPressed: () {
                          Get.back();
                          _openUrl(url);
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text(
                          "Open",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => Get.back(),
                        child: Text(
                          "Cancel",
                          style: GoogleFonts.inter(
                            color: theme.textTheme.bodyMedium?.color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      AppSnackbar.snackbar(
        "Error",
        "Could not open link",
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  late final TextEditingController _passwordController;
  bool _isDeleting = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDark ? AppTheme.borderColor : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: theme.colorScheme.error,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Delete account?",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: theme.textTheme.titleMedium?.color,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Your account will be deactivated and you will be signed out. Existing business records will be preserved for audit purposes.",
              style: GoogleFonts.inter(
                fontSize: 13,
                height: 1.45,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              enabled: !_isDeleting,
              autofocus: true,
              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              decoration: InputDecoration(
                labelText: "Current password",
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onPressed: _isDeleting
              ? null
              : () async {
                  final password = _passwordController.text;
                  if (password.isEmpty) {
                    AppSnackbar.showError(
                      message: "Please enter your current password.",
                    );
                    return;
                  }
                  setState(() => _isDeleting = true);
                  try {
                    final message = await AuthService.deleteAccount(
                      currentPassword: password,
                    );
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    await AppPreferences.logout();
                    if (Get.isRegistered<RealtimeNotificationService>()) {
                      RealtimeNotificationService.to.clearOnLogout();
                    }
                    Get.offAllNamed(AppRoutes.login);
                    AppSnackbar.showSuccess(message: message);
                  } catch (error) {
                    if (mounted) {
                      setState(() => _isDeleting = false);
                    }
                    AppSnackbar.showError(message: error.toString());
                  }
                },
          icon: _isDeleting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.delete_outline_rounded, size: 18),
          label: Text(_isDeleting ? "Deleting..." : "Delete Account"),
        ),
        OutlinedButton(
          onPressed: _isDeleting ? null : () => Navigator.of(context).pop(),
          child: Text(
            "Cancel",
            style: TextStyle(
              color: theme.textTheme.bodyMedium?.color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
