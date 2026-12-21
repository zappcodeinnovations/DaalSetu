import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';

/// Terms of a buyer requirement negotiation, with the same rules as the website: the packing belongs to
/// the seller and is typed in KG, QTL or TON, the bags follow from the quantity, and both sides can
/// negotiate the delivery period.
class RfqTerms {
  RfqTerms._();

  static const Map<String, double> unitKg = {'kg': 1, 'qtl': 100, 'ton': 1000};

  static String unitOf(Object? raw, [String fallback = 'qtl']) {
    final text = '${raw ?? ''}'.trim().toLowerCase();
    return unitKg.containsKey(text) ? text : fallback;
  }

  static double? number(Object? raw) {
    final value = double.tryParse('${raw ?? ''}'.replaceAll(',', '').trim());
    return value != null && value.isFinite ? value : null;
  }

  /// 120.000 -> "120", 0.560 -> "0.56"; empty when there is no number.
  static String trim(Object? raw) {
    final value = number(raw);
    if (value == null) return '';
    var text = value.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    return text;
  }

  /// "120 QTL"
  static String quantity(Object? value, Object? unit) {
    final text = trim(value);
    return text.isEmpty ? '-' : '$text ${unitOf(unit).toUpperCase()}';
  }

  /// A stored packing weight (KG) in the unit it was typed in: "50 KG", "0.5 QTL".
  static String packing(Object? weightKg, Object? unit) {
    final kg = number(weightKg);
    if (kg == null || kg <= 0) return '';
    final typed = unitOf(unit, 'kg');
    return '${trim(kg / unitKg[typed]!)} ${typed.toUpperCase()}';
  }

  /// The bag count of a quantity. `exact` is false when it is not a whole number of bags.
  static ({int count, bool exact})? bags(Object? quantity, Object? quantityUnit, Object? packingKg) {
    final amount = number(quantity);
    final weight = number(packingKg);
    if (amount == null || amount <= 0 || weight == null || weight <= 0) return null;
    final perUnit = unitKg[unitOf(quantityUnit)]!;
    final kg = amount * perUnit;
    var count = (kg / weight).round();
    if (count < 1) count = 1;
    return (count: count, exact: (count * weight - kg).abs() <= perUnit * 0.0005 + 1e-9);
  }

  /// "240 bags of 50 KG", "About 214 bags of 56 KG"; empty without packing.
  static String bagsText(Object? quantity, Object? quantityUnit, Object? packingKg, Object? packingUnit) {
    final result = bags(quantity, quantityUnit, packingKg);
    if (result == null) return '';
    return (result.exact ? '@count bags of @packing' : 'About @count bags of @packing').trParams({'count': '${result.count}', 'packing': packing(packingKg, packingUnit)});
  }

  /// The quantities around [quantity] that are a whole number of bags.
  static List<({String quantity, int bags})> nearest(double quantity, Object? quantityUnit, double packingKg) {
    final perUnit = unitKg[unitOf(quantityUnit)]!;
    final lower = (quantity * perUnit / packingKg).floor();
    return [
      for (final count in [lower, lower + 1])
        if (count >= 1) (quantity: trim(count * packingKg / perUnit), bags: count),
    ];
  }

  /// Why a quantity the seller typed cannot be sent with this packing; null when it can.
  static String? bagsError(Object? quantity, Object? quantityUnit, Object? packingKg) {
    final result = bags(quantity, quantityUnit, packingKg);
    if (result == null || result.exact) return null;
    final unit = unitOf(quantityUnit).toUpperCase();
    return '@quantity @unit is not a whole number of @packing KG bags.'.trParams({'quantity': trim(quantity), 'unit': unit, 'packing': trim(packingKg)});
  }

  static String period(Object? from, Object? to) {
    final text = DeliveryPeriodPicker.periodText(from?.toString(), to?.toString());
    return text.isEmpty ? '-' : text;
  }
}

/// The seller's packing as typed in a form.
class RfqPackingController {
  RfqPackingController({Object? weightKg, Object? unit})
      : unit = ValueNotifier<String>(RfqTerms.unitOf(unit, 'kg')),
        text = TextEditingController() {
    final kg = RfqTerms.number(weightKg);
    if (kg != null && kg > 0) text.text = RfqTerms.trim(kg / RfqTerms.unitKg[this.unit.value]!);
    _openingText = text.text;
    _openingUnit = this.unit.value;
  }

  final TextEditingController text;
  final ValueNotifier<String> unit;
  late final String _openingText;
  late final String _openingUnit;

  String get value => text.text.trim();

  double? get weightKg {
    final typed = RfqTerms.number(value);
    return typed == null || typed <= 0 ? null : typed * RfqTerms.unitKg[unit.value]!;
  }

  bool get changed => value != _openingText || unit.value != _openingUnit;

  void dispose() {
    text.dispose();
    unit.dispose();
  }
}

InputDecoration rfqInput(String label) => InputDecoration(
      labelText: label,
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    );

/// A decimal quantity / price field.
class RfqNumberField extends StatelessWidget {
  const RfqNumberField({super.key, required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          LengthLimitingTextInputFormatter(12),
        ],
        decoration: rfqInput(label),
      );
}

/// Packing per bag with its unit, and the bags that follow from it. With [strict], a quantity the seller
/// typed (or a packing they changed) must be a whole number of bags; the nearest quantities are offered.
class RfqPackingFields extends StatelessWidget {
  const RfqPackingFields({
    super.key,
    required this.packing,
    required this.quantityUnit,
    this.quantity,
    this.fallbackQuantity,
    this.strict = false,
  });

  final RfqPackingController packing;
  final String quantityUnit;

  /// The quantity field of the form, when it has one.
  final TextEditingController? quantity;

  /// The quantity the bags are counted for while the field is empty.
  final Object? fallbackQuantity;
  final bool strict;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: RfqNumberField(controller: packing.text, label: 'Packing per Bag'.tr)),
            const SizedBox(width: 10),
            SizedBox(
              width: 108,
              child: ValueListenableBuilder<String>(
                valueListenable: packing.unit,
                builder: (context, unit, _) => DropdownButtonFormField<String>(
                  initialValue: unit,
                  isExpanded: true,
                  decoration: rfqInput('Unit'.tr),
                  items: [
                    for (final key in RfqTerms.unitKg.keys)
                      DropdownMenuItem(value: key, child: Text(key.toUpperCase())),
                  ],
                  onChanged: (value) => packing.unit.value = value ?? 'kg',
                ),
              ),
            ),
          ],
        ),
        ListenableBuilder(
          listenable: Listenable.merge([packing.text, packing.unit, if (quantity != null) quantity!]),
          builder: (context, _) {
            final typed = RfqTerms.number(quantity?.text);
            final amount = (typed != null && typed > 0) ? typed : RfqTerms.number(fallbackQuantity);
            final weight = packing.weightKg;
            final result = RfqTerms.bags(amount, quantityUnit, weight);
            if (result == null) return const SizedBox.shrink();
            final blocked = strict && quantity != null && !result.exact && ((typed ?? 0) > 0 || packing.changed);
            if (!blocked) {
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: RfqBagsPill((result.exact ? '@count bags' : 'About @count bags').trParams({'count': '${result.count}'})),
              );
            }
            final error = Theme.of(context).colorScheme.error;
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    RfqTerms.bagsError(amount, quantityUnit, weight)!,
                    style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600, color: error),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final option in RfqTerms.nearest(amount!, quantityUnit, weight!))
                        ActionChip(
                          label: Text(
                            'Use @quantity @unit (@bags bags)'.trParams({'quantity': option.quantity, 'unit': RfqTerms.unitOf(quantityUnit).toUpperCase(), 'bags': '${option.bags}'}),
                          ),
                          side: const BorderSide(color: AppTheme.secondaryOrange),
                          onPressed: () => quantity!.text = option.quantity,
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// A bag count worked out from the seller's packing.
class RfqBagsPill extends StatelessWidget {
  const RfqBagsPill(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.secondaryOrange.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 16, color: AppTheme.secondaryOrange),
            const SizedBox(width: 8),
            Text(text, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

/// Price, quantity and delivery period as three tiles.
class RfqTermTiles extends StatelessWidget {
  const RfqTermTiles({super.key, required this.price, required this.quantity, required this.period});

  final String price;
  final String quantity;
  final String period;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget tile(IconData icon, String label, String value) => Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.7)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppTheme.secondaryOrange),
              const SizedBox(width: 10),
              Text(label, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
    return Column(
      children: [
        tile(Icons.currency_rupee_rounded, 'Price'.tr, price),
        const SizedBox(height: 8),
        tile(Icons.scale_outlined, 'Quantity'.tr, quantity),
        const SizedBox(height: 8),
        tile(Icons.local_shipping_outlined, 'Delivery Period'.tr, period),
      ],
    );
  }
}

/// A form in a bottom sheet: title, scrollable fields, then Cancel and the primary action.
/// The sheet stays open (with everything typed) until [onSubmit] says it went through.
Future<bool?> showRfqSheet(
  BuildContext context, {
  required String title,
  required String primaryLabel,
  required List<Widget> Function(BuildContext context, StateSetter setSheetState) fields,
  required Future<bool> Function() onSubmit,
}) {
  var busy = false;
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(title, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: fields(sheetContext, setSheetState),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: DialogActionPair(
                cancel: OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(96, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Cancel'.tr),
                ),
                primary: ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setSheetState(() => busy = true);
                          final done = await onSubmit();
                          if (!sheetContext.mounted) return;
                          if (done) {
                            Navigator.of(sheetContext).pop(true);
                          } else {
                            setSheetState(() => busy = false);
                          }
                        },
                  child: Text(primaryLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
