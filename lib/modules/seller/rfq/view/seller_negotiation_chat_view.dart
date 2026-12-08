import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';

import '../../common/seller_ui.dart';
import '../controller/seller_rfq_controller.dart';
import '../model/seller_rfq_model.dart';
import 'seller_submit_quote_dialog.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/rfq_terms.dart';

class SellerNegotiationChatView extends StatefulWidget {
  final String rfqId;

  const SellerNegotiationChatView({super.key, required this.rfqId});

  @override
  State<SellerNegotiationChatView> createState() =>
      _SellerNegotiationChatViewState();
}

class _SellerNegotiationChatViewState extends State<SellerNegotiationChatView> {
  final scrollController = ScrollController();
  late final SellerRfqDetailController controller;
  Worker? messageWorker;

  @override
  void initState() {
    super.initState();
    controller = Get.find<SellerRfqDetailController>(
      tag: 'seller_rfq_${widget.rfqId}',
    );
    messageWorker = ever(controller.thread, (_) => _scrollToLatest());
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToLatest());
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    messageWorker?.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final rfq = controller.rfq.value;
      final quotation = controller.thread.value;
      return Scaffold(
        appBar: AppBar(leading: const AppBarLeading(), leadingWidth: AppBarLeading.widthFor(context), 
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                rfq?.title ?? 'Negotiation',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              // Whose chat this is, by the Buyer's unique id.
              if ((quotation?.buyerDisplayId ?? '').isNotEmpty)
                Text(
                  'Buyer ${quotation!.buyerDisplayId}',
                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              Text(
                'Live negotiation • auto-refresh',
                style: GoogleFonts.inter(fontSize: 11, color: Colors.green),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => controller.load(),
              icon: const Icon(IconlyLight.swap),
              tooltip: 'Refresh negotiation',
            ),
          ],
        ),
        body: quotation == null
            ? const Center(child: Text('Negotiation is not available.'))
            : Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: controller.load,
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                        children: [
                          _summary(context, rfq, quotation),
                          const SizedBox(height: 14),
                          _initialQuotation(context, quotation),
                          ..._messageCards(context, quotation),
                          if (quotation.messages.isEmpty && !quotation.acceptedRequirement)
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'No counter proposals yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (quotation.canAccept || quotation.canReject || quotation.canReply)
                    SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (quotation.canAccept || quotation.canReject)
                            _decisionBar(quotation),
                          if (quotation.canReply) _counterBar(context),
                        ],
                      ),
                    ),
                  if (!quotation.isReadOnly &&
                      !quotation.canAccept &&
                      !quotation.canReject &&
                      !quotation.canReply)
                    _waitingBar(context),
                ],
              ),
      );
    });
  }

  Widget _summary(
    BuildContext context,
    SellerRfqModel? rfq,
    SellerQuotationModel quotation,
  ) {
    final unit = quotation.latestQuantityUnit ?? quotation.quantityUnit;
    final latestQuantity = quotation.latestQuantity ?? quotation.offeredQuantity;
    final bags = RfqTerms.bagsText(
      latestQuantity,
      unit,
      quotation.latestPackingWeightKg,
      quotation.latestPackingUnit,
    );

    Widget row(String label, String value) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Negotiation Summary',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SellerUi.statusChip(quotation.status),
            ],
          ),
          const Divider(height: 16),
          row(
            'Buyer Target:',
            '₹${rfq?.targetPrice ?? '-'} / ${rfq?.priceUnit ?? quotation.priceUnit ?? ''}',
          ),
          row(
            'Initial Offer:',
            '₹${quotation.offeredPrice ?? '-'} / ${quotation.priceUnit ?? ''}',
          ),
          row(
            'Latest Offer:',
            '₹${quotation.latestPrice ?? quotation.offeredPrice ?? '-'} / ${quotation.priceUnit ?? ''}',
          ),
          row(
            'Latest Quantity:',
            RfqTerms.quantity(latestQuantity, unit),
          ),
          if (bags.isNotEmpty) row('Bags:', bags),
          row(
            'Delivery Period:',
            RfqTerms.period(quotation.latestDeliveryFrom, quotation.latestDeliveryTo),
          ),
        ],
      ),
    );
  }

  Widget _initialQuotation(
    BuildContext context,
    SellerQuotationModel quotation,
  ) {
    final bags = RfqTerms.bagsText(
      quotation.offeredQuantity,
      quotation.quantityUnit,
      quotation.packingWeightKg,
      quotation.packingUnit,
    );
    return Align(
      alignment: Alignment.centerRight,
      child: _messageCard(
        context,
        mine: true,
        title: quotation.acceptedRequirement
            ? 'You accepted the requirement'
            : 'You submitted the initial quotation',
        body: [
          '₹${quotation.offeredPrice ?? '-'} / ${quotation.priceUnit ?? ''}',
          RfqTerms.quantity(quotation.offeredQuantity, quotation.quantityUnit),
          if (bags.isNotEmpty) bags,
          if ((quotation.deliveryFrom ?? '').isNotEmpty)
            'Delivery: ${RfqTerms.period(quotation.deliveryFrom, quotation.deliveryTo)}',
        ].join('\n'),
        time: quotation.createdAt,
      ),
    );
  }

  /// The log, keeping track of the packing that applies at each message so the bags can be shown.
  List<Widget> _messageCards(BuildContext context, SellerQuotationModel quotation) {
    String? packingKg = quotation.packingWeightKg;
    String? packingUnit = quotation.packingUnit;
    return [
      for (final message in quotation.messages)
        () {
          if (RfqTerms.number(message.packingWeightKg) != null) {
            packingKg = message.packingWeightKg;
            packingUnit = message.packingUnit;
          }
          return _bubble(context, message, quotation, packingKg, packingUnit);
        }(),
    ];
  }

  Widget _bubble(
    BuildContext context,
    NegotiationMessageModel message,
    SellerQuotationModel quotation,
    String? packingKg,
    String? packingUnit,
  ) {
    final mine = message.senderRole == 'seller';
    final quantityUnit = (message.quantityUnit ?? '').isNotEmpty ? message.quantityUnit : quotation.quantityUnit;
    final hasQuantity = RfqTerms.number(message.counterQuantity) != null;
    final newPacking = RfqTerms.number(message.packingWeightKg) != null;
    final bags = hasQuantity ? RfqTerms.bagsText(message.counterQuantity, quantityUnit, packingKg, packingUnit) : '';
    final parts = <String>[
      if (RfqTerms.number(message.counterPrice) != null)
        'Price: ₹${message.counterPrice} / ${(message.priceUnit ?? '').isNotEmpty ? message.priceUnit : quotation.priceUnit ?? ''}',
      if (hasQuantity) 'Quantity: ${RfqTerms.quantity(message.counterQuantity, quantityUnit)}',
      if (bags.isNotEmpty)
        'Bags: $bags'
      else if (newPacking)
        'Packing: ${RfqTerms.packing(message.packingWeightKg, message.packingUnit)}',
      if ((message.counterDeliveryFrom ?? '').isNotEmpty)
        'Delivery: ${RfqTerms.period(message.counterDeliveryFrom, message.counterDeliveryTo)}',
      if ((message.message ?? '').isNotEmpty) message.message!,
    ];
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: _messageCard(
        context,
        mine: mine,
        title: mine
            ? 'You'
            : message.senderRole == 'buyer' && (quotation.buyerDisplayId ?? '').isNotEmpty
            ? quotation.buyerDisplayId!
            : (message.senderName ??
                  message.senderRole.capitalizeFirst ??
                  'Buyer'),
        body: parts.join('\n'),
        time: message.createdAt,
      ),
    );
  }

  Widget _messageCard(
    BuildContext context, {
    required bool mine,
    required String title,
    required String body,
    String? time,
  }) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.78,
      ),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: mine
            ? SellerUi.primary.withValues(alpha: 0.18)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(mine ? 16 : 4),
          bottomRight: Radius.circular(mine ? 4 : 16),
        ),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(body, style: GoogleFonts.inter(fontSize: 13, height: 1.35)),
          const SizedBox(height: 4),
          Text(
            SellerUi.date(time),
            style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _decisionBar(SellerQuotationModel quotation) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          if (quotation.canAccept)
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: controller.accept,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Accept',
                        maxLines: 1,
                        softWrap: false,
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (quotation.canAccept && quotation.canReject)
            const SizedBox(width: 12),
          if (quotation.canReject)
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: controller.reject,
                  icon: const Icon(Icons.close, size: 18),
                  label: Text(
                    'Reject',
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    side: const BorderSide(
                      color: Color(0xFFD32F2F),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _waitingBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: const Text(
          'Waiting for the other party to respond.',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _counterBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () async {
            await SellerSubmitQuoteDialog.showCounter(context, controller);
            _scrollToLatest();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: SellerUi.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.handshake_outlined, size: 20),
          label: const Text('Counter Offer'),
        ),
      ),
    );
  }
}
