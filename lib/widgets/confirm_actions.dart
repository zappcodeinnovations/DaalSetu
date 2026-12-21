import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

/// Dialog buttons in the app-wide order: Cancel first (left), primary action second (right).
/// Use as `Get.defaultDialog(actions: confirmActions(...))`. `Get.defaultDialog` itself always
/// puts Cancel first, so its own confirm / cancel parameters must not be used.
List<Widget> confirmActions({
  required String confirmText,
  required VoidCallback onConfirm,
  String cancelText = 'CANCEL',
  Color? color,
  VoidCallback? onCancel,
}) {
  final primary = color ?? Get.theme.colorScheme.primary;
  final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
      ? Colors.black87
      : Colors.white;
  // Keep the pair on one row with equal button dimensions.
  return [
    DialogActionPair(
      cancel: OutlinedButton(
        onPressed: onCancel ?? () => Get.back(),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(96, 46),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(cancelText.tr, maxLines: 1, softWrap: false),
        ),
      ),
      primary: FilledButton(
        onPressed: onConfirm,
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(96, 46),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(confirmText, maxLines: 1, softWrap: false, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    ),
  ];
}
