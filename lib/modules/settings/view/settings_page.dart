import 'dart:ui';
import 'package:iconly/iconly.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/glass_widgets.dart';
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
import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/modules/admin_guide/admin_task_guide.dart';
import 'package:daalsetu/modules/dashboard/view/dashboard_page.dart';
import 'package:daalsetu/widgets/language_picker_sheet.dart';
import 'package:daalsetu/modules/buyer/dashboard/view/buyer_dashboard_view.dart';
import 'package:daalsetu/modules/nav_bar/controller/nav_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: "Settings".tr,
        subtitle: "Manage your administrative preferences".tr,
        leading: const AppBarLeading(),
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<String?>>(
          future: Future.wait([
            AppPreferences.getRole(),
            AppPreferences.getAccountRole(),
            AppPreferences.getActivePanel(),
          ]),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final prefs = roleSnapshot.data ?? const <String?>[null, null, null];
            final role = (prefs[0] ?? '').toLowerCase();
            final accountRole = prefs[1];
            final activePanel = (prefs[2] == null || prefs[2]!.isEmpty)
                ? AppPreferences.defaultPanel
                : prefs[2]!;
            const managerRoles = {
              'super_admin',
              'admin',
              'seller',
              'buyer',
              'transporter',
              'both_sellerandbuyer',
            };
            const partyRoles = {'seller', 'buyer', 'transporter', 'both_sellerandbuyer'};

            return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            /// ACCOUNT SECTION
            _sectionLabel(context, "ACCOUNT".tr),
            const SizedBox(height: 10),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildTile(
                    context,
                    icon: IconlyLight.profile,
                    title: "Profile".tr,
                    subtitle: "View and edit profile details".tr,
                    onTap: () => Get.toNamed(AppRoutes.profilePage),
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: IconlyLight.work,
                    title: "Register Company".tr,
                    subtitle: "Add or update your company profile".tr,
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
                    title: "Change Password".tr,
                    subtitle: "Update your account password".tr,
                    onTap: () => Get.toNamed(AppRoutes.changePassword),
                  ),
                  if (managerRoles.contains(role))
                    Column(
                      children: [
                          _glassDivider(context),
                          _buildTile(
                            context,
                            icon: Icons.admin_panel_settings_outlined,
                            title: "Sub Admins".tr,
                            subtitle: "Create and manage your team accounts".tr,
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
                            title: "Roles".tr,
                            subtitle: "Create and manage Sub Admin roles".tr,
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
                      ),
                  // Buyer & Seller account: switch panel without logging out.
                  if (accountRole == AppPreferences.combinedRole)
                    Builder(
                      builder: (_) {
                        final other = PanelService.other(activePanel);
                        return Column(
                          children: [
                            _glassDivider(context),
                            _buildTile(
                              context,
                              icon: Icons.swap_horiz_rounded,
                              title: "Switch to ${PanelService.label(other)} panel".tr, // l10n-ignore: resolves to Buyer keys "Switch to Buyer/Seller panel"
                              subtitle: "You are in the @panel panel".trParams({"panel": PanelService.label(activePanel).tr}),
                              onTap: () => switchPanelFromMenu(other),
                            ),
                          ],
                        );
                      },
                    ),
                  if (partyRoles.contains(role))
                    Column(
                      children: [
                          _glassDivider(context),
                          _buildTile(
                            context,
                            icon: IconlyLight.shield_done,
                            title: "Request KYC Re-approval".tr,
                            subtitle: "Ask admin to review your rejected KYC again".tr,
                            onTap: () async {
                              final ok = await SellerUi.confirm(
                                "KYC Re-approval".tr,
                                "Send your KYC to the admin for review again?".tr,
                                confirmText: "Send Request".tr,
                              );
                              if (ok) {
                                await SellerUi.run(SellerServices.requestKycApproval);
                              }
                            },
                          ),
                        ],
                      ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: Icons.delete_outline_rounded,
                    title: "Delete Account".tr,
                    subtitle: "Deactivate your account and sign out".tr,
                    foregroundColor: theme.colorScheme.error,
                    onTap: () => _showDeleteAccountDialog(context),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 26),

            /// PREFERENCES
            _sectionLabel(context, "PREFERENCES".tr),
            const SizedBox(height: 10),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildTile(
                    context,
                    icon: Icons.translate_rounded,
                    title: "App Language".tr,
                    subtitle: AppTranslations.optionForCode(
                      AppTranslations.currentCode(),
                    ).nativeName,
                    onTap: () => showLanguagePickerSheet(context),
                  ),
                  if (role == 'buyer' ||
                      role == AppPreferences.combinedRole ||
                      role == 'buyer_seller' ||
                      role == 'both') ...[
                    _glassDivider(context),
                    _buildTile(
                      context,
                      icon: Icons.explore_outlined,
                      title: "Replay App Tour".tr,
                      subtitle: "Watch the Buyer Dashboard walkthrough again".tr,
                      onTap: () async {
                        await AppPreferences.setBuyerTourCompleted(false);
                        BuyerDashboardView.resetTourSession();
                        if (Get.isRegistered<BottomNavController>()) {
                          Get.find<BottomNavController>().changeIndex(0);
                        }
                        Get.until((route) =>
                            route.settings.name == AppRoutes.mainNav ||
                            route.isFirst);
                      },
                    ),
                  ],
                  if (role == 'admin' ||
                      role == 'super_admin' ||
                      role.contains('admin')) ...[
                    _glassDivider(context),
                    _buildTile(
                      context,
                      icon: Icons.explore_outlined,
                      title: "Replay App Tour".tr,
                      subtitle: "Watch the Admin Dashboard walkthrough again".tr,
                      onTap: () async {
                        await AppPreferences.setAdminTourCompleted(false);
                        await AdminTaskGuide.showCard();
                        AdminDashboardScreen.resetTourSession();
                        if (Get.isRegistered<BottomNavController>()) {
                          Get.find<BottomNavController>().changeIndex(0);
                        }
                        Get.until((route) =>
                            route.settings.name == AppRoutes.mainNav ||
                            route.settings.name == AppRoutes.dashboard ||
                            route.isFirst);
                      },
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 26),

            /// APP INFO
            _sectionLabel(context, "APP INFORMATION".tr),
            const SizedBox(height: 10),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildTile(
                    context,
                    icon: IconlyLight.info_square,
                    title: "About App".tr,
                    subtitle: "DaalSetu v1.0 • Enterprise Agritech Platform".tr,
                    onTap: () => _showInfoDialog(
                      context,
                      "About App".tr,
                      "DaalSetu is an enterprise agritech marketplace empowering Buyers, Sellers, and Transporters with seamless commodities trading and logistics.".tr,
                    ),
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: IconlyLight.document,
                    title: "Terms & Conditions".tr,
                    onTap: () => _showUrlDialog(
                      context,
                      "Terms & Conditions".tr,
                      "https://www.daall-setu.com/terms-and-conditions/",
                    ),
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: IconlyLight.shield_done,
                    title: "Privacy Policy".tr,
                    onTap: () => _showUrlDialog(
                      context,
                      "Privacy Policy".tr,
                      "https://www.daall-setu.com/privacy-policy/",
                    ),
                  ),
                  _glassDivider(context),
                  _buildTile(
                    context,
                    icon: Icons.preview_outlined,
                    title: "UI Prototype Preview".tr,
                    subtitle: "Experience the simplified Mandi Trading layout".tr,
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
                      title: "Log Out".tr,
                      middleText: "Do you want to log out?".tr,
                      actions: confirmActions(
                        confirmText: "Yes".tr,
                        cancelText: "No".tr,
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
                          "Log Out".tr,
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
                "Version 1.0.0".tr,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
          },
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
                        "Close".tr,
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
                    "Click Open to view the official @title in your browser:".trParams({"title": title}),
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
                        label: Text(
                          "Open link".tr,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => Get.back(),
                        child: Text(
                          "Cancel".tr,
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
              "Delete account?".tr,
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
              "Your account will be deactivated and you will be signed out. Existing business records will be preserved for audit purposes.".tr,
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
                labelText: "Current password".tr,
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
                      message: "Please enter your current password.".tr,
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
          label: Text(_isDeleting ? "Deleting".tr : "Delete Account".tr),
        ),
        OutlinedButton(
          onPressed: _isDeleting ? null : () => Navigator.of(context).pop(),
          child: Text(
            "Cancel".tr,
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
