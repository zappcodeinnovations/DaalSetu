import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:iconly/iconly.dart';
import '../../common/seller_ui.dart';
import '../controller/seller_rfq_controller.dart';
import '../model/seller_rfq_model.dart';
import 'seller_submit_quote_dialog.dart';
import 'seller_negotiation_chat_view.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/rfq_terms.dart';

class SellerRfqDetailView extends StatelessWidget {
  final String rfqId;
  const SellerRfqDetailView({super.key, required this.rfqId});

  static String _formatExpiry(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '-';
    final str = raw.trim();
    DateTime? dt = DateTime.tryParse(str);
    if (dt == null) {
      try {
        dt = DateFormat('dd-MM-yyyy HH:mm').parse(str);
      } catch (_) {
        try {
          dt = DateFormat('dd/MM/yyyy HH:mm').parse(str);
        } catch (_) {}
      }
    }
    if (dt != null) {
      final local = dt.toLocal();
      final hasTime = str.contains('T') || str.contains(':') || str.contains(' ');
      if (hasTime) {
        return DateFormat('dd MMM yyyy, hh:mm a').format(local);
      }
      return DateFormat('dd MMM yyyy').format(local);
    }
    return str;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(
      SellerRfqDetailController(rfqId),
      tag: 'seller_rfq_$rfqId',
    );

    return Scaffold(
      appBar: HeroHeader(
        title: "Requirement Details",
        subtitle: "Specifications, target price & quote negotiation",
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          tooltip: 'Reload',
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          onPressed: controller.load,
        ),
      ),
      body: Obx(() {
        final rfq = controller.rfq.value;
        if (controller.isLoading.value && rfq == null) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFE65100)),
          );
        }
        if (rfq == null) {
          return const Center(child: Text("Requirement not found"));
        }
        final thread = controller.thread.value;

        return RefreshIndicator(
          color: const Color(0xFFE65100),
          onRefresh: controller.load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SellerUi.section(context, rfq.title, [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SellerUi.statusChip(rfq.status),
                ),
                const SizedBox(height: 8),
                SellerUi.infoRow("Requirement ID", rfq.rfqId),
                SellerUi.infoRow("Buyer", rfq.buyerName),
                SellerUi.infoRow("Category", rfq.categoryName),
                SellerUi.infoRow("Brand", rfq.brandName ?? "Any / Loose"),
                SellerUi.infoRow(
                  "Quantity",
                  "${rfq.requiredQuantity ?? '-'} ${rfq.quantityUnit}",
                ),
                if (rfq.requiredBagCount != null)
                  SellerUi.infoRow("Bags", "${rfq.requiredBagCount}"),
                if (rfq.requiredBagCount != null && rfq.packingWeightKg != null)
                  SellerUi.infoRow(
                    "Packing",
                    "${rfq.packingWeightKg} kg per bag",
                  ),
                SellerUi.infoRow(
                  "Target Price",
                  "₹${rfq.targetPrice ?? '-'} / ${rfq.priceUnit}",
                  valueColor: const Color(0xFFE65100),
                ),
                SellerUi.infoRow("Delivery Period", RfqTerms.period(rfq.deliveryFrom, rfq.deliveryTo)),
                if ((rfq.deliveryTerms ?? '').isNotEmpty) SellerUi.infoRow("Delivery Terms", rfq.deliveryTerms),
                SellerUi.infoRow("Branches", rfq.targetBranches.join(', ')),
                SellerUi.infoRow("Broadcast Expiry", _formatExpiry(rfq.expiryDatetime)),
                if ((rfq.description ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    rfq.description!,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ],
              ]),
              if (rfq.canQuote || rfq.canAcceptRequirement)
                SellerRespondCard(controller: controller, rfq: rfq),
              if (thread != null) ...[
                SellerUi.section(context, "My Quotation", [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SellerUi.statusChip(thread.status),
                  ),
                  const SizedBox(height: 8),
                  SellerUi.infoRow(
                    "Price",
                    "₹${thread.latestPrice ?? thread.offeredPrice ?? '-'} / ${(thread.priceUnit ?? '').toUpperCase()}",
                  ),
                  SellerUi.infoRow(
                    "Quantity",
                    RfqTerms.quantity(
                      thread.latestQuantity ?? thread.offeredQuantity,
                      thread.latestQuantityUnit ?? thread.quantityUnit,
                    ),
                  ),
                  if (RfqTerms.number(thread.latestPackingWeightKg) != null)
                    SellerUi.infoRow(
                      "Bags",
                      RfqTerms.bagsText(
                        thread.latestQuantity ?? thread.offeredQuantity,
                        thread.latestQuantityUnit ?? thread.quantityUnit,
                        thread.latestPackingWeightKg,
                        thread.latestPackingUnit,
                      ),
                    ),
                  SellerUi.infoRow(
                    "Delivery Period",
                    RfqTerms.period(thread.latestDeliveryFrom, thread.latestDeliveryTo),
                  ),
                ]),
                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFE65100),
                        Color(0xFFF57C00),
                        Color(0xFFFFA000),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE65100).withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        Get.to(() => SellerNegotiationChatView(rfqId: rfqId)),
                    icon: const Icon(IconlyLight.chat, color: Colors.white),
                    label: const Text(
                      "OPEN NEGOTIATION CHAT",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        letterSpacing: 0.3,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
              if (!rfq.canQuote && !rfq.canAcceptRequirement && thread == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    "This requirement is not open for quotations.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

/// Your Response: take the requirement as posted, or negotiate it.
class SellerRespondCard extends StatelessWidget {
  const SellerRespondCard({super.key, required this.controller, required this.rfq});

  final SellerRfqDetailController controller;
  final SellerRfqModel rfq;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    return SellerUi.section(context, "Your Response", [
      RfqTermTiles(
        price: "₹${rfq.targetPrice ?? '-'} / ${rfq.priceUnit.toUpperCase()}",
        quantity: RfqTerms.quantity(rfq.requiredQuantity, rfq.quantityUnit),
        period: RfqTerms.period(rfq.deliveryFrom, rfq.deliveryTo),
      ),
      const SizedBox(height: 14),
      if (rfq.canAcceptRequirement) ...[
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => SellerSubmitQuoteDialog.showAccept(context, controller, rfq),
            style: ElevatedButton.styleFrom(
              backgroundColor: SellerUi.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: shape,
            ),
            icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
            label: const Text("Accept Requirement"),
          ),
        ),
        const SizedBox(height: 10),
      ],
      if (rfq.canQuote)
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => SellerSubmitQuoteDialog.show(context, controller, rfq),
            style: OutlinedButton.styleFrom(
              foregroundColor: SellerUi.primary,
              side: const BorderSide(color: SellerUi.primary, width: 1.4),
              minimumSize: const Size.fromHeight(50),
              shape: shape,
            ),
            icon: const Icon(Icons.handshake_outlined, size: 20),
            label: const Text("Negotiate"),
          ),
        ),
    ]);
  }
}
