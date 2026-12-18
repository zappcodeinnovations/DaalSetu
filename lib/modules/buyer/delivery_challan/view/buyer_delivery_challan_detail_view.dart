import 'package:flutter/material.dart';
import '../../../../utils/money_format.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../../../../theme/glass_widgets.dart';
import '../../../../utils/app_snackbar.dart';
import '../controller/buyer_delivery_challan_controller.dart';
import '../model/buyer_delivery_challan_model.dart';
import '../service/buyer_challan_pdf_service.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/dispatch_bills_section.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

class BuyerDeliveryChallanDetailView extends StatelessWidget {
  BuyerDeliveryChallanDetailView({super.key});

  // Opened straight from a notification the list screen (which registers the
  // controller) may never have been visited, so create it when missing.
  final BuyerDeliveryChallanController controller =
      Get.isRegistered<BuyerDeliveryChallanController>()
          ? Get.find<BuyerDeliveryChallanController>()
          : Get.put(BuyerDeliveryChallanController());

  /// Read once when the page opens: Get.arguments belongs to whichever route is
  /// on top, so reading it in build (e.g. while the side menu or a dialog is
  /// open) gave null and requested /api/buyer/delivery-challans/0/.
  final int challanId = _idFrom(Get.arguments);

  /// Set after the first fetch of this page, so rebuilds do not refetch.
  final _fetched = <bool>[false];

  static int _idFrom(dynamic argument) =>
      argument is int ? argument : int.tryParse('${argument ?? ''}') ?? 0;

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: () async {
    if (challanId > 0) await controller.fetchChallanDetails(challanId);
  },
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final theme = Theme.of(context);

    // Load once each time the page opens; rebuilds must not refetch.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (challanId > 0 && !_fetched.first) {
        _fetched[0] = true;
        controller.fetchChallanDetails(challanId);
      }
    });

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: AppBarLeading(
          child: IconButton(
            icon: const Icon(IconlyLight.arrow_left_2, color: Colors.white, size: 20),
            onPressed: () => Get.back(),
          ),
        ),
        title: "Challan Details".tr,
        subtitle: "Consignment dispatch & delivery receipts".tr,
        trailing: Obx(() {
          final challan = controller.currentChallan.value;
          final enabled = challan != null && !controller.isDetailLoading.value;
          final iconColor = enabled ? Colors.white : Colors.white.withValues(alpha: 0.4);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Save PDF to Downloads'.tr,
                icon: Icon(Icons.picture_as_pdf_outlined, color: iconColor, size: 21),
                onPressed: !enabled
                    ? null
                    : () async {
                        try {
                          await BuyerChallanPdfService.download(challan);
                          AppSnackbar.showSuccess(
                            title: 'PDF downloaded'.tr,
                            message: 'Delivery challan was saved to Downloads.'.tr,
                          );
                        } catch (error) {
                          AppSnackbar.showError(
                            title: 'PDF failed'.tr,
                            message: error.toString().replaceFirst('Exception: ', ''),
                          );
                        }
                      },
              ),
              IconButton(
                tooltip: 'Share PDF'.tr,
                icon: Icon(Icons.share_outlined, color: iconColor, size: 21),
                onPressed: !enabled
                    ? null
                    : () async {
                        try {
                          await BuyerChallanPdfService.downloadAndShare(challan);
                        } catch (error) {
                          AppSnackbar.showError(
                            title: 'PDF share failed'.tr,
                            message: error.toString().replaceFirst('Exception: ', ''),
                          );
                        }
                      },
              ),
            ],
          );
        }),
      ),
      body: Obx(() {
        if (controller.isDetailLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if ((controller.errorMessage.value.isNotEmpty &&
                controller.currentChallan.value == null) ||
            controller.currentChallan.value == null) {
          final msg = controller.errorMessage.value.isNotEmpty
              ? controller.errorMessage.value
              : 'Challan details not found.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 52,
                    color: theme.colorScheme.error.withValues(alpha: 0.8),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    msg.tr,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: challanId > 0 ? () => controller.fetchChallanDetails(challanId) : null,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text('Retry'.tr),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Get.back(),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: Text('Go Back'.tr),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        final challan = controller.currentChallan.value!;

        return Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderInfo(context, challan),
                  const SizedBox(height: 16),
                  _buildEntitiesInfo(context, challan),
                  const SizedBox(height: 16),
                  _buildTransportInfo(context, challan),
                  const SizedBox(height: 16),
                  _buildItemsList(context, challan.items ?? [], challan.totalAmount),
                  const SizedBox(height: 16),
                  _buildAmountDetails(context, challan),
                  if (challan.narration != null &&
                      challan.narration!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildNarration(context, challan.narration!),
                  ],
                  const SizedBox(height: 16),
                  // Bills the seller attached at dispatch (download only).
                  DispatchBillsSection(
                    key: ValueKey('bills-${challan.id ?? challanId}-${challan.status}'),
                    challanId: challan.id ?? challanId,
                  ),
                  _buildActionsCard(context, challan),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  void _showReceiveDialog(BuildContext context, int challanId) {
    final remarksController = TextEditingController();
    Get.dialog(
      AlertDialog(
        title: const Text("Receive Challan"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Are you sure you want to mark this challan as received?",
            ),
            const SizedBox(height: 16),
            TextField(
              controller: remarksController,
              decoration: const InputDecoration(
                labelText: "Remarks (Optional)",
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Get.back(), child: const Text("Cancel")),
            primary: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Get.back();
                controller.receiveChallan(challanId, remarksController.text);
              },
              child: const Text("Confirm"),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderInfo(
    BuildContext context,
    BuyerDeliveryChallanModel challan,
  ) {
    final theme = Theme.of(context);
    String status = challan.status ?? "Unknown";
    Color statusColor = _getStatusColor(status);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                challan.challanNumber ?? "N/A",
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 10,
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
              const Icon(IconlyLight.calendar, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                "${'Date:'.tr} ${_formatDateOnly(challan.challanDate)}",
                style: GoogleFonts.inter(fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(IconlyLight.time_circle, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                "${'Created At:'.tr} ${_formatDateTime(challan.createdAt)}",
                style: GoogleFonts.inter(fontSize: 14),
              ),
            ],
          ),
          if (challan.updatedAt != null && challan.updatedAt!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(IconlyLight.edit, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  "${'Updated At:'.tr} ${_formatDateTime(challan.updatedAt)}",
                  style: GoogleFonts.inter(fontSize: 14),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEntitiesInfo(
    BuildContext context,
    BuyerDeliveryChallanModel challan,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._partyRows(
            context,
            "Seller".tr,
            challan.sellerNameDisplay ?? challan.sellerName,
            challan.sellerCompanyName,
            challan.sellerGst,
            challan.sellerPan,
            challan.sellerAddress,
          ),
          const Divider(height: 24),
          ..._partyRows(
            context,
            "Buyer".tr,
            challan.buyerNameDisplay ?? challan.buyerName,
            challan.buyerCompanyName,
            challan.buyerGst,
            challan.buyerPan,
            challan.buyerAddress,
          ),
          if (challan.dispatchedByName != null) ...[
            const Divider(height: 24),
            _buildInfoRow(
              context,
              "Dispatched By".tr,
              challan.dispatchedByName!,
              IconlyLight.arrow_up_circle,
            ),
          ],
          if (challan.receivedByName != null) ...[
            const Divider(height: 24),
            _buildInfoRow(
              context,
              "Received By".tr,
              challan.receivedByName!,
              IconlyLight.arrow_down_circle,
            ),
          ],
        ],
      ),
    );
  }

  /// Name, company, GST, PAN and address for one party, as on the web challan page.
  List<Widget> _partyRows(
    BuildContext context,
    String label,
    String? name,
    String? company,
    String? gst,
    String? pan,
    String? address,
  ) {
    String show(String? value) => (value == null || value.trim().isEmpty) ? "—" : value.trim();
    final theme = Theme.of(context);
    Widget line(String key, String? value) => Padding(
          padding: const EdgeInsets.only(left: 34, top: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 72, child: Text(key, style: theme.textTheme.bodySmall)),
              Expanded(
                child: Text(show(value), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ],
          ),
        );
    return [
      _buildInfoRow(context, label, show(name), IconlyLight.profile),
      line("Company".tr, company),
      line("GST".tr, gst),
      line("PAN".tr, pan),
      line("Address".tr, address),
    ];
  }

  Widget _buildTransportInfo(
    BuildContext context,
    BuyerDeliveryChallanModel challan,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Transport Details".tr,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            context,
            "Truck No".tr,
            challan.truckNumber ?? "N/A",
            IconlyLight.discovery,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            context,
            "Driver Name".tr,
            challan.driverName ?? "N/A",
            IconlyLight.profile,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            context,
            "License Number".tr,
            challan.driverLicenseNumber ?? "N/A",
            IconlyLight.paper,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            context,
            "Driver Mobile".tr,
            challan.driverMobile ?? "N/A",
            IconlyLight.call,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            context,
            "Transporter".tr,
            challan.transporterNameDisplay ?? "N/A",
            IconlyLight.send,
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList(
    BuildContext context,
    List<DeliveryChallanItem> items,
    String? totalAmount,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${'Items'.tr} (${items.length})",
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 24),
            itemBuilder: (context, index) {
              final item = items[index];
              return Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      IconlyBold.bag,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName ?? "Product",
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${item.quantity} ${item.unit} (${item.bagCount} bags)",
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatInr(item.amount),
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "₹${item.rate} / ${item.unit}",
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Total".tr,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                formatInr(totalAmount ?? 0),
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmountDetails(
    BuildContext context,
    BuyerDeliveryChallanModel challan,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Charges Summary".tr,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildAmountRow(
            context,
            "Lorry Freight (per bag)".tr,
            challan.lorryFreightPerBag,
          ),
          const SizedBox(height: 8),
          _buildAmountRow(context, "Loading Charges".tr, challan.loadingCharges),
          const SizedBox(height: 8),
          _buildAmountRow(context, "Other Expenses".tr, challan.otherExp),
          const SizedBox(height: 8),
          _buildAmountRow(context, "Less Advance".tr, challan.lessAdvance),
        ],
      ),
    );
  }

  Widget _buildAmountRow(BuildContext context, String label, String? amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 14)),
        Text("₹${amount ?? '0.0'}", style: GoogleFonts.inter(fontSize: 14)),
      ],
    );
  }

  Widget _buildNarration(BuildContext context, String narration) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Narration / Details".tr,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            narration,
            style: GoogleFonts.inter(
              fontSize: 13,
              height: 1.5,
              fontWeight: FontWeight.w500,
              color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsCard(
    BuildContext context,
    BuyerDeliveryChallanModel challan,
  ) {
    final status = challan.status?.toLowerCase() ?? '';
    final canReceive = (status == 'dispatched' ||
            status == 'in_transit' ||
            status == 'shipped') &&
        status != 'delivered' &&
        status != 'received' &&
        status != 'completed';

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Actions".tr,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          if (canReceive) ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _showReceiveDialog(context, challan.id!),
                icon: const Icon(Icons.check_circle_outline, size: 20),
                label: controller.isReceiving.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        "Mark as Received",
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
                side: BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                try {
                  await BuyerChallanPdfService.downloadAndShare(challan);
                } catch (error) {
                  AppSnackbar.showError(
                    title: 'PDF generation failed',
                    message: error.toString().replaceFirst('Exception: ', ''),
                  );
                }
              },
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
              label: Text(
                "Download PDF".tr,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    status = status.toLowerCase();
    if (status.contains('delivered') || status.contains('received')) {
      return Colors.green;
    }
    if (status.contains('dispatched') || status.contains('transit')) {
      return Colors.blue;
    }
    if (status.contains('cancel')) return Colors.red;
    return Colors.orange;
  }

  String _formatDateOnly(String? dateStr) => AppDate.date(dateStr, empty: "N/A");

  String _formatDateTime(String? dateStr) => AppDate.dateTime(dateStr, empty: "N/A");
}
