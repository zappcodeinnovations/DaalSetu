import 'package:flutter/material.dart';

import '../../common/seller_ui.dart';
import '../controller/seller_rfq_controller.dart';
import '../model/seller_rfq_model.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:daalsetu/widgets/rfq_terms.dart';

/// The seller's forms on a buyer requirement: Accept Requirement, Negotiate (the first quotation) and
/// the Counter Offer inside a negotiation.
class SellerSubmitQuoteDialog {
  /// Take the requirement as posted; only the seller's packing can be added.
  static Future<void> showAccept(
    BuildContext context,
    SellerRfqDetailController controller,
    SellerRfqModel rfq,
  ) async {
    final packing = RfqPackingController();
    await showRfqSheet(
      context,
      title: 'Accept Requirement',
      primaryLabel: 'Accept Requirement',
      fields: (context, setSheetState) => [
        RfqTermTiles(
          price: '₹${rfq.targetPrice ?? '-'} / ${rfq.priceUnit.toUpperCase()}',
          quantity: RfqTerms.quantity(rfq.requiredQuantity, rfq.quantityUnit),
          period: RfqTerms.period(rfq.deliveryFrom, rfq.deliveryTo),
        ),
        const SizedBox(height: 18),
        RfqPackingFields(packing: packing, quantityUnit: rfq.quantityUnit, fallbackQuantity: rfq.requiredQuantity),
      ],
      onSubmit: () => controller.acceptRequirement(packingWeight: packing.value, packingUnit: packing.unit.value),
    );
  }

  /// Negotiate: the seller's own price, quantity, packing and delivery period.
  static Future<void> show(
    BuildContext context,
    SellerRfqDetailController controller,
    SellerRfqModel rfq,
  ) async {
    final price = TextEditingController(text: RfqTerms.trim(rfq.targetPrice));
    final quantity = TextEditingController(text: RfqTerms.trim(rfq.requiredQuantity));
    final terms = TextEditingController(text: rfq.deliveryTerms ?? '');
    final remark = TextEditingController();
    final packing = RfqPackingController();
    // The buyer's period is the starting proposal while it can still be proposed.
    var from = DeliveryPeriodPicker.parseUpcoming(rfq.deliveryFrom);
    var to = from == null ? null : DeliveryPeriodPicker.parseUpcoming(rfq.deliveryTo);

    await showRfqSheet(
      context,
      title: 'Your Quotation',
      primaryLabel: 'Submit Quotation',
      fields: (context, setSheetState) => [
        RfqNumberField(controller: price, label: 'Offered Price (₹ per ${rfq.priceUnit.toUpperCase()}) *'),
        const SizedBox(height: 14),
        RfqNumberField(controller: quantity, label: 'Offered Quantity (${rfq.quantityUnit.toUpperCase()}) *'),
        const SizedBox(height: 14),
        RfqPackingFields(packing: packing, quantityUnit: rfq.quantityUnit, quantity: quantity, strict: true),
        const SizedBox(height: 14),
        DeliveryPeriodPicker(
          label: 'Delivery Period',
          from: from,
          to: to,
          onChanged: (start, end) => setSheetState(() {
            from = start;
            to = end;
          }),
        ),
        const SizedBox(height: 14),
        TextField(controller: terms, minLines: 2, maxLines: 4, decoration: rfqInput('Delivery Terms / Logistics')),
        const SizedBox(height: 14),
        TextField(controller: remark, decoration: rfqInput('Seller Remark')),
      ],
      onSubmit: () async {
        if ((RfqTerms.number(price.text) ?? 0) <= 0 || (RfqTerms.number(quantity.text) ?? 0) <= 0) {
          SellerUi.error('Enter the price and the quantity.');
          return false;
        }
        final bagsError = RfqTerms.bagsError(quantity.text, rfq.quantityUnit, packing.weightKg);
        if (bagsError != null) {
          SellerUi.error(bagsError);
          return false;
        }
        return controller.submitQuote(
          price: price.text.trim(),
          quantity: quantity.text.trim(),
          packingWeight: packing.value,
          packingUnit: packing.unit.value,
          deliveryFrom: from == null ? null : DeliveryPeriodPicker.apiDate(from!),
          deliveryTo: to == null ? null : DeliveryPeriodPicker.apiDate(to!),
          deliveryTerms: terms.text.trim(),
          remark: remark.text.trim(),
        );
      },
    );
  }

  /// Counter Offer: any of price, quantity, packing or delivery period.
  static Future<void> showCounter(BuildContext context, SellerRfqDetailController controller) async {
    final thread = controller.thread.value;
    if (thread == null) return;
    final priceUnit = (thread.priceUnit ?? 'qtl').toUpperCase();
    final unit = RfqTerms.unitOf(thread.latestQuantityUnit ?? thread.quantityUnit);
    final latestQuantity = thread.latestQuantity ?? thread.offeredQuantity;
    final price = TextEditingController();
    final quantity = TextEditingController();
    final packing = RfqPackingController(weightKg: thread.latestPackingWeightKg, unit: thread.latestPackingUnit);
    DateTime? from;
    DateTime? to;

    await showRfqSheet(
      context,
      title: 'Counter Offer',
      primaryLabel: 'Submit Negotiation',
      fields: (context, setSheetState) => [
        RfqTermTiles(
          price: '₹${thread.latestPrice ?? thread.offeredPrice ?? '-'} / $priceUnit',
          quantity: RfqTerms.quantity(latestQuantity, unit),
          period: RfqTerms.period(thread.latestDeliveryFrom, thread.latestDeliveryTo),
        ),
        const SizedBox(height: 18),
        RfqNumberField(controller: price, label: 'Counter Price (₹ per $priceUnit)'),
        const SizedBox(height: 14),
        RfqNumberField(controller: quantity, label: 'Counter Quantity (${unit.toUpperCase()})'),
        const SizedBox(height: 14),
        RfqPackingFields(
          packing: packing,
          quantityUnit: unit,
          quantity: quantity,
          fallbackQuantity: latestQuantity,
          strict: true,
        ),
        const SizedBox(height: 14),
        DeliveryPeriodPicker(
          label: 'Delivery Period',
          from: from,
          to: to,
          onChanged: (start, end) => setSheetState(() {
            from = start;
            to = end;
          }),
        ),
      ],
      onSubmit: () async {
        final packingChanged = packing.changed && packing.value.isNotEmpty;
        if (price.text.trim().isEmpty && quantity.text.trim().isEmpty && !packingChanged && from == null) {
          SellerUi.error('Enter a counter price, quantity, or delivery period.');
          return false;
        }
        if (quantity.text.trim().isNotEmpty || packingChanged) {
          final bagsError = RfqTerms.bagsError(
            quantity.text.trim().isEmpty ? latestQuantity : quantity.text,
            unit,
            packing.weightKg,
          );
          if (bagsError != null) {
            SellerUi.error(bagsError);
            return false;
          }
        }
        return controller.sendMessage(
          counterPrice: price.text.trim(),
          counterQuantity: quantity.text.trim(),
          packingWeight: packingChanged ? packing.value : null,
          packingUnit: packing.unit.value,
          deliveryFrom: from == null ? null : DeliveryPeriodPicker.apiDate(from!),
          deliveryTo: to == null ? null : DeliveryPeriodPicker.apiDate(to!),
        );
      },
    );
  }
}
