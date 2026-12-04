import 'package:flutter/material.dart';

import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:daalsetu/widgets/rfq_terms.dart';

/// The terms on the table in a quotation as the requirement API returns it.
class RfqQuotationTerms {
  RfqQuotationTerms(Map<dynamic, dynamic> quotation)
      : this._(quotation, quotation['latest_terms'] is Map ? quotation['latest_terms'] as Map : const {});

  RfqQuotationTerms._(Map<dynamic, dynamic> quotation, Map<dynamic, dynamic> latest)
      : price = latest['latest_price'] ?? quotation['offered_price'],
        priceUnit = RfqTerms.unitOf(quotation['price_unit']),
        quantity = latest['latest_quantity'] ?? quotation['offered_quantity'],
        unit = RfqTerms.unitOf(latest['latest_quantity_unit'] ?? quotation['quantity_unit']),
        packingWeightKg = latest['latest_packing_weight_kg'] ?? quotation['packing_weight_kg'],
        packingUnit = latest['latest_packing_unit'] ?? quotation['packing_unit'],
        deliveryFrom = latest['latest_delivery_from'] ?? quotation['delivery_from'],
        deliveryTo = latest['latest_delivery_to'] ?? quotation['delivery_to'],
        acceptedRequirement = quotation['accepted_requirement'] == true;

  final Object? price;
  final String priceUnit;
  final Object? quantity;
  final String unit;
  final Object? packingWeightKg;
  final Object? packingUnit;
  final Object? deliveryFrom;
  final Object? deliveryTo;
  final bool acceptedRequirement;

  String get priceText => '₹${price ?? '-'} / ${priceUnit.toUpperCase()}';
  String get quantityText => RfqTerms.quantity(quantity, unit);
  String get bagsText => RfqTerms.bagsText(quantity, unit, packingWeightKg, packingUnit);
  String get periodText => RfqTerms.period(deliveryFrom, deliveryTo);
}

/// What one counter proposal changed, a line each.
List<String> rfqCounterLines(Map<dynamic, dynamic> message, {String quotationUnit = 'qtl'}) {
  bool has(Object? value) => RfqTerms.number(value) != null;
  final unit = RfqTerms.unitOf(message['quantity_unit'], RfqTerms.unitOf(quotationUnit));
  final from = '${message['counter_delivery_from'] ?? ''}';
  return [
    if (has(message['counter_price'])) 'Price: ₹${message['counter_price']}',
    if (has(message['counter_quantity'])) 'Quantity: ${RfqTerms.quantity(message['counter_quantity'], unit)}',
    if (has(message['packing_weight_kg']))
      'Packing: ${RfqTerms.packing(message['packing_weight_kg'], message['packing_unit'])}'
          '${message['counter_bag_count'] == null ? '' : ' (${message['counter_bag_count']} bags)'}',
    if (from.isNotEmpty && from != 'null')
      'Delivery: ${RfqTerms.period(from, message['counter_delivery_to'])}',
  ];
}

/// The buyer's counter proposal: price, quantity and delivery period. Packing and bags are the seller's;
/// the buyer only sees how many bags a quantity makes.
Future<bool?> showRfqBuyerCounterSheet(
  BuildContext context, {
  required Map<dynamic, dynamic> quotation,
  required Future<bool> Function({String? price, String? quantity, String? deliveryFrom, String? deliveryTo}) onSend,
}) {
  final terms = RfqQuotationTerms(quotation);
  final price = TextEditingController();
  final quantity = TextEditingController();
  DateTime? from;
  DateTime? to;
  return showRfqSheet(
    context,
    title: 'Counter Proposal',
    primaryLabel: 'Send Proposal',
    fields: (context, setSheetState) => [
      RfqTermTiles(price: terms.priceText, quantity: terms.quantityText, period: terms.periodText),
      const SizedBox(height: 18),
      RfqNumberField(controller: price, label: 'Counter Price (₹ per ${terms.priceUnit.toUpperCase()})'),
      const SizedBox(height: 14),
      RfqNumberField(controller: quantity, label: 'Counter Quantity (${terms.unit.toUpperCase()})'),
      ListenableBuilder(
        listenable: quantity,
        builder: (context, _) {
          final typed = RfqTerms.number(quantity.text);
          final bags = RfqTerms.bagsText(
            typed != null && typed > 0 ? typed : terms.quantity,
            terms.unit,
            terms.packingWeightKg,
            terms.packingUnit,
          );
          if (bags.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Align(alignment: Alignment.centerLeft, child: RfqBagsPill(bags)),
          );
        },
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
      if (price.text.trim().isEmpty && quantity.text.trim().isEmpty && from == null) {
        AppSnackbar.showWarning(
          title: 'Counter required',
          message: 'Enter a counter price, quantity, or delivery period.',
        );
        return false;
      }
      return onSend(
        price: price.text.trim(),
        quantity: quantity.text.trim(),
        deliveryFrom: from == null ? null : DeliveryPeriodPicker.apiDate(from!),
        deliveryTo: to == null ? null : DeliveryPeriodPicker.apiDate(to!),
      );
    },
  );
}
