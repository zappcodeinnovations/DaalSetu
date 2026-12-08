import 'package:flutter/material.dart';
import '../../../network/api_client.dart';

/// Loading & Delivery default dates of an offer form (same rules as the web form).
///
/// The server sends which date a field copies ({dependent field: source field}, configurable per branch):
/// Delivery From <- Loading From, Delivery To <- Loading To, Deal Expiry <- Loading To (end of that day).
/// A dependent date follows its source while it is still automatic; once the user changes it, it is kept.
/// Clearing it makes it follow again.
class OfferDateDefaults {
  static const Map<String, String> builtIn = {
    'delivery_from': 'loading_from',
    'delivery_to': 'loading_to',
    'deal_expiry_datetime': 'loading_to',
  };

  Map<String, String> mapping = Map.of(builtIn);
  final Map<String, bool> _manual = {};

  /// Loads the server's mapping; keeps the built-in one when the call fails (offline, older server).
  Future<void> load() async {
    try {
      final response = await ApiClient.get(
        endpoint: '/api/offers/date-defaults/',
        requireAuth: true,
        suppressErrorDialog: true,
      );
      final data = response is Map ? response['data'] : null;
      final map = data is Map ? data['mapping'] : null;
      if (map is Map && map.isNotEmpty) {
        mapping = {for (final e in map.entries) '${e.key}': '${e.value}'};
      }
    } catch (_) {}
  }

  /// Where the time picker of a deal expiry starts for [day]: a time already chosen for that day while it is
  /// still ahead, else 11:59 PM - the same end of day that Loading To fills in.
  static TimeOfDay expiryStart(DateTime? current, DateTime day) =>
      _sameDay(current, day) && current!.isAfter(DateTime.now())
          ? TimeOfDay.fromDateTime(current)
          : const TimeOfDay(hour: 23, minute: 59);

  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);

  static bool _sameDay(DateTime? a, DateTime? b) =>
      a != null &&
      b != null &&
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;

  /// Which dependent dates are already set by the user. On an edit, a date equal to its source still follows.
  void initFromValues(Map<String, DateTime?> values, {bool edit = false}) {
    _manual.clear();
    mapping.forEach((target, source) {
      final value = values[target];
      _manual[target] =
          value != null && !(edit && _sameDay(value, values[source]));
    });
  }

  void reset() => _manual.clear();

  /// The user set (or cleared) a dependent date.
  void markUserChange(String target, DateTime? value) =>
      _manual[target] = value != null;

  bool isManual(String target) => _manual[target] == true;

  /// New values for the dependent dates that still follow [source].
  Map<String, DateTime> follow(String source, DateTime? sourceValue) {
    if (sourceValue == null) return const {};
    final day = DateTime(sourceValue.year, sourceValue.month, sourceValue.day);
    return {
      for (final e in mapping.entries)
        if (e.value == source && !isManual(e.key))
          e.key: e.key == 'deal_expiry_datetime' ? endOfDay(day) : day,
    };
  }
}
