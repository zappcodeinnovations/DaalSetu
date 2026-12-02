import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:iconly/iconly.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:daalsetu/utils/global_error_handler.dart';
import '../controller/buyer_offer_detail_controller.dart';
import '../../../../theme/glass_widgets.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../services/buyer_services.dart';
import 'edit_buyer_requirement_view.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';

/// "18 Nov 13:10" in local time; empty when there is nothing usable.
String _logTime(dynamic raw) {
  final text = raw?.toString().trim() ?? '';
  if (text.isEmpty || text == 'null') return '';
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return text;
  return DateFormat('dd MMM HH:mm').format(parsed.toLocal());
}

/// What the negotiation log shows for each stored event: real counter offers, and status
/// changes in plain words. Events with nothing to say, and the internal system actor, are
/// dropped instead of showing an empty SYSTEM card.
@visibleForTesting
List<({Map<String, dynamic> message, String heading, String time})> negotiationLogEntries(List<dynamic> messages) {
  String clean(dynamic v) {
    final s = v?.toString().trim() ?? '';
    return s == 'null' ? '' : s;
  }

  String title(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
  final entries = <({Map<String, dynamic> message, String heading, String time})>[];
  String? lastKey;
  for (final raw in messages) {
    if (raw is! Map) continue;
    final m = Map<String, dynamic>.from(raw);
    final role = clean(m['actor_role'] ?? m['sender_role']).toLowerCase();
    final who = (role == 'system' || role.isEmpty) ? '' : title(role);
    final hasCounter = clean(m['counter_price']).isNotEmpty || clean(m['counter_quantity']).isNotEmpty;
    final remark = clean(m['remark'] ?? m['comment'] ?? m['message']);
    final status = clean(m['to_status']).replaceAll('_', ' ');
    final action = clean(m['action']).replaceAll('_', ' ').replaceFirst(RegExp('^status changed to '), '');
    final event = status.isNotEmpty ? status : action;
    final rawAction = clean(m['action']);
    String heading;
    if (rawAction == 'proposal_response') {
      // "Seller accepted the Admin proposal (Round 3)"
      final responder = title(clean(m['responder_role']).isEmpty ? role : clean(m['responder_role']));
      final accepted = clean(m['decision']).toLowerCase().startsWith('accept');
      final subject = m['is_admin_proposal'] == true ? 'the Admin proposal' : 'the proposal';
      final round = clean(m['round']);
      heading = '${responder.isEmpty ? 'Someone' : responder} ${accepted ? 'accepted' : 'rejected'} $subject'
          '${round.isEmpty ? '' : ' (Round $round)'}';
    } else if (rawAction == 'admin_proposal') {
      final round = clean(m['round']);
      heading = round.isEmpty ? 'Admin proposal' : 'Admin proposal (Round $round)';
    } else if (hasCounter) {
      heading = who.isEmpty ? 'Counter offer' : '$who counter offer';
    } else if (event.isNotEmpty && !event.toLowerCase().contains('negotiation message')) {
      heading = title(event);
      if (who.isNotEmpty && !event.toLowerCase().contains(role)) heading = '$heading ($who)';
    } else if (remark.isNotEmpty) {
      heading = who.isEmpty ? remark : '$who: $remark';
    } else {
      continue; // nothing to show
    }
    final time = _logTime(m['timestamp'] ?? m['created_at']);
    final key = '$heading|$time';
    if (key == lastKey) continue; // the same event logged twice
    lastKey = key;
    entries.add((message: m, heading: heading, time: time));
  }
  return entries;
}

class BuyerOfferDetailsView extends StatefulWidget {
  final int offerId;
  final int? productId;
  final int? interestId;
  final bool preferBuyerOffer;
  final bool preferBuyerRequirement;

  const BuyerOfferDetailsView({
    super.key,
    required this.offerId,
    this.productId,
    this.interestId,
    this.preferBuyerOffer = false,
    this.preferBuyerRequirement = false,
  });

  @override
  State<BuyerOfferDetailsView> createState() => _BuyerOfferDetailsViewState();
}

class _BuyerOfferDetailsViewState extends State<BuyerOfferDetailsView> {
  late final BuyerOfferDetailController controller;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    controller = Get.put(BuyerOfferDetailController());
    controller.fetchDetails(
      widget.offerId,
      preferBuyerOffer: widget.preferBuyerOffer,
      preferBuyerRequirement: widget.preferBuyerRequirement,
      productId: widget.productId,
      interestId: widget.interestId,
    );
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (AppForeground.isActive && !controller.isSending.value) {
        controller.fetchDetails(
          widget.offerId,
          silent: true,
          preferBuyerOffer: widget.preferBuyerOffer,
          preferBuyerRequirement: widget.preferBuyerRequirement,
          productId: widget.productId,
          interestId: widget.interestId,
        );
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: AppBarLeading(
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            onPressed: () => Get.back(),
          ),
        ),
        title: widget.preferBuyerOffer ? "Buyer Offer Details" : "Requirement Details",
        subtitle: "Live negotiation & trade terms",
        trailing: IconButton(
          icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
          tooltip: "Refresh Details",
          onPressed: () => controller.fetchDetails(
            widget.offerId,
            preferBuyerOffer: widget.preferBuyerOffer,
            preferBuyerRequirement: widget.preferBuyerRequirement,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(child: CircularProgressIndicator(color: primaryColor));
        }

        final rawData = controller.offerDetails.value;
        if (rawData == null) return const Center(child: Text("Data not found"));

        final Map<String, dynamic> data = (rawData['rfq'] is Map)
            ? Map<String, dynamic>.from(rawData['rfq'] as Map)
            : ((rawData['data'] is Map)
                  ? Map<String, dynamic>.from(rawData['data'] as Map)
                  : ((rawData['offer'] is Map)
                        ? Map<String, dynamic>.from(rawData['offer'] as Map)
                        : Map<String, dynamic>.from(rawData)));

        final rfqCode =
            data['rfq_id'] ?? data['code'] ?? widget.offerId.toString();

        final thread = controller.negotiationThread.value;
        final rawStatus = (thread != null && thread['status'] != null)
            ? thread['status'].toString()
            : (data['negotiation_status'] ??
                      data['interest_status'] ??
                      data['deal_status'] ??
                      data['status'] ??
                      'requested')
                  .toString();

        final displayStatus = _titleCase(rawStatus.replaceAll('_', ' '));

        final List<dynamic> quotations = (data['quotations'] is List)
            ? data['quotations']
            : ((data['quotes'] is List) ? data['quotes'] : []);
        final List<dynamic> sellerResponses = (data['responses'] is List)
            ? data['responses']
            : const [];
        final isBuyerOfferResponse =
            data['parent_request'] != null && data['seller'] != null;
        final permissions = data['permissions'] is Map
            ? Map<String, dynamic>.from(data['permissions'] as Map)
            : const <String, dynamic>{};

        // Resolve clean loading location
        String? validLoadingLocation;
        final candidateLocation =
            (data['loading_location'] ??
                    data['location'] ??
                    data['destination'] ??
                    data['delivery_location'] ??
                    data['city'])
                ?.toString()
                .trim();
        if (candidateLocation != null &&
            candidateLocation.isNotEmpty &&
            !candidateLocation.contains('->') &&
            !RegExp(r'\d{4}-\d{2}-\d{2}').hasMatch(candidateLocation)) {
          validLoadingLocation = candidateLocation;
        }

        final rawExpiry = (data['broadcast_expiry'] ??
                data['broadcast_expiry_datetime'] ??
                data['expiry_datetime'] ??
                data['deal_expiry_datetime'] ??
                data['expiry_date'] ??
                data['expires_at'] ??
                (data['rfq'] is Map ? (data['rfq']['expiry_datetime'] ?? data['rfq']['broadcast_expiry']) : null) ??
                (data['offer'] is Map ? (data['offer']['deal_expiry_datetime'] ?? data['offer']['expiry_datetime']) : null) ??
                (data['product'] is Map ? (data['product']['deal_expiry_datetime'] ?? data['product']['expiry_datetime']) : null))
            ?.toString();
        final formattedExpiry = _formatExpiry(rawExpiry);
        final isOwnRequirement = permissions['is_buyer'] == true ||
            (widget.preferBuyerRequirement && permissions['is_buyer'] != false);
        bool isDealExpired = data['is_expired'] == true ||
            rawStatus.toLowerCase().contains('expire') ||
            (rawExpiry != null && DateTime.tryParse(rawExpiry)?.toLocal().isBefore(DateTime.now()) == true);

        return RefreshIndicator(
          onRefresh: () => controller.fetchDetails(
            widget.offerId,
            preferBuyerOffer: widget.preferBuyerOffer,
            preferBuyerRequirement: widget.preferBuyerRequirement,
            productId: widget.productId,
            interestId: widget.interestId,
          ),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusHeader(
                  isDealExpired ? 'deal_expired' : rawStatus,
                  displayLabel: isDealExpired ? (isOwnRequirement ? 'Requirement Expired' : 'Deal Expired') : displayStatus,
                ),
                if (permissions['can_edit'] == true)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Requirement'),
                      onPressed: () async {
                        final saved = await Get.to<bool>(() => EditBuyerRequirementView(requirement: data));
                        if (saved == true && mounted) {
                          await controller.fetchDetails(widget.offerId, preferBuyerRequirement: true);
                        }
                      },
                    ),
                  ),
                if (isDealExpired && !isOwnRequirement) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8E8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF8B4B4)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: Color(0xFF9B1C1C), size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Deal has expired. You cannot show interest.",
                            style: TextStyle(
                              color: Color(0xFF9B1C1C),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                _sectionTitle("Product Specifications"),
                _detailCard([
                  _infoRow(
                    "Title",
                    data['title'] ??
                        data['product_title'] ??
                        data['commodity'] ??
                        "N/A",
                  ),
                  _infoRow(
                    "Category",
                    data['category_name'] ?? data['category'] ?? "N/A",
                  ),
                  _infoRow(
                    "Brand",
                    data['brand_name'] ?? data['brand'] ?? "N/A",
                  ),
                  if (data['description'] != null &&
                      data['description'].toString().trim().isNotEmpty)
                    _infoRow("Description", data['description']),
                  if (data['buyer_name'] != null &&
                      data['buyer_name'].toString().trim().isNotEmpty)
                    _infoRow("Buyer", data['buyer_name']),
                  if (data['seller'] != null || data['seller_name'] != null)
                    _infoRow(
                      "Seller",
                      data['seller_name'] ?? data['seller'] ?? "N/A",
                    ),
                  if (data['seller_company_name'] != null ||
                      data['company_name'] != null)
                    _infoRow(
                      "Company",
                      data['seller_company_name'] ??
                          data['company_name'] ??
                          "N/A",
                    ),
                ]),

                const SizedBox(height: 24),
                _sectionTitle("Pricing & Inventory"),
                _detailCard([
                  _infoRow(
                    "Quantity",
                    "${data['required_quantity'] ?? data['available_quantity'] ?? data['remaining_quantity'] ?? data['requested_quantity'] ?? data['quantity'] ?? '0'} ${data['quantity_unit'] ?? data['price_unit'] ?? data['unit'] ?? ''}"
                        .trim(),
                  ),
                  _infoRow(
                    "Target Price",
                    "₹${data['target_price'] ?? data['amount'] ?? data['requested_amount'] ?? data['price'] ?? '0'} per ${data['price_unit'] ?? data['amount_unit'] ?? data['unit'] ?? 'qtl'}"
                        .trim(),
                  ),
                  if (data['required_bag_count'] != null)
                    _infoRow("Bag Count", "${data['required_bag_count']} Bags"),
                  if (data['packing_weight_kg'] != null)
                    _infoRow(
                      "Packing Weight",
                      "${data['packing_weight_kg']} kg",
                    ),
                  if (formattedExpiry != null && formattedExpiry.isNotEmpty)
                    _infoRow(
                      (widget.preferBuyerOffer && data['rfq_id'] == null)
                          ? "Deal Expiry"
                          : "Broadcast Expiry",
                      formattedExpiry,
                    )
                  else if (!widget.preferBuyerOffer || widget.preferBuyerRequirement || data['rfq_id'] != null)
                    _infoRow("Broadcast Expiry", "N/A"),
                  if (validLoadingLocation != null &&
                      validLoadingLocation.isNotEmpty)
                    _infoRow("Loading Location", validLoadingLocation),
                  if (data['delivery_terms'] != null &&
                      data['delivery_terms'].toString().trim().isNotEmpty)
                    _infoRow("Delivery Terms", data['delivery_terms']),
                  if (data['buyer_remark'] != null &&
                      data['buyer_remark'].toString().trim().isNotEmpty)
                    _infoRow("Buyer Remark", data['buyer_remark']),
                  if (data['total_value'] != null)
                    _infoRow("Total Value", "₹${data['total_value']}"),
                ]),

                // Negotiation Summary, Log & Actions (matching Web panel)
                if (thread != null)
                  _buildNegotiationSection(
                    thread: thread,
                    data: data,
                    theme: theme,
                    primaryColor: primaryColor,
                  ),

                if (quotations.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _sectionTitle("Received Quotations (${quotations.length})"),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: quotations.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final q = quotations[index];
                      final quoteId = q['id'] ?? (index + 1);
                      final sellerName =
                          q['seller_name'] ??
                          (q['seller'] is Map ? q['seller']['name'] : null) ??
                          "Seller Quote ${index + 1}";
                      final quotePrice =
                          q['offered_price'] ??
                          q['price'] ??
                          q['offered_amount'] ??
                          '0';
                      final quoteQty =
                          q['offered_quantity'] ?? q['quantity'] ?? '0';
                      final quoteUnit =
                          q['quantity_unit'] ?? q['unit'] ?? 'QTL';
                      final quoteRemark =
                          q['seller_remark'] ?? q['remark'] ?? '';
                      final canReply = q['can_reply'] == true;
                      final canAccept = q['can_accept'] == true;
                      final canReject = q['can_reject'] == true;
                      final List<dynamic> quoteMsgs = (q['messages'] is List)
                          ? (q['messages'] as List).where((message) {
                              if (message is! Map) return false;
                              return [
                                message['counter_price'],
                                message['counter_quantity'],
                                message['counter_bag_count'],
                              ].any(
                                (value) =>
                                    value != null &&
                                    value.toString().trim().isNotEmpty,
                              );
                            }).toList()
                          : [];

                      return GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  sellerName.toString(),
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  "₹$quotePrice",
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Offered Qty: $quoteQty $quoteUnit",
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            if (quoteRemark.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                "Note: $quoteRemark",
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],

                            // Messages / Proposals under quotation
                            if (quoteMsgs.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.05,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.15,
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: quoteMsgs.map((m) {
                                    final sRole =
                                        m['sender_role'] ??
                                        m['role'] ??
                                        'buyer';
                                    final cp = m['counter_price'] ?? '';
                                    final cq = m['counter_quantity'] ?? '';
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            sRole.toString().toUpperCase(),
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (cp.toString().isNotEmpty ||
                                              cq.toString().isNotEmpty)
                                            Text(
                                              "Counter: ₹$cp | $cq QTL",
                                              style: GoogleFonts.inter(
                                                fontSize: 10,
                                                color: const Color(0xFFE65100),
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],

                            if (canReply || canAccept || canReject) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (canReply)
                                    OutlinedButton.icon(
                                      onPressed: () => _openNegotiateDialog(
                                        context,
                                        rfqId: rfqCode,
                                        quotationId: quoteId,
                                        defaultPrice: quotePrice.toString(),
                                        defaultQty: quoteQty.toString(),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xFFE65100,
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xFFE65100),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.chat_bubble_outline,
                                        size: 14,
                                      ),
                                      label: const Text(
                                        "Counter",
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  if (canReject)
                                    OutlinedButton(
                                      onPressed: () => _updateQuotationStatus(
                                        context,
                                        rfqId: rfqCode,
                                        quotationId: quoteId,
                                        accept: false,
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                        side: const BorderSide(
                                          color: Colors.red,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                      ),
                                      child: const Text(
                                        "Reject",
                                        style: TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  if (canAccept)
                                    ElevatedButton(
                                      onPressed: () => _updateQuotationStatus(
                                        context,
                                        rfqId: rfqCode,
                                        quotationId: quoteId,
                                        accept: true,
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                      ),
                                      child: const Text(
                                        "Accept",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ],

                if (widget.preferBuyerOffer && sellerResponses.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _sectionTitle('Seller Responses (${sellerResponses.length})'),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: sellerResponses.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _buyerOfferResponseCard(
                      Map<String, dynamic>.from(sellerResponses[index] as Map),
                    ),
                  ),
                ],

                // The buyer-offer list may contain the seller's response row
                // directly (rather than its root request).  Keep its real
                // buyer actions available in that route as well.
                if (widget.preferBuyerOffer &&
                    sellerResponses.isEmpty &&
                    isBuyerOfferResponse) ...[
                  const SizedBox(height: 24),
                  _sectionTitle('Seller Response'),
                  _buyerOfferResponseCard(data),
                ],

                const SizedBox(height: 32),
                if ((widget.preferBuyerOffer &&
                        data['actions'] is Map &&
                        (data['actions'] as Map)['can_buyer_cancel'] == true) ||
                    (!widget.preferBuyerOffer &&
                        permissions['can_close'] == true))
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final effectiveId = int.tryParse(
                              (data['id'] ?? data['rfq_id'] ?? '').toString(),
                            ) ??
                            widget.offerId;
                        _showCancelConfirm(
                          context,
                          effectiveId,
                          buyerOffer: widget.preferBuyerOffer,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(IconlyLight.close_square),
                      label: const Text(
                        "CANCEL / CLOSE REQUIREMENT",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buyerOfferResponseCard(Map<String, dynamic> response) {
    final theme = Theme.of(context);
    final actions = response['actions'] is Map
        ? Map<String, dynamic>.from(response['actions'] as Map)
        : const <String, dynamic>{};
    final id = int.tryParse((response['id'] ?? '').toString());
    final status = response['status']?.toString() ?? 'pending';
    final seller = response['seller_name'] ?? 'Seller';
    final amount =
        response['latest_offered_amount'] ?? response['seller_offered_amount'];
    final quantity =
        response['latest_offered_quantity'] ??
        response['seller_offered_quantity'];
    final unit = response['quantity_unit'] ?? 'QTL';
    final priceUnit = response['amount_unit'] ?? unit;
    final canConfirm = id != null && actions['can_buyer_confirm'] == true;
    final canNegotiate = id != null && actions['can_buyer_negotiate'] == true;
    final canReject = id != null && actions['can_buyer_reject'] == true;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  seller.toString(),
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                ),
              ),
              _statusChip(status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Offer: ₹${amount ?? '-'} / $priceUnit · Qty: ${quantity ?? '-'} $unit',
            style: theme.textTheme.bodySmall,
          ),
          if (response['seller_remark']?.toString().trim().isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                response['seller_remark'].toString(),
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (canConfirm || canNegotiate || canReject) ...[
            const Divider(height: 24),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canNegotiate)
                  OutlinedButton.icon(
                    onPressed: () => _openBuyerOfferNegotiateDialog(
                      responseId: id,
                      defaultPrice: amount?.toString() ?? '',
                      defaultQty: quantity?.toString() ?? '',
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Counter'),
                  ),
                if (canReject)
                  OutlinedButton(
                    onPressed: () => _confirmBuyerOfferAction(
                      responseId: id,
                      action: 'buyer_reject',
                      title: 'Reject seller response?',
                      confirmLabel: 'Reject',
                      color: Colors.red,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                    child: const Text('Reject'),
                  ),
                if (canConfirm)
                  ElevatedButton.icon(
                    onPressed: () => _confirmBuyerOfferAction(
                      responseId: id,
                      action: 'buyer_confirm',
                      title: 'Confirm seller response?',
                      confirmLabel: 'Confirm',
                      color: Colors.green,
                    ),
                    icon: const Icon(Icons.check, size: 17),
                    label: const Text('Confirm'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusChip(String status) {
    final normalized = status.toLowerCase();
    final color = normalized.contains('reject') || normalized.contains('cancel')
        ? Colors.red
        : normalized.contains('confirm') || normalized.contains('deal')
        ? Colors.green
        : Colors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Future<void> _confirmBuyerOfferAction({
    required int responseId,
    required String action,
    required String title,
    required String confirmLabel,
    required Color color,
  }) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text(title),
        content: const Text('This action will update the live negotiation.'),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Get.back(result: true),
            child: Text(confirmLabel),
          ),
          OutlinedButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _submitBuyerOfferAction(responseId, <String, dynamic>{
        'action': action,
      });
    }
  }

  void _openBuyerOfferNegotiateDialog({
    required int responseId,
    required String defaultPrice,
    required String defaultQty,
  }) {
    final priceController = TextEditingController(text: defaultPrice);
    final quantityController = TextEditingController(text: defaultQty);
    final bagsController = TextEditingController();
    final packingController = TextEditingController();
    Get.dialog(
      AlertDialog(
        title: const Text('Counter seller response'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Counter price *'),
              ),
              TextField(
                controller: quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Counter quantity *',
                ),
              ),
              TextField(
                controller: bagsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Bags (optional)'),
              ),
              TextField(
                controller: packingController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Packing weight KG (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              final price = priceController.text.trim();
              final quantity = quantityController.text.trim();
              if (price.isEmpty || quantity.isEmpty) {
                AppSnackbar.showWarning(
                  title: 'Counter required',
                  message: 'Enter both counter price and quantity.',
                );
                return;
              }
              Get.back();
              _submitBuyerOfferAction(responseId, <String, dynamic>{
                'action': 'buyer_negotiate',
                'offered_amount': price,
                'offered_quantity': quantity,
                if (bagsController.text.trim().isNotEmpty)
                  'offered_bag_count': bagsController.text.trim(),
                if (packingController.text.trim().isNotEmpty)
                  'packing_weight_kg': packingController.text.trim(),
              });
            },
            child: const Text('Send counter'),
          ),
          OutlinedButton(onPressed: Get.back, child: const Text('Cancel')),
        ],
      ),
    );
  }

  Future<void> _submitBuyerOfferAction(
    int responseId,
    Map<String, dynamic> body,
  ) async {
    try {
      controller.isSending(true);
      final result = await BuyerServices.buyerOfferAction(responseId, body);
      AppSnackbar.showSuccess(
        title: 'Updated',
        message: result['message'] ?? 'Buyer offer updated successfully.',
      );
      await controller.fetchDetails(
        widget.offerId,
        silent: true,
        preferBuyerOffer: true,
      );
    } catch (error) {
      AppSnackbar.showError(
        title: 'Could not update offer',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      controller.isSending(false);
    }
  }

  void _openNegotiateDialog(
    BuildContext context, {
    required dynamic rfqId,
    required dynamic quotationId,
    required String defaultPrice,
    required String defaultQty,
  }) {
    final priceCtrl = TextEditingController(
      text: defaultPrice != '0' ? defaultPrice : '',
    );
    final qtyCtrl = TextEditingController(
      text: defaultQty != '0' ? defaultQty : '',
    );
    final bagCtrl = TextEditingController();
    final weightCtrl = TextEditingController();

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Counter Proposal",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GlassTextField(
                        controller: priceCtrl,
                        hintText: "Counter Price (₹)",
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassTextField(
                        controller: qtyCtrl,
                        hintText: "Counter Qty",
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GlassTextField(
                        controller: bagCtrl,
                        hintText: "Bag Count (opt)",
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassTextField(
                        controller: weightCtrl,
                        hintText: "Packing Wt (kg)",
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE65100),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        if (priceCtrl.text.trim().isEmpty &&
                            qtyCtrl.text.trim().isEmpty &&
                            bagCtrl.text.trim().isEmpty) {
                          AppSnackbar.showWarning(
                            title: "Counter required",
                            message:
                                "Enter a counter price, quantity, or bags.",
                          );
                          return;
                        }
                        Get.back();
                        controller.sendQuoteMessage(
                          rfqId: rfqId,
                          quotationId: quotationId,
                          counterPrice: priceCtrl.text.trim(),
                          counterQuantity: qtyCtrl.text.trim(),
                          bagCount: bagCtrl.text.trim(),
                          packingWeightKg: weightCtrl.text.trim(),
                          reloadDetailId: widget.offerId,
                          preferBuyerRequirement: widget.preferBuyerRequirement,
                        );
                      },
                      child: const Text("Send Proposal"),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => Get.back(),
                      child: const Text("Cancel"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateQuotationStatus(
    BuildContext context, {
    required dynamic rfqId,
    required dynamic quotationId,
    required bool accept,
  }) async {
    final label = accept ? 'accept' : 'reject';
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text(accept ? 'Accept quotation?' : 'Reject quotation?'),
        content: Text(
          accept
              ? 'This confirms the seller quotation and closes the other active quotations.'
              : 'This quotation will be rejected and cannot be negotiated further.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: accept ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Get.back(result: true),
            child: Text(accept ? 'Accept offer' : 'Reject quotation'),
          ),
          OutlinedButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      controller.isSending(true);
      final result = accept
          ? await BuyerServices.acceptRfqQuotation(
              rfqId: rfqId,
              quotationId: quotationId,
            )
          : await BuyerServices.rejectRfqQuotation(quotationId: quotationId);
      AppSnackbar.showSuccess(
        title: accept ? 'Quotation accepted' : 'Quotation rejected',
        message: result['message'] ?? 'Quotation $label successfully.',
      );
      await controller.fetchDetails(
        widget.offerId,
        silent: true,
        preferBuyerOffer: widget.preferBuyerOffer,
        preferBuyerRequirement: widget.preferBuyerRequirement,
      );
    } catch (error) {
      AppSnackbar.showError(
        title: 'Could not $label quotation',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      controller.isSending(false);
    }
  }

  Widget _buildStatusHeader(String status, {String? displayLabel}) {
    final normalized = status.toLowerCase();
    Color color = const Color(0xFFFFB300);
    if (normalized.contains('confirm') ||
        normalized.contains('deal') ||
        normalized.contains('active') ||
        normalized.contains('open')) {
      color = Colors.green;
    } else if (normalized.contains('cancel') || normalized.contains('reject')) {
      color = Colors.red;
    }

    final text = displayLabel ?? (status.replaceAll('_', ' ').toUpperCase());

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(IconlyLight.info_square, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "STATUS: $text",
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _detailCard(List<Widget> children) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(children: children),
    );
  }

  String _parseStringValue(dynamic val) {
    if (val == null) return "N/A";
    if (val is String) return val.trim().isNotEmpty ? val.trim() : "N/A";
    if (val is Map) {
      return val['name']?.toString() ??
          val['full_name']?.toString() ??
          val['title']?.toString() ??
          val['company_name']?.toString() ??
          val['category_name']?.toString() ??
          val['brand_name']?.toString() ??
          val.toString();
    }
    return val.toString();
  }

  Widget _infoRow(String label, dynamic value) {
    final displayStr = _parseStringValue(value);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Get.theme.disabledColor)),
          Expanded(
            child: Text(
              displayStr,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNegotiationSection({
    required Map<String, dynamic> thread,
    Map<String, dynamic>? data,
    required ThemeData theme,
    required Color primaryColor,
  }) {
    String? resolveVal(List<dynamic> candidates) {
      for (final c in candidates) {
        if (c != null) {
          final s = c.toString().trim();
          if (s.isNotEmpty && s != '-' && s.toLowerCase() != 'null') {
            return s;
          }
        }
      }
      return null;
    }

    String resolveQty(List<dynamic> candidates) {
      for (final c in candidates) {
        if (c != null) {
          final s = c.toString().trim();
          if (s.isNotEmpty && s != '-' && s.toLowerCase() != 'null') {
            final numVal = double.tryParse(s);
            if (numVal != null && numVal > 0) {
              return s;
            }
          }
        }
      }
      for (final c in candidates) {
        if (c != null) {
          final s = c.toString().trim();
          if (s.isNotEmpty && s != '-' && s.toLowerCase() != 'null') {
            return s;
          }
        }
      }
      return '-';
    }

    final status =
        thread['status']?.toString().replaceAll('_', ' ') ?? 'Pending';
    final sellerPrice = resolveVal([
      thread['seller_price'],
      thread['seller_snapshot_amount'],
      thread['seller_amount'],
      if (thread['product'] is Map) thread['product']['amount'],
      if (thread['product'] is Map) thread['product']['seller_price'],
      if (thread['product'] is Map) thread['product']['price'],
      if (thread['offer'] is Map) thread['offer']['amount'],
      if (thread['offer'] is Map) thread['offer']['seller_price'],
      data?['target_price'],
      data?['amount'],
      data?['price'],
      data?['seller_price'],
      data?['seller_snapshot_amount'],
      thread['amount'],
      thread['product_amount'],
    ]) ?? '-';

    final priceUnit = resolveVal([
      thread['price_unit'],
      thread['amount_unit'],
      if (thread['product'] is Map) thread['product']['amount_unit'],
      if (thread['product'] is Map) thread['product']['price_unit'],
      if (thread['offer'] is Map) thread['offer']['amount_unit'],
      if (thread['offer'] is Map) thread['offer']['price_unit'],
      data?['price_unit'],
      data?['amount_unit'],
      data?['unit'],
    ]) ?? 'ton';

    final availableQty = resolveQty([
      thread['seller_snapshot_quantity'],
      thread['available_quantity'],
      thread['available_stock'],
      thread['remaining_quantity'],
      thread['stock_quantity'],
      thread['seller_quantity'],
      if (thread['product'] is Map) thread['product']['seller_snapshot_quantity'],
      if (thread['product'] is Map) thread['product']['available_quantity'],
      if (thread['product'] is Map) thread['product']['remaining_quantity'],
      if (thread['product'] is Map) thread['product']['stock_quantity'],
      if (thread['product'] is Map) thread['product']['original_quantity'],
      if (thread['offer'] is Map) thread['offer']['seller_snapshot_quantity'],
      if (thread['offer'] is Map) thread['offer']['available_quantity'],
      if (thread['offer'] is Map) thread['offer']['remaining_quantity'],
      data?['seller_snapshot_quantity'],
      data?['available_quantity'],
      data?['remaining_quantity'],
      data?['original_quantity'],
      data?['stock_quantity'],
      thread['quantity'],
      data?['quantity'],
      data?['required_quantity'],
    ]);

    final qtyUnit = resolveVal([
      thread['quantity_unit'],
      if (thread['product'] is Map) thread['product']['quantity_unit'],
      if (thread['offer'] is Map) thread['offer']['quantity_unit'],
      data?['quantity_unit'],
      data?['unit'],
    ]) ?? 'qtl';

    final currentOffer = resolveVal([
      thread['latest_offered_amount'],
      thread['offered_amount'],
      thread['buyer_offered_amount'],
      thread['amount'],
    ]) ?? '-';

    final currentQty = resolveVal([
      thread['latest_offered_quantity'],
      thread['required_quantity'],
      thread['buyer_required_quantity'],
      thread['quantity'],
    ]) ?? '-';

    final buyerRemark =
        thread['buyer_remark'] ?? thread['remark'] ?? thread['initial_remark'];

    final canBuyerAccept = thread['deal_expired'] != true &&
        (thread['can_buyer_accept'] == true ||
            thread['can_accept'] == true ||
            thread['status']?.toString().toLowerCase() == 'seller_confirmed');
    final canBuyerReject =
        thread['can_buyer_reject'] == true ||
        thread['can_reject'] == true ||
        thread['status']?.toString().toLowerCase() == 'seller_confirmed';

    final messages = ((thread['messages'] as List?) ?? const [])
        .whereType<Map>()
        .map(Map<String, dynamic>.from)
        .toList();
    final logEntries = negotiationLogEntries(messages);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        _sectionTitle("Negotiation Summary"),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Status:", style: TextStyle(color: theme.disabledColor)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      _titleCase(status),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              _infoRow("Seller Price:", "₹$sellerPrice/$priceUnit"),
              _infoRow("Available Qty:", "$availableQty $qtyUnit"),
              _infoRow("Current Offer:", "₹$currentOffer/$priceUnit"),
              _infoRow("Current Qty:", "$currentQty $qtyUnit"),
              if (buyerRemark != null &&
                  buyerRemark.toString().trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.cardColor.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Buyer Remark",
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        buyerRemark.toString().trim(),
                        style: GoogleFonts.inter(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),
        _sectionTitle("Negotiation Log"),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.cardColor.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  color: Color(0xFFF95B12),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(13),
                    topRight: Radius.circular(13),
                  ),
                ),
                child: Text(
                  "Negotiation Log",
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Initial submission log bubble
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${thread['buyer_display_id'] ?? thread['buyer_name'] ?? 'Buyer'} submitted initial offer:",
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Price: ₹${thread['initial_offered_amount'] ?? thread['offered_amount'] ?? currentOffer}/${thread['price_unit'] ?? priceUnit}",
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          Text(
                            "Requested: ${thread['initial_required_quantity'] ?? thread['required_quantity'] ?? currentQty} ${thread['quantity_unit'] ?? qtyUnit}",
                            style: GoogleFonts.inter(fontSize: 12),
                          ),
                          if (thread['created_at'] != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              _logTime(thread['created_at']),
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (logEntries.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...logEntries.map((entry) {
                        final m = entry.message;
                        final role = entry.heading;
                        final p = m['counter_price'] ?? '';
                        final q = m['counter_quantity'] ?? '';
                        return Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(12),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: theme.dividerColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                role,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (entry.time.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  entry.time,
                                  style: GoogleFonts.inter(fontSize: 10, color: Colors.grey),
                                ),
                              ],
                              if (p.toString().isNotEmpty ||
                                  q.toString().isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  "Counter: ₹$p | $q $qtyUnit",
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: const Color(0xFFE65100),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                    ] else ...[
                      const SizedBox(height: 14),
                      Center(
                        child: Text(
                          "No negotiation proposals yet.",
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        // Buyer Actions
        if (canBuyerAccept || canBuyerReject) ...[
          const SizedBox(height: 24),
          _sectionTitle("Buyer Action"),
          Row(
            children: [
              if (canBuyerAccept)
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _handleBuyerDecision(thread: thread, accept: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 0,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text(
                        "Accept",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              if (canBuyerAccept && canBuyerReject) const SizedBox(width: 12),
              if (canBuyerReject)
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _handleBuyerDecision(thread: thread, accept: false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 0,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text(
                        "Reject",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _handleBuyerDecision({
    required Map<String, dynamic> thread,
    required bool accept,
  }) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text(accept ? 'Accept seller offer?' : 'Reject seller offer?'),
        content: Text(
          accept
              ? 'This confirms the seller offer and completes the deal agreement.'
              : 'This negotiation will be rejected and closed.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: accept ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Get.back(result: true),
            child: Text(accept ? 'Confirm Deal' : 'Reject'),
          ),
          OutlinedButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final pId =
        widget.productId ??
        int.tryParse(
          (thread['product_id'] ?? thread['product']?['id'] ?? '').toString(),
        ) ??
        widget.offerId;
    final iId =
        widget.interestId ??
        int.tryParse(
          (thread['interest_id'] ?? thread['id'] ?? '').toString(),
        ) ??
        0;

    if (pId <= 0 || iId <= 0) {
      AppSnackbar.showError(
        title: 'Error',
        message: 'Product or Interest ID not found for negotiation.',
      );
      return;
    }

    if (accept) {
      await controller.confirmOfferInterest(productId: pId, interestId: iId);
    } else {
      await controller.rejectOfferInterest(productId: pId, interestId: iId);
    }
  }

  String? _formatExpiry(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    if (str.isEmpty || str == 'null' || str == '-') return null;

    DateTime? dt = DateTime.tryParse(str);
    if (dt == null) {
      try {
        dt = DateFormat('dd-MM-yyyy HH:mm').parse(str);
      } catch (_) {
        try {
          dt = DateFormat('dd/MM/yyyy HH:mm').parse(str);
        } catch (_) {
          try {
            dt = DateFormat('yyyy-MM-dd HH:mm:ss').parse(str);
          } catch (_) {}
        }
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

  String _titleCase(String text) {
    if (text.isEmpty) return text;
    return text
        .split(' ')
        .map((w) {
          if (w.isEmpty) return w;
          return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
        })
        .join(' ');
  }

  void _showCancelConfirm(
    BuildContext context,
    int id, {
    required bool buyerOffer,
  }) {
    final theme = Theme.of(context);
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 8,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 26,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Cancel Requirement",
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Are you sure you want to cancel and close this buying requirement?",
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  height: 1.4,
                  color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        Get.back();
                        try {
                          if (buyerOffer) {
                            await BuyerServices.buyerOfferAction(id, {
                              'action': 'buyer_cancel',
                            });
                          } else {
                            await BuyerServices.cancelOffer(id);
                          }
                          AppSnackbar.showSuccess(
                            title: 'Cancelled',
                            message: buyerOffer
                                ? 'Buyer offer cancelled successfully.'
                                : 'Requirement cancelled successfully.',
                          );
                          await controller.fetchDetails(
                            id,
                            silent: true,
                            preferBuyerOffer: buyerOffer,
                            preferBuyerRequirement: !buyerOffer,
                          );
                        } catch (error) {
                          AppSnackbar.showError(
                            title: 'Could not cancel',
                            message: error.toString().replaceFirst('Exception: ', ''),
                          );
                        }
                      },
                      child: Text(
                        "Yes, Cancel",
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(
                          color: theme.dividerColor.withValues(alpha: 0.6),
                          width: 1.2,
                        ),
                        foregroundColor: theme.textTheme.bodyLarge?.color,
                      ),
                      onPressed: () => Get.back(),
                      child: Text(
                        "No",
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
