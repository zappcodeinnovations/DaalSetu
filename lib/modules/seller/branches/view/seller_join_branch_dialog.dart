import 'package:daalsetu/modules/users/view/user_form_parts.dart' show UpperCaseTextFormatter;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controller/seller_branch_controller.dart';
import '../../../../utils/app_snackbar.dart';

class SellerJoinBranchDialog extends StatefulWidget {
  const SellerJoinBranchDialog({super.key});

  @override
  State<SellerJoinBranchDialog> createState() => _SellerJoinBranchDialogState();
}

class _SellerJoinBranchDialogState extends State<SellerJoinBranchDialog> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFFB300);
    final controller = Get.find<SellerBranchController>();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text("Join Branch Network", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Enter the code shared by the branch admin to request access.", style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
          const SizedBox(height: 12),
          TextField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [UpperCaseTextFormatter()],
            decoration: InputDecoration(
              labelText: "Branch Code",
              hintText: "e.g. BR-IND-001",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  if (_codeController.text.trim().isEmpty) {
                    AppSnackbar.snackbar("Error", "Please enter a valid branch code", snackPosition: SnackPosition.BOTTOM);
                    return;
                  }
                  Get.back();
                  controller.joinBranchByCode(_codeController.text.trim());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text("SUBMIT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: () => Get.back(),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text("CANCEL"),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
