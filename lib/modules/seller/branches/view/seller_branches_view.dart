import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../controller/seller_branch_controller.dart';
import 'seller_join_branch_dialog.dart';
import '../../../../services/seller_services.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/back_navigation.dart';

class SellerBranchesView extends StatelessWidget {
  const SellerBranchesView({super.key});

  /// Lists every active branch; joining reuses the request-by-code API.
  void _showBranchDirectory(SellerBranchController controller) {
    final joinedCodes = {
      ...controller.myBranches.map((b) => b.branchCode),
      ...controller.pendingRequests.map((b) => b.branchCode),
      controller.primaryBranch.value?.branchCode,
    }.whereType<String>().toSet();

    Get.bottomSheet(
      Container(
        height: Get.height * 0.75,
        decoration: BoxDecoration(
          color: Get.theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: SellerServices.getPublicBranches(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFFFFB300)));
            }
            final branches = snapshot.data ?? [];
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text("All Branches".tr, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                Expanded(
                  child: branches.isEmpty
                      ? Center(child: Text("No branches found".tr))
                      : ListView.builder(
                          itemCount: branches.length,
                          itemBuilder: (context, index) {
                            final b = branches[index];
                            final code = b['branch_code']?.toString() ?? '';
                            final joined = joinedCodes.contains(code);
                            return ListTile(
                              leading: const Icon(IconlyLight.location),
                              title: Text(b['location_name']?.toString() ?? code),
                              subtitle: Text("$code • ${b['city'] ?? ''}, ${b['state'] ?? ''}"),
                              trailing: joined
                                  ? Text("JOINED / REQUESTED".tr, style: const TextStyle(fontSize: 10, color: Colors.grey))
                                  : TextButton(
                                      onPressed: code.isEmpty
                                          ? null
                                          : () {
                                              Get.back();
                                              controller.joinBranchByCode(code);
                                            },
                                      child: Text("REQUEST".tr),
                                    ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () => Get.find<SellerBranchController>().fetchBranches(silent: true),
    child: _buildPageContent(context),
  );

  Widget _buildPageContent(BuildContext context) {
    final controller = Get.put(SellerBranchController());
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const primaryColor = Color(0xFFFFB300);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: "My Branches".tr,
        subtitle: "Warehouse branches & network directory".tr,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          icon: const Icon(IconlyLight.search, color: Colors.white),
          onPressed: () => _showBranchDirectory(controller),
          tooltip: "Browse Branches".tr,
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: primaryColor));
        }

        return RefreshIndicator(
          onRefresh: controller.fetchBranches,
          color: primaryColor,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Join Branch Banner
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF2C2416), const Color(0xFF1E1E1E)]
                          : [const Color(0xFFFFF8E1), const Color(0xFFFFF3E0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFFFB300).withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF9800), Color(0xFFF57C00)],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF9800).withValues(alpha: 0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(IconlyBold.work, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Join Existing Branch".tr,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: theme.textTheme.titleMedium?.color,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text("Connect via branch code".tr, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                            ],
                          ),
                        ),
                        Container(
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF9800), Color(0xFFF57C00)],
                            ),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF9800).withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () => Get.dialog(const SellerJoinBranchDialog()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            child: Text("JOIN CODE".tr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Primary Branch
                if (controller.primaryBranch.value != null) ...[
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 16,
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text("Primary Branch".tr, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  controller.primaryBranch.value!.locationName ?? 'Primary Branch'.tr,
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: theme.textTheme.titleMedium?.color,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1976D2).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: const Color(0xFF1976D2).withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  "PRIMARY".tr,
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1976D2)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.tag_rounded, size: 14, color: Colors.grey.shade600),
                              const SizedBox(width: 4),
                              Text("${'Branch Code'.tr}: ", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                              Text(
                                controller.primaryBranch.value!.branchCode ?? 'N/A',
                                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.location_on_outlined, size: 14, color: Colors.grey.shade600),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  "${'Location'.tr}: ${controller.primaryBranch.value!.city ?? ''}, ${controller.primaryBranch.value!.state ?? ''}",
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Pending Requests
                if (controller.pendingRequests.isNotEmpty) ...[
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF9800),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text("Pending Join Requests".tr, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.pendingRequests.length,
                    itemBuilder: (context, index) {
                      final req = controller.pendingRequests[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
                          ),
                        ),
                        child: ListTile(
                          title: Text(req.locationName ?? "Branch Request".tr, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: Text("${'Code'.tr}: ${req.branchCode ?? 'N/A'} • ${'Status'.tr}: ${'Pending Approval'.tr}", style: const TextStyle(fontSize: 12)),
                          trailing: OutlinedButton(
                            onPressed: () => controller.cancelRequest(req.branchId ?? req.id!),
                            child: Text("CANCEL".tr, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                ],

                // My Branches List
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 16,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text("My Warehouse Network".tr, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 10),
                if (controller.myBranches.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text("No secondary warehouse branches found".tr, style: TextStyle(color: Colors.grey.shade600)),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.myBranches.length,
                    itemBuilder: (context, index) {
                      final b = controller.myBranches[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
                          ),
                        ),
                        child: ListTile(
                          title: Text(b.locationName ?? "Warehouse Branch".tr, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: Text("${'Code'.tr}: ${b.branchCode ?? 'N/A'} • ${b.city ?? ''}, ${b.state ?? ''}", style: const TextStyle(fontSize: 12)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (b.isPrimary != true)
                                IconButton(
                                  icon: const Icon(IconlyLight.star, color: Color(0xFFE65100), size: 20),
                                  onPressed: () => Get.dialog(
                                    AlertDialog(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 10),
                                      contentPadding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                                      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
                                      title: Text(
                                        "Make Primary".tr,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 18,
                                        ),
                                      ),
                                      content: Text(
                                        "${'Make'.tr} ${b.branchCode ?? 'this branch'} ${'your primary branch?'.tr}",
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 14, height: 1.4),
                                      ),
                                      actionsAlignment: MainAxisAlignment.center,
                                      actions: [
                                        SizedBox(
                                          width: double.maxFinite,
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: OutlinedButton(
                                                  onPressed: () => Get.back(),
                                                  style: OutlinedButton.styleFrom(
                                                    minimumSize: const Size(0, 46),
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 12,
                                                    ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    "CANCEL".tr,
                                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: FilledButton(
                                                  onPressed: () {
                                                    Get.back();
                                                    controller.makePrimaryBranch(b.branchId ?? b.id!);
                                                  },
                                                  style: FilledButton.styleFrom(
                                                    backgroundColor: Theme.of(context).colorScheme.primary,
                                                    foregroundColor: Colors.white,
                                                    minimumSize: const Size(0, 46),
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 12,
                                                    ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    "YES".tr,
                                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  tooltip: "Make Primary".tr,
                                ),
                              IconButton(
                                icon: const Icon(IconlyLight.logout, color: Colors.red, size: 20),
                                onPressed: () => controller.leaveBranch(b.id!),
                                tooltip: "Leave Branch".tr,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
