import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'dart:io';

import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:daalsetu/modules/downloads/service/downloads_service.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/app_preferences.dart';
import '../controller/profile_controller.dart';
import '../model/profile_model.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';
import 'package:daalsetu/widgets/profile_photo_cropper.dart';

class ProfileScreen extends StatelessWidget {
  ProfileScreen({super.key});

  final ProfileController controller = Get.put(ProfileController());

  // Colors mapped to active theme
  // Colors mapped to active theme
  Color get bgColor => Get.theme.scaffoldBackgroundColor;
  Color get cardColor => Get.theme.cardColor;
  Color get cardLighter =>
      Get.isDarkMode ? const Color(0xFF1A2235) : const Color(0xFFF1F5F9);
  Color get textDark => Get.isDarkMode ? Colors.white : const Color(0xFF0F172A);
  Color get textLight =>
      Get.isDarkMode ? const Color(0xFF8D96A7) : const Color(0xFF64748B);

  // Accents
  Color get accentGold => AppTheme.primaryGold;
  Color get accentGreen => AppTheme.successGreen;
  Color get accentBlue => AppTheme.secondaryOrange;

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () => controller.fetchProfile(silent: true),
    child: _buildPageContent(context),
  );

  Widget _buildPageContent(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: HeroHeader(
        leading: AppBarLeading(
          child: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(IconlyLight.arrow_left, color: Colors.white, size: 20),
                  onPressed: () => Get.back(),
                )
              : null,
        ),
        titleWidget: Obx(
          () => Text(
            '@value Profile'.trParams({'value': _roleLabel(controller.profile.value?.role ?? '')}),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        subtitle: "Account credentials & KYC verification".tr,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(child: CircularProgressIndicator(color: accentGold));
        }

        final user = controller.profile.value;

        if (user == null) {
          return Center(
            child: Text("No Data".tr, style: TextStyle(color: textLight)),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.fetchProfile,
          color: accentGold,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileHeader(context, user),
                const SizedBox(height: 24),

                _buildSectionTitle(
                  context,
                  Icons.person_outline,
                  "GENERAL INFORMATION".tr,
                  showEdit: true,
                ),
                const SizedBox(height: 16),
                _buildGeneralInfoGrid(context, user),
                const SizedBox(height: 12),
                _buildFullWidthCard(
                  context,
                  icon: Icons.person,
                  title: "Account Status".tr,
                  value: trServer(user.accountStatus.toLowerCase() == 'active' ? 'active' : user.accountStatus),
                  valueColor: user.accountStatus.toLowerCase() == 'active'
                      ? accentGreen
                      : Colors.orange,
                  trailing: Icon(
                    Icons.check_circle_outline,
                    color: accentGreen,
                  ),
                ),

                const SizedBox(height: 28),

                _buildSectionTitle(
                  context,
                  Icons.work_outline,
                  "COMPLIANCE & BUSINESS".tr,
                ),
                const SizedBox(height: 16),
                _buildKycComplianceCard(context, user),
                const SizedBox(height: 12),
                _buildFullWidthCard(
                  context,
                  icon: Icons.description_outlined,
                  title: "GST Number".tr,
                  value: user.gstNumber.isEmpty
                      ? "Not Available".tr
                      : user.gstNumber,
                  trailing: user.gstNumber.isNotEmpty
                      ? _buildBadge(
                          "Verified".tr,
                          accentGreen,
                          Icons.check_circle_outline,
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                if (_hasCompanyManagement(user.role))
                  _buildManageCompanyCard(context, user.role),

                const SizedBox(height: 28),

                _buildSectionTitle(
                  context,
                  Icons.insert_drive_file_outlined,
                  "DOCUMENTS".tr,
                ),
                const SizedBox(height: 16),

                _buildDocumentRow(
                  context,
                  title: "PAN Card".tr,
                  iconColor: accentGreen,
                  iconText: "PAN",
                  documentUrl: user.panImage,
                  fieldKey: 'pan_image',
                ),
                const SizedBox(height: 12),
                _buildDocumentRow(
                  context,
                  title: "GST Certificate".tr,
                  iconColor: accentBlue,
                  iconText: "GST",
                  documentUrl: user.gstImage,
                  fieldKey: 'gst_image',
                ),
                const SizedBox(height: 12),
                _buildDocumentRow(
                  context,
                  title: "Aadhaar Card".tr,
                  iconColor: const Color(0xFF8B5CF6),
                  iconText: "ID",
                  documentUrl: user.aadhaarImage,
                  fieldKey: 'aadhaar_image',
                ),

                const SizedBox(height: 28),
                _buildSectionTitle(context, Icons.gavel_rounded, "LEGAL".tr),
                const SizedBox(height: 16),
                _legalRow(
                  context,
                  icon: IconlyLight.document,
                  title: "Terms & Conditions".tr,
                  url: 'https://www.daall-setu.com/terms-and-conditions/',
                ),
                const SizedBox(height: 12),
                _legalRow(
                  context,
                  icon: IconlyLight.shield_done,
                  title: "Privacy Policy".tr,
                  url: 'https://www.daall-setu.com/privacy-policy/',
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildProfileHeader(BuildContext context, ProfileModel user) {
    final roleLabel = _roleLabel(user.role);
    final status = user.accountStatus.trim().isEmpty
        ? (user.isActive ? 'ACTIVE' : 'INACTIVE')
        : user.accountStatus.toUpperCase();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Get.isDarkMode
              ? Colors.white.withValues(alpha: 0.05)
              : AppTheme.borderLight,
        ),
      ),
      child: Row(
        children: [
          // Glowing Avatar
          GestureDetector(
            onTap: () => _showAvatarOptions(context),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2A2312), // Dark gold base
                border: Border.all(color: accentGold.withValues(alpha: 0.3), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: accentGold.withValues(alpha: 0.15),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: ClipOval(
                child: user.profileImage != null && user.profileImage!.isNotEmpty
                    ? Image.network(
                        controller.profileImageUrl(user.profileImage),
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildInitialsAvatar(user),
                      )
                    : _buildInitialsAvatar(user),
              ),
            ),
          ),

          const SizedBox(width: 20),

          // User Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${user.firstName} ${user.lastName}".trim().isEmpty
                      ? '@roleLabel User'.trParams({'roleLabel': roleLabel})
                      : "${user.firstName} ${user.lastName}".trim(),
                  style: TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: TextStyle(color: textLight, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildPillBadge(
                      roleLabel.toUpperCase().tr,
                      accentGold,
                      _roleIcon(user.role),
                    ),
                    _buildPillBadge(
                      trServer(status),
                      status == 'ACTIVE' ? accentGreen : Colors.orange,
                      Icons.circle,
                      iconSize: 8,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final cropped = await showProfilePhotoCropper(bytes);
      if (cropped == null) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/profile_photo_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(cropped);
      final success = await controller.updateProfileWithFiles(
        fields: {},
        files: {'profile_image': file.path},
      );
      if (success) {
        AppSnackbar.showSuccess(message: 'Profile photo updated');
      }
    } catch (e) {
      AppSnackbar.showError(message: 'Failed to update profile photo: @error'.trParams({'error': '$e'}));
    }
  }

  void _showAvatarOptions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text('Choose from Gallery'.tr),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text('Take a Photo'.tr),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadAvatar(ImageSource.camera);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildInitialsAvatar(ProfileModel user) {
    return Center(
      child: Text(
        user.firstName.isNotEmpty
            ? user.firstName[0].toUpperCase()
            : user.username.isNotEmpty
            ? user.username[0].toUpperCase()
            : "U", // l10n-ignore: avatar letter
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 32,
        ),
      ),
    );
  }

  Widget _buildPillBadge(
    String text,
    Color color,
    IconData icon, {
    double iconSize = 14,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: iconSize),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 4),
          Text(
            text.tr,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _openLegal(BuildContext context, String title, String url) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Open official @title in your browser:'.trParams({'title': title}),
                style: TextStyle(
                  fontSize: 13,
                  color: textLight,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: cardLighter,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  url,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.secondaryOrange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: Text("Back".tr),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      Get.back();
                      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.secondaryOrange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text("Open".tr),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legalRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String url,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openLegal(context, title, url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Get.theme.dividerColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(icon, color: accentGold, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(color: textDark, fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: textLight),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(
    BuildContext context,
    IconData icon,
    String title, {
    bool showEdit = false,
  }) {
    return Row(
      children: [
        Icon(icon, color: accentGold, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: textDark,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        if (showEdit)
          InkWell(
            onTap: () async {
              await Get.toNamed(AppRoutes.editProfile);
              controller.fetchProfile();
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: cardLighter,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Get.isDarkMode
                      ? Colors.white.withValues(alpha: 0.05)
                      : AppTheme.borderLight,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.edit, color: accentGold, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    "Edit".tr,
                    style: TextStyle(
                      color: textDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGeneralInfoGrid(BuildContext context, ProfileModel user) {
    String displayGender = "Not Specified".tr;
    if (user.gender.isNotEmpty) {
      final rawGender = user.gender[0].toUpperCase() + user.gender.substring(1);
      displayGender = rawGender.tr;
    }

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildGridItem(
                  Icons.call,
                  "Mobile Number".tr,
                  user.mobile.isEmpty ? "Not Provided".tr : user.mobile,
                  const Color(0xFF6366F1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildGridItem(
                  Icons.male,
                  "Gender".tr,
                  displayGender.tr,
                  const Color(0xFF3B82F6),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildGridItem(
                  Icons.calendar_today,
                  "Date of Birth".tr,
                  _formatDob(user.dob),
                  accentGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildGridItem(
                  Icons.badge_outlined,
                  "PAN Number".tr,
                  user.panNumber.isEmpty ? "Not Provided".tr : user.panNumber,
                  const Color(0xFFF97316),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDob(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == 'null') return "Not Provided".tr;
    if (trimmed.contains('-')) {
      final parts = trimmed.split('-');
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          return '${parts[2].padLeft(2, '0')}/${parts[1].padLeft(2, '0')}/${parts[0]}';
        } else {
          return '${parts[0].padLeft(2, '0')}/${parts[1].padLeft(2, '0')}/${parts[2]}';
        }
      }
    }
    return trimmed;
  }

  Widget _buildGridItem(
    IconData icon,
    String title,
    String value,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Get.isDarkMode
              ? Colors.white.withValues(alpha: 0.05)
              : AppTheme.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cardLighter,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: textDark.withValues(alpha: 0.78),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullWidthCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    Color? valueColor,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Get.isDarkMode
              ? Colors.white.withValues(alpha: 0.05)
              : AppTheme.borderLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: cardLighter,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF8B5CF6),
              size: 18,
            ), // Purple icon for Account Status/GST
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: textLight, fontSize: 11)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: valueColor ?? textDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildManageCompanyCard(BuildContext context, String role) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // Same card surface and border as every other card of this screen (light and dark theme alike).
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Get.isDarkMode ? Colors.white.withValues(alpha: 0.05) : AppTheme.borderLight,
        ),
      ),
      child: InkWell(
        onTap: () => Get.toNamed(
          _normalizedRole(role) == 'transporter'
              ? AppRoutes.transporterCompany
              : AppRoutes.sellerCompany,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentGold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.domain, color: accentGold, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Manage Company".tr,
                    style: TextStyle(
                      color: textDark,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Register a company or edit\nyour company details".tr,
                    style: TextStyle(color: textLight, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: textLight),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteDocument(String title, String fieldKey) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete @title'.trParams({'title': title}),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Text('Are you sure you want to remove your uploaded @title?'.trParams({'title': title})),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(
              onPressed: () => Get.back(result: false),
              child: Text('Cancel'.tr),
            ),
            primary: ElevatedButton(
              onPressed: () => Get.back(result: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text('Delete'.tr),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      AppSnackbar.showInfo(
        message: 'Removing @title'.trParams({'title': title}),
        duration: const Duration(seconds: 1),
      );
      final success = await controller.updateProfile({fieldKey: ''});
      if (success) {
        AppSnackbar.snackbar(
          'Success',
          '@title removed successfully.'.trParams({'title': title}),
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
        controller.fetchProfile();
      } else {
        AppSnackbar.snackbar(
          'Error',
          'Failed to remove @title.'.trParams({'title': title}),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Widget _buildDocumentRow(
    BuildContext context, {
    required String title,
    required Color iconColor,
    required String iconText,
    required String documentUrl,
    required String fieldKey,
  }) {
    final resolvedUrl = controller.profileImageUrl(documentUrl);
    final hasDocument = documentUrl.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Get.isDarkMode
              ? Colors.white.withValues(alpha: 0.05)
              : AppTheme.borderLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                iconText,
                style: TextStyle(
                  color: iconColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasDocument ? 'Uploaded'.tr : 'Not uploaded'.tr,
                  style: TextStyle(
                    color: hasDocument ? accentGreen : textLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (hasDocument) ...[
            InkWell(
              onTap: () => _openDocument(resolvedUrl, inApp: true, title: title),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Get.isDarkMode
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Get.isDarkMode
                        ? Colors.white.withValues(alpha: 0.1)
                        : AppTheme.borderLight,
                  ),
                ),
                child: Center(
                  child: Text(
                    "View".tr,
                    style: TextStyle(
                      color: accentGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _openDocument(resolvedUrl, inApp: false, title: title),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: cardLighter,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Get.isDarkMode
                        ? Colors.white.withValues(alpha: 0.1)
                        : AppTheme.borderLight,
                  ),
                ),
                child: Icon(
                  Icons.file_download_outlined,
                  color: textDark,
                  size: 16,
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _deleteDocument(title, fieldKey),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.red.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 16,
                ),
              ),
            ),
          ] else ...[
            InkWell(
              onTap: () async {
                await Get.toNamed(AppRoutes.editProfile);
                controller.fetchProfile();
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: cardLighter,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Get.isDarkMode
                        ? Colors.white.withValues(alpha: 0.1)
                        : AppTheme.borderLight,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.upload_file_outlined,
                      size: 14,
                      color: accentGold,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "Upload".tr,
                      style: TextStyle(
                        color: accentGold,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openDocument(String url, {required bool inApp, String? title}) async {
    if (url.trim().isEmpty) {
      AppSnackbar.snackbar(
        "Notice",
        "Document file URL is not available.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    try {
      AppSnackbar.showInfo(message: "Opening document", duration: const Duration(seconds: 1));

      final uri = Uri.parse(url);
      final isS3OrPresigned = url.contains('X-Amz-') ||
          url.contains('s3.') ||
          url.contains('amazonaws.com');
      final token = await AppPreferences.getAccessToken();

      http.Response response;
      if (isS3OrPresigned) {
        response = await http.get(uri);
      } else {
        response = await http.get(
          uri,
          headers: token != null && token.isNotEmpty
              ? {'Authorization': 'Bearer $token'}
              : {},
        );
        if (response.statusCode == 401 || response.statusCode == 403) {
          response = await http.get(uri);
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched) {
          throw Exception('Document could not be downloaded (${response.statusCode}).');
        }
        return;
      }

      // KYC document links end with "/" (.../pan_document/): name the file after the last non-empty part.
      final segments = uri.pathSegments.where((part) => part.isNotEmpty).toList();
      var fileName = segments.isEmpty ? 'profile_document' : segments.last;
      fileName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final lowerName = fileName.toLowerCase();
      if (!fileName.contains('.')) {
        final contentType = response.headers['content-type'] ?? '';
        fileName += contentType.contains('pdf') ? '.pdf' : '.jpg';
      }

      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(response.bodyBytes, flush: true);
      await DownloadsService.saveBytes(
        fileName: fileName,
        bytes: response.bodyBytes,
        mimeType: response.headers['content-type'],
      );

      if (inApp) {
        final isImage = lowerName.endsWith('.jpg') ||
            lowerName.endsWith('.jpeg') ||
            lowerName.endsWith('.png') ||
            lowerName.endsWith('.webp') ||
            (response.headers['content-type']?.contains('image') ?? false);

        Get.to(
          () => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: const Color(0xFF1E293B),
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Get.back(),
              ),
              title: Text(
                title ?? 'Document'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.open_in_new, color: Colors.white),
                  tooltip: 'Open in external app'.tr,
                  onPressed: () => OpenFilex.open(file.path),
                ),
              ],
            ),
            body: Center(
              child: isImage
                  ? InteractiveViewer(
                      panEnabled: true,
                      minScale: 0.5,
                      maxScale: 4.0,
                      child: Image.file(file),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.insert_drive_file_outlined,
                          size: 64,
                          color: Colors.white70,
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            fileName,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => OpenFilex.open(file.path),
                          icon: const Icon(Icons.open_in_new),
                          label: Text('Open with External App'.tr),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.secondaryOrange,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
        return;
      }

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) {
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched) {
          AppSnackbar.snackbar(
            'Document Downloaded',
            'Saved to @path'.trParams({'path': file.path}),
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      }
    } catch (error) {
      try {
        final uri = Uri.parse(url);
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched) rethrow;
      } catch (_) {
        AppSnackbar.snackbar(
          "Error",
          error.toString().replaceFirst('Exception: ', ''),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    }
  }

  Widget _buildKycComplianceCard(BuildContext context, ProfileModel user) {
    final kycStatus = user.isKycAwaitingApproval
        ? 'pending'
        : user.kycStatus.trim().toLowerCase();
    Color kycColor = accentGold;
    IconData kycIcon = Icons.access_time;
    if (kycStatus == 'approved' || kycStatus == 'verified') {
      kycColor = accentGreen;
      kycIcon = Icons.check_circle_outline;
    } else if (kycStatus == 'rejected') {
      kycColor = Colors.red;
      kycIcon = Icons.cancel_outlined;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Get.isDarkMode
              ? Colors.white.withValues(alpha: 0.05)
              : AppTheme.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, color: accentGold, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "KYC Verification".tr,
                  style: TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              _buildBadge(trServer(kycStatus.toUpperCase()), kycColor, kycIcon),
            ],
          ),
          if (user.isKycAwaitingApproval) ...[
            const SizedBox(height: 12),
            Text(
              'KYC submitted for approval'.tr,
              key: const Key('kyc-submitted-for-approval'),
              style: TextStyle(color: textDark, fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(
              'Your KYC is under review. We will notify you once it is approved.'.tr,
              style: TextStyle(color: textLight, fontSize: 12),
            ),
          ] else if (user.canRequestKycApproval) ...[
            const SizedBox(height: 12),
            Text(
              'Your KYC is currently @value. You can request a re-approval from our verification team.'.trParams({'value': kycStatus.toUpperCase()}),
              style: TextStyle(color: textLight, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 4),
              child: FilledButton.icon(
                onPressed: controller.isSubmittingKycApproval.value ? null : () async {
                  try {
                    Get.dialog(
                      const Center(child: CircularProgressIndicator()),
                      barrierDismissible: false,
                    );
                    final submitted = await controller.requestKycApproval();
                    if (Get.isDialogOpen ?? false) Get.back();
                    if (!submitted) return;
                    AppSnackbar.snackbar(
                      "Success",
                      "KYC submitted for approval",
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.green,
                      colorText: Colors.white,
                    );
                  } catch (e) {
                    if (Get.isDialogOpen ?? false) Get.back();
                    AppSnackbar.snackbar(
                      "Unable to submit KYC",
                      e.toString().replaceFirst('Exception: ', ''),
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.red,
                      colorText: Colors.white,
                    );
                  }
                },
                icon: const Icon(Icons.send_rounded, size: 16, color: Colors.white),
                label: Text(
                  "Request KYC Re-approval".tr,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEA580C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _normalizedRole(String role) =>
      role.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');

  String _roleLabel(String role) {
    switch (_normalizedRole(role)) {
      case 'transporter':
        return 'Transporter'.tr;
      case 'seller':
        return 'Seller'.tr;
      case 'buyer':
        return 'Buyer'.tr;
      case 'both_sellerandbuyer':
      case 'buyer_seller':
      case 'both':
        return 'Seller & Buyer'.tr;
      case 'sub_admin':
        return 'Sub Admin'.tr;
      case 'admin':
        return 'Admin'.tr;
      default:
        return role.trim().isEmpty ? 'User'.tr : role.trim();
    }
  }

  IconData _roleIcon(String role) {
    switch (_normalizedRole(role)) {
      case 'transporter':
        return Icons.local_shipping_outlined;
      case 'seller':
        return Icons.storefront_outlined;
      case 'buyer':
        return Icons.shopping_bag_outlined;
      default:
        return Icons.admin_panel_settings_outlined;
    }
  }

  bool _hasCompanyManagement(String role) {
    final normalized = _normalizedRole(role);
    return normalized == 'seller' ||
        normalized == 'transporter' ||
        normalized == 'both_sellerandbuyer' ||
        normalized == 'admin' ||
        normalized == 'super_admin';
  }
}
