import 'package:daalsetu/l10n/server_text.dart';
import 'package:get/get.dart';

/// The price unit can never be bigger than the quantity (stock) unit:
/// TON stock -> TON / QUINTAL / KG, QUINTAL stock -> QUINTAL / KG, KG stock -> KG.
/// The server checks the same rule; this only keeps the dropdown to what is allowed and shows previews.
/// 1 TON = 1000 KG, 1 QUINTAL = 100 KG.
class PriceUnitRules {
  PriceUnitRules._();

  static const Map<String, int> unitKg = {'kg': 1, 'qtl': 100, 'ton': 1000};
  static const List<String> _rank = ['ton', 'qtl', 'kg'];
  static const Map<String, String> labels = {'ton': 'TON', 'qtl': 'QUINTAL', 'kg': 'KG'};

  static String normalize(String? unit) {
    final text = (unit ?? '').trim().toLowerCase();
    if (text == 'quintal') return 'qtl';
    if (text == 'tonne') return 'ton';
    return unitKg.containsKey(text) ? text : '';
  }

  /// Price units a quantity unit allows, largest first.
  static List<String> allowed(String? stockUnit) {
    final index = _rank.indexOf(normalize(stockUnit));
    return index < 0 ? List<String>.of(_rank) : _rank.sublist(index);
  }

  static bool isAllowed(String? priceUnit, String? stockUnit) =>
      allowed(stockUnit).contains(normalize(priceUnit));

  /// The unit a price falls back to when its unit stops being allowed: the largest allowed one.
  static String fallback(String? stockUnit) => allowed(stockUnit).first;

  /// price x target unit in KG / original unit in KG.
  static double convert(double price, String from, String to) =>
      price * unitKg[normalize(to)]! / unitKg[normalize(from)]!;

  static String _money(double value) {
    final fixed = value.toStringAsFixed(2);
    return fixed.endsWith('.00') ? fixed.substring(0, fixed.length - 3) : fixed;
  }

  /// "Original: Rs 40000 / TON" followed by "Rs 4000 / QUINTAL" ... for every allowed unit; empty without a price.
  static String preview(String priceText, String? priceUnit, String? stockUnit) {
    final price = double.tryParse(priceText.trim());
    final from = normalize(priceUnit);
    if (price == null || price <= 0 || from.isEmpty) return '';
    final parts = <String>['Original: ₹@price / @unit'.trParams({'price': _money(price), 'unit': trUnits('${labels[from]}')})];
    for (final unit in allowed(stockUnit)) {
      if (unit == from) continue;
      parts.add('₹${_money(convert(price, from, unit))} / ${trUnits('${labels[unit]}')}');
    }
    return parts.join('   •   ');
  }

  /// The price text after its unit changed from [from] to [to]; null when the result has more than two decimals
  /// (the price must then be entered again).
  static String? convertedText(String priceText, String from, String to) {
    final price = double.tryParse(priceText.trim());
    if (price == null || price <= 0) return priceText;
    final converted = convert(price, from, to);
    if ((converted * 100 - (converted * 100).round()).abs() > 1e-6) return null;
    return _money(converted);
  }
}
