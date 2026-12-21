import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../../../utils/money_format.dart';
import '../../../widgets/app_shell.dart';
import '../../../network/api_client.dart';
import '../../../utils/app_snackbar.dart';
import '../../../theme/app_theme.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

/// Small shared pieces for the seller screens, matching the existing seller look.
class SellerUi {
  static const Color primary = AppTheme.secondaryOrange;

  static String errorText(Object error) =>
      ApiClient.userFriendlyErrorMessage(error.toString());

  static void success(String message) {
    AppSnackbar.snackbar(
      '',
      '',
      titleText: Text(
        "Success",
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w700,
          fontSize: 14,
          color: Colors.white,
        ),
      ),
      messageText: Text(
        message,
        style: GoogleFonts.inter(
          fontSize: 13,
          color: const Color(0xFFE2E8F0),
          height: 1.3,
        ),
      ),
      icon: const Icon(
        Icons.check_circle_rounded,
        color: Colors.greenAccent,
        size: 24,
      ),
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1E293B),
      colorText: Colors.white,
      borderRadius: 14,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      duration: const Duration(seconds: 3),
      barBlur: 0,
      isDismissible: true,
      boxShadows: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.3),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
      forwardAnimationCurve: Curves.easeOutCirc,
    );
  }

  static void error(Object error) {
    AppSnackbar.snackbar(
      '',
      '',
      titleText: Text(
        "Error",
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w700,
          fontSize: 14,
          color: Colors.white,
        ),
      ),
      messageText: Text(
        errorText(error),
        style: GoogleFonts.inter(
          fontSize: 13,
          color: const Color(0xFFE2E8F0),
          height: 1.3,
        ),
      ),
      icon: const Icon(
        Icons.error_outline_rounded,
        color: Colors.redAccent,
        size: 24,
      ),
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF1E293B),
      colorText: Colors.white,
      borderRadius: 14,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      duration: const Duration(seconds: 4),
      barBlur: 0,
      isDismissible: true,
      boxShadows: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.3),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
      forwardAnimationCurve: Curves.easeOutCirc,
    );
  }

  /// Runs [task] behind a blocking progress dialog and reports the server message.
  static Future<Map<String, dynamic>?> run(
    Future<Map<String, dynamic>> Function() task, {
    String? successMessage,
  }) async {
    Get.dialog(
      const Center(child: CircularProgressIndicator(color: primary)),
      barrierDismissible: false,
    );
    try {
      final result = await task();
      if (Get.isDialogOpen ?? false) Get.back();
      success(successMessage ?? result['message']?.toString() ?? "Done");
      return result;
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      error(e);
      return null;
    }
  }

  static Future<bool> confirm(
    String title,
    String message, {
    String confirmText = "Yes",
    String cancelText = "Cancel",
    Color color = primary,
  }) async {
    final isDanger = color == Colors.red || color == Colors.redAccent;
    final cancelBorderColor = isDanger
        ? Get.theme.dividerColor.withValues(alpha: 0.8)
        : Get.theme.colorScheme.primary;
    final cancelTextColor = isDanger
        ? (Get.theme.textTheme.bodyLarge?.color ?? Colors.black87)
        : Get.theme.colorScheme.primary;

    final confirmButton = ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        elevation: 0,
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: () => Get.back(result: true),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          confirmText.tr,
          textAlign: TextAlign.center,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: ThemeData.estimateBrightnessForColor(color) == Brightness.light
                ? Colors.black87
                : Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );

    final cancelButton = OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: cancelTextColor,
        side: BorderSide(color: cancelBorderColor, width: 1.2),
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: () => Get.back(result: false),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          cancelText.tr,
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );

    final result = await Get.dialog<bool>(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide.none,
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isDanger
                            ? Icons.delete_outline_rounded
                            : Icons.help_outline_rounded,
                        size: 20,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    height: 1.4,
                    color: Get.theme.textTheme.bodyMedium?.color,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: Row(
                    children: [
                      Expanded(child: cancelButton),
                      const SizedBox(width: 12),
                      Expanded(child: confirmButton),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return result == true;
  }

  /// Asks for an optional (or required) remark; returns null when cancelled.
  static Future<String?> askText(
    String title, {
    String label = "Remark (optional)",
    bool required = false,
    String confirmText = "Submit",
    Color color = primary,
  }) async {
    final controller = TextEditingController();
    final result = await Get.dialog<String>(
      AlertDialog(
        title: Text(
          title,
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Get.back(), child: const Text("Cancel")),
            primary: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: color),
            onPressed: () {
              if (required && controller.text.trim().isEmpty) {
                error("$label is required.");
                return;
              }
              Get.back(result: controller.text.trim());
            },
            child: Text(
              confirmText,
              style: const TextStyle(color: Colors.white),
            ),
            ),
          ),
        ],
      ),
    );
    return result;
  }

  static Color statusColor(String status) {
    final value = status.toLowerCase();
    if (value.contains('reject') ||
        value.contains('cancel') ||
        value.contains('expired') ||
        value.contains('closed')) {
      return Colors.red;
    }
    if (value.contains('confirm') ||
        value.contains('accept') ||
        value.contains('deliver') ||
        value.contains('fulfil') ||
        value.contains('received') ||
        value == 'active' ||
        value == 'ready') {
      return Colors.green;
    }
    if (value.contains('dispatch') ||
        value.contains('negotiat') ||
        value.contains('pending_buyer')) {
      return Colors.blue;
    }
    return Colors.orange;
  }

  static Widget statusChip(String status) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  static Widget emptyState(
    String message, {
    IconData icon = IconlyLight.document,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(icon, size: 64, color: Colors.grey.shade400),
        const SizedBox(height: 16),
        Center(
          child: Text(
            message,
            style: GoogleFonts.poppins(color: Colors.grey.shade600),
          ),
        ),
      ],
    );
  }

  static Widget infoRow(String label, String? value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              (value == null || value.isEmpty || value == 'null') ? '-' : value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget section(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const Divider(height: 20),
          ...children,
        ],
      ),
    );
  }

  static AppBar appBar(
    BuildContext context,
    String title, {
    List<Widget>? actions,
  }) {
    final theme = Theme.of(context);
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: const AppBarLeading(),
      leadingWidth: AppBarLeading.widthFor(context),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.bold,
          color: theme.textTheme.bodyLarge?.color,
        ),
      ),
      actions: actions,
    );
  }

  /// "4950.00000" -> "₹4,950.00"; anything unparsable is shown as-is.
  static String money(dynamic value) => formatInr(value);

  /// "2026-10-05T19:23:00+05:30" -> "05/10/2026 07:23 PM"; anything unparsable is shown as-is.
  static String date(dynamic value) => AppDate.dateTime(value);
}
