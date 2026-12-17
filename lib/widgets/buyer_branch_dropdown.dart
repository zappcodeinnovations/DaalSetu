import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:daalsetu/modules/buyer/branch/controller/buyer_branch_controller.dart';
import 'package:daalsetu/modules/seller/branches/model/seller_branch_model.dart';

/// Compact branch switcher for Buyer screens (Seller Products, Contracts,
/// Consignments, Delivery Challans) showing all joined branches (primary + additional).
class BuyerBranchDropdown extends StatelessWidget {
  const BuyerBranchDropdown({
    super.key,
    required this.onBranchChanged,
  });

  final VoidCallback onBranchChanged;

  @override
  Widget build(BuildContext context) {
    final branchCtrl = Get.isRegistered<BuyerBranchController>()
        ? Get.find<BuyerBranchController>()
        : Get.put(BuyerBranchController());

    return Obx(() {
      final primary = branchCtrl.primaryBranch.value;
      final seen = <int>{};
      final branches = <SellerBranchModel>[];
      if (primary != null && primary.id != null && seen.add(primary.id!)) {
        branches.add(primary);
      }
      for (final b in branchCtrl.myBranches) {
        if (b.id != null && seen.add(b.id!)) {
          branches.add(b);
        }
      }

      if (branches.isEmpty) return const SizedBox.shrink();

      final selectedId = branchCtrl.selectedFilterBranchId.value;
      final theme = Theme.of(context);
      final isDark = theme.brightness == Brightness.dark;

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: DropdownButtonFormField<int?>(
          initialValue: (selectedId != null && branches.any((b) => b.id == selectedId))
              ? selectedId
              : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Branch'.tr,
            prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
          ),
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
          items: [
            DropdownMenuItem<int?>(
              value: null,
              child: Text('All Branches'.tr, overflow: TextOverflow.ellipsis),
            ),
            ...branches.map((b) {
              final isPrimary = primary != null && b.id == primary.id;
              final label = '${b.locationName ?? b.city ?? 'Branch'} (${b.branchCode ?? ''})${isPrimary ? ' • Primary' : ''}';
              return DropdownMenuItem<int?>(
                value: b.id!,
                child: Text(label, overflow: TextOverflow.ellipsis),
              );
            }),
          ],
          onChanged: (id) {
            if (id == selectedId) return;
            branchCtrl.selectedFilterBranchId.value = id;
            onBranchChanged();
          },
        ),
      );
    });
  }
}
