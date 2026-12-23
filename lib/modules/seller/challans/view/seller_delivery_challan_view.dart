import 'package:flutter/material.dart';
import '../../../../utils/money_format.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../controller/seller_challan_controller.dart';
import '../../common/seller_ui.dart';
import '../../delivery/controller/seller_delivery_controller.dart';
import '../../delivery/view/seller_challan_details_view.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/challan_filter_bar.dart';
import '../../../../utils/challan_filter.dart';

class SellerDeliveryChallanView extends StatefulWidget {
  const SellerDeliveryChallanView({super.key, this.statusFilter});

  /// Show only challans with this status (e.g. 'dispatched' for the In Transit KPI).
  final String? statusFilter;

  @override
  State<SellerDeliveryChallanView> createState() => _SellerDeliveryChallanViewState();
}

class _SellerDeliveryChallanViewState extends State<SellerDeliveryChallanView> {
  late final SellerChallanController controller;

  String? get statusFilter => widget.statusFilter;

  @override
  void initState() {
    super.initState();
    controller = Get.put(SellerChallanController());
    // Each visit starts from this screen's own filters; In Transit asks for dispatched only.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.applyFilter(ChallanFilter(status: statusFilter ?? ''));
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const primaryColor = Color(0xFFFFB300);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: statusFilter == 'dispatched' ? "In Transit".tr : "Delivery Challans".tr,
        subtitle: statusFilter == 'dispatched'
            ? "Dispatched shipments on the way".tr
            : "Dispatched shipments & transit tracking".tr,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          tooltip: 'Refresh challans'.tr,
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          onPressed: controller.fetchChallans,
        ),
      ),
      body: Column(
        children: [
          Obx(
            () => ChallanFilterBar(
              value: controller.filter.value,
              onChanged: controller.applyFilter,
              companies: controller.companies.toList(),
              showDateAndCompany: controller.hasServerFilters.value,
              showStatus: statusFilter == null,
            ),
          ),
          Expanded(child: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: primaryColor));
        }
        final visible = statusFilter == null
            ? controller.challansList.toList()
            : controller.challansList
                  .where((c) => (c.status ?? 'draft').toLowerCase() == statusFilter)
                  .toList();

        if (visible.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(IconlyLight.work, size: 48, color: primaryColor),
                ),
                const SizedBox(height: 16),
                Text(
                  "No Delivery Challans Found".tr,
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: theme.textTheme.titleMedium?.color),
                ),
                const SizedBox(height: 6),
                Text(
                  controller.filter.value.isActive && statusFilter == null
                      ? "No challan matches these filters.".tr
                      : "Delivery challans generated for confirmed deals will appear here.".tr,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.fetchChallans,
          color: primaryColor,
          child: NotificationListener<ScrollNotification>(
            onNotification: (scroll) {
              if (scroll.metrics.pixels >= scroll.metrics.maxScrollExtent - 200) controller.fetchNextPage();
              return false;
            },
            child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: visible.length + (controller.isFetchingMore.value ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == visible.length) {
                return const Padding(
                  padding: EdgeInsets.all(8),
                  child: Center(child: CircularProgressIndicator(color: primaryColor)),
                );
              }
              final item = visible[index];
              final status = (item.status ?? 'draft').toLowerCase();
              // Only draft challans can be dispatched (same rule as the backend).
              final canDispatch = status == 'draft' || status == 'pending';

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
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
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: item.id == null
                        ? null
                        : () {
                            if (!Get.isRegistered<SellerDeliveryController>()) {
                              Get.put(SellerDeliveryController());
                            }
                            Get.to(() => SellerChallanDetailsView(challanId: item.id!))
                                ?.then((_) => controller.fetchChallans());
                          },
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
                                  "${'Challan'.tr} ${item.challanNumber ?? '-'}",
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: theme.textTheme.titleMedium?.color,
                                  ),
                                ),
                              ),
                              SellerUi.statusChip(status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.person_outline_rounded, size: 14, color: Colors.grey.shade600),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  "${'Buyer'.tr}: ${item.buyerName ?? 'Buyer'.tr} • ${AppDate.date(item.challanDate, empty: 'Date not available'.tr)}",
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          if (item.itemSummary.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF9FAFB),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
                              ),
                              child: Text(
                                item.itemSummary,
                                style: TextStyle(
                                  color: isDark ? Colors.grey.shade300 : Colors.grey.shade800,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          // Transport metadata banner
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFFFF8E1).withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFFB300).withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.local_shipping_outlined, size: 16, color: Color(0xFFE65100)),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text("Truck Number".tr, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                            const SizedBox(height: 1),
                                            Text(
                                              item.truckNumber ?? 'N/A',
                                              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(width: 1, height: 28, color: Colors.grey.withValues(alpha: 0.25)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.phone_outlined, size: 16, color: Color(0xFFE65100)),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text("Driver Mobile".tr, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                            const SizedBox(height: 1),
                                            Text(
                                              item.driverMobile ?? 'N/A',
                                              style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _infoChip(Icons.inventory_2_outlined, '${item.items.length} ${(item.items.length == 1 ? 'item' : 'items').tr}', isDark),
                              if (item.totalBags > 0) _infoChip(Icons.shopping_bag_outlined, '${item.totalBags} ${'bags'.tr}', isDark),
                              if ((item.totalAmount ?? '').isNotEmpty)
                                _infoChip(Icons.currency_rupee_rounded, formatInr(item.totalAmount), isDark, highlight: true),
                              if ((item.companyName ?? '').isNotEmpty)
                                _infoChip(Icons.apartment_outlined, item.companyName!, isDark),
                            ],
                          ),
                          if (canDispatch) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFF9800), Color(0xFFF57C00)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFF9800).withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: () => controller.dispatchChallan(item.id!),
                                icon: const Icon(IconlyLight.send, size: 16, color: Colors.white),
                                label: Text(
                                  "DISPATCH SHIPMENT".tr,
                                  maxLines: 1,
                                  style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  elevation: 0,
                                  // The gradient box is 48 high: the button fills it with no extra padding,
                                  // so the label is centred and never cut at the bottom.
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  minimumSize: const Size.fromHeight(48),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          ),
        );
      })),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, bool isDark, {bool highlight = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: highlight
              ? const Color(0xFFFFB300).withValues(alpha: isDark ? 0.2 : 0.12)
              : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.withValues(alpha: 0.08)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlight
                ? const Color(0xFFFFB300).withValues(alpha: 0.4)
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: highlight ? const Color(0xFFE65100) : (isDark ? Colors.grey.shade400 : Colors.grey.shade700),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
                color: highlight
                    ? (isDark ? const Color(0xFFFFB300) : const Color(0xFFE65100))
                    : (isDark ? Colors.grey.shade300 : Colors.grey.shade800),
              ),
            ),
          ],
        ),
      );
}
