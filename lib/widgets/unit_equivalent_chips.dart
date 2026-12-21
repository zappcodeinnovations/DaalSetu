import 'package:daalsetu/l10n/server_text.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../modules/seller/products/controller/seller_product_controller.dart';

/// The typed rate / quantity in the other units, under its field; tapping one switches to that unit with the
/// converted number (MoM point 7: units are independent). Used by Create Offer and Post Requirement.
class UnitEquivalentChips extends StatelessWidget {
  const UnitEquivalentChips({
    super.key,
    required this.text,
    required this.unit,
    required this.rate,
    required this.onUnit,
    required this.allow,
    this.units = const ['qtl', 'ton', 'kg'],
  });

  final TextEditingController text;

  /// Read on every rebuild: the unit changes together with the number.
  final String Function() unit;

  /// A price per unit (converts the other way round from a quantity).
  final bool rate;
  final ValueChanged<String> onUnit;

  /// Whether the converted number can be put in the field.
  final bool Function(double value) allow;

  /// The units offered (a price unit can never be bigger than the quantity unit).
  final List<String> units;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: text,
      builder: (context, _) {
        final value = SellerProductController.parseDecimalInput(text.text);
        if (value == null || value <= 0) return const SizedBox.shrink();
        final current = unit();
        const kg = SellerProductController.unitKg;
        final number = NumberFormat.decimalPattern('en_IN');
        double converted(String other) => rate ? value * kg[other]! / kg[current]! : value * kg[current]! / kg[other]!;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (rate)
                Chip(
                  key: const Key('rate-unit-original'),
                  visualDensity: VisualDensity.compact,
                  label: Text('Original: ₹@price / @unit'.trParams({'price': number.format(value), 'unit': trUnits(current.toUpperCase())})),
                ),
              for (final other in units)
                if (other != current && allow(converted(other)))
                  ActionChip(
                    key: Key('${rate ? 'rate' : 'qty'}-unit-$other'),
                    visualDensity: VisualDensity.compact,
                    label: Text(rate
                        ? '= \u20B9${number.format(converted(other))} / ${trUnits(other.toUpperCase())}' // l10n-ignore: unit code
                        : '= ${number.format(converted(other))} ${trUnits(other.toUpperCase())}'),
                    onPressed: () => onUnit(other),
                  ),
            ],
          ),
        );
      },
    );
  }
}
