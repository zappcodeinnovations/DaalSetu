import 'package:get/get.dart';
import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

/// Rupee amount with Indian grouping: "43637.967" -> "₹43,637.97", "4950.00000" -> "₹4,950.00".
/// Empty values read "-" and anything unparsable is shown as-is.
String formatInr(dynamic value) {
  if (value == null || value.toString().trim().isEmpty) return '-';
  final parsed = num.tryParse(value.toString().replaceAll(',', '').trim());
  return parsed == null ? value.toString() : _inr.format(parsed);
}

/// Short chart-axis label: 850 -> "850", 2500 -> "2.5k", 45000 -> "45k", 250000 -> "2.5L".
String compactInr(num value) {
  if (value >= 100000) return '${(value / 100000).toStringAsFixed(1)}${'L'.tr}';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(value < 10000 ? 1 : 0)}${'k'.tr}';
  return value.toStringAsFixed(0);
}

/// The unit a price is quoted in, as people say it: qtl -> "Quintal", kg -> "KG", ton -> "Ton".
String priceUnitLabel(String? unit) {
  switch ((unit ?? '').trim().toLowerCase()) {
    case 'qtl':
    case 'quintal':
      return 'Quintal'.tr;
    case 'kg':
      return 'KG'.tr;
    case 'ton':
    case 'tonne':
      return 'Ton'.tr;
    default:
      return (unit ?? '').trim().toUpperCase();
  }
}

/// "₹1,200.00 / Quintal" (no unit part when the unit is unknown).
String formatPricePerUnit(dynamic amount, String? unit) {
  final label = priceUnitLabel(unit);
  return label.isEmpty ? formatInr(amount) : '${formatInr(amount)} / $label';
}
