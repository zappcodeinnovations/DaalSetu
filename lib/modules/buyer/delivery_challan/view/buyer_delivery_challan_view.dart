import 'package:flutter/material.dart';
import '../../../../utils/money_format.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../../../../theme/glass_widgets.dart';
import '../../../../routes/app_routes.dart';
import '../controller/buyer_delivery_challan_controller.dart';
import 'buyer_receive_challan_dialog.dart';
import '../model/buyer_delivery_challan_model.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/buyer_branch_dropdown.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/refreshable_empty_state.dart';
import 'package:daalsetu/widgets/challan_filter_bar.dart';

class BuyerDeliveryChallanView extends StatelessWidget {
  const BuyerDeliveryChallanView({super.key});

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: () => Get.find<BuyerDeliveryChallanController>().fetchChallans(isRefresh: true),
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    // Initialize controller
    final controller = Get.put(BuyerDeliveryChallanController());
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: AppBarLeading(
          child: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
                  onPressed: () => Get.back(),
                )
              : null,
        ),
        title: "Delivery Challans".tr,
      ),
      body: Column(
        children: [
          BuyerBranchDropdown(onBranchChanged: controller.fetchChallans),
          Obx(
            () => ChallanFilterBar(
              value: controller.filter.value,
              onChanged: controller.applyFilter,
              companies: controller.companies.toList(),
              showDateAndCompany: controller.hasServerFilters.value,
            ),
          ),
          Expanded(child: _list(context, controller)),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, BuyerDeliveryChallanController controller) {
    final theme = Theme.of(context);
    return Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value.isNotEmpty && controller.challans.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 60,
                    color: theme.colorScheme.primary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Unable to Load Challans",
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    controller.errorMessage.value,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => controller.fetchChallans(isRefresh: true),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text("Retry"),
                  ),
                ],
              ),
            ),
          );
        }

        if (controller.challans.isEmpty) {
          return RefreshableEmptyState(
            onRefresh: () => controller.fetchChallans(isRefresh: true),
            child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 60,
                    color: theme.colorScheme.primary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No Delivery Challans",
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    controller.filter.value.isActive
                        ? "No challan matches these filters."
                        : "There are no delivery challans available at this time.",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ],
              ),
            ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.fetchChallans(isRefresh: true),
          child: NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification scrollInfo) {
              if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
                controller.fetchNextPage();
              }
              return false;
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: controller.challans.length + (controller.isFetchingMore.value ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == controller.challans.length) {
                  return const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final challan = controller.challans[index];
                return _buildChallanCard(context, challan);
              },
            ),
          ),
        );
    });
  }

  Widget _buildChallanCard(BuildContext context, BuyerDeliveryChallanModel challan) {
    final theme = Theme.of(context);
    String status = challan.status ?? "Unknown";
    Color statusColor = Colors.orange;

    if (status.toLowerCase().contains("delivered") || status.toLowerCase().contains("received")) {
      statusColor = Colors.green;
    } else if (status.toLowerCase().contains("dispatched") || status.toLowerCase().contains("transit")) {
      statusColor = Colors.blue;
    } else if (status.toLowerCase().contains("cancel")) {
      statusColor = Colors.red;
    }

    String itemName = "Items";
    if (challan.items != null && challan.items!.isNotEmpty) {
      itemName = challan.items!.first.productName ?? "Item";
      if (challan.items!.length > 1) {
        itemName += " +${challan.items!.length - 1} more";
      }
    }

    return GestureDetector(
      onTap: () {
        Get.toNamed(AppRoutes.buyerDeliveryChallanDetails, arguments: challan.id);
      },
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    challan.challanNumber ?? "No Number",
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                  child: Icon(IconlyBold.document, color: theme.colorScheme.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        itemName,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${'Seller:'.tr} ${challan.sellerNameDisplay ?? 'N/A'}",
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                      if (challan.companyNameDisplay != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          "${'Company:'.tr} ${challan.companyNameDisplay!}",
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatInr(challan.totalAmount ?? 0),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    if (challan.totalQuantityDisplay != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        challan.totalQuantityDisplay!,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Text(
                      _formatDateTime(challan.createdAt ?? challan.challanDate),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(IconlyLight.discovery, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    "${'Truck:'.tr} ${challan.truckNumber ?? 'N/A'}",
                    style: GoogleFonts.inter(fontSize: 11, color: Colors.grey[600]),
                  ),
                ),
                Icon(IconlyLight.profile, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  "${'Transporter:'.tr} ${challan.transporterNameDisplay ?? 'N/A'}",
                  style: GoogleFonts.inter(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            ),
            // One-step receipt, like the seller's dispatch on the outer card (still available in Details).
            if (canBuyerReceiveChallan(challan.status) && challan.id != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => showBuyerReceiveChallanDialog(challan.id!),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                    "Mark as Received",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDateTime(String? dateStr) => AppDate.dateTime(dateStr, empty: "N/A");
}
