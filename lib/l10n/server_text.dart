import 'package:get/get.dart';

// The server writes statuses, units, dates and notifications in English. These helpers translate them where they are
// shown; the raw value stays as it is for comparisons, colours and API calls. Anything unknown is shown as sent.

const _shortMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
final _monthWord = RegExp('\\b(${_shortMonths.join('|')})\\b');

/// A month beside a number only, so a name such as "May Traders" stays.
final _monthInDate = RegExp('(?<=\\d[ -])(${_shortMonths.join('|')})\\b|\\b(${_shortMonths.join('|')})(?= \\d)');
const _units = 'qtl|quintals?|kg|tonnes?|tons?';
final _unitWord = RegExp('(?<![A-Za-z])($_units)\\b', caseSensitive: false);
final _unitAfterNumber = RegExp('(?<=\\d ?|/ ?)($_units)\\b', caseSensitive: false);
final _amountWord = RegExp(r'(?<=\d )(Cr|L)\b');
final _duration = RegExp(r'\b(\d+) ?(days?|hours?|hrs?|minutes?|mins?)\b', caseSensitive: false);

bool get _english => Get.locale == null || Get.locale!.languageCode == 'en';

Map<String, String> _index = const {};
String _indexLocale = '';

String _norm(String text) => text.trim().toLowerCase().replaceAll(RegExp(r'[_\s]+'), ' ').replaceFirst(RegExp(r'\.$'), '');

/// The current language's words by lowercase English key: "OUT_OF_STOCK" finds "Out of Stock".
Map<String, String> get _words {
  final locale = '${Get.locale}';
  if (locale != _indexLocale || _index.isEmpty) {
    final map = Get.translations[locale] ?? Get.translations[Get.locale!.languageCode] ?? const <String, String>{};
    final index = <String, String>{};
    map.forEach((key, value) => index.putIfAbsent(_norm(key), () => value));
    _index = index;
    _indexLocale = locale;
  }
  return _index;
}

/// A label, status, type or role from the server, however it is written ("buyer_confirmed", "ACTIVE", "Out Of Stock").
/// Never use it for what a user typed (names, companies, products).
String trServer(String text) {
  if (_english || text.trim().isEmpty) return text;
  final exact = text.tr;
  return exact != text ? exact : _words[_norm(text)] ?? text;
}

/// A date the server or DateFormat wrote with an English month: "15 Dec" -> "15 दिस".
String trMonths(String text) => text.replaceAllMapped(_monthWord, (m) => m[1]!.tr);

String _unit(String unit) => switch (unit.toLowerCase()) {
      'kg' => 'KG'.tr,
      'ton' || 'tons' || 'tonne' || 'tonnes' => 'Ton'.tr,
      _ => 'Quintal'.tr,
    };

/// A quantity with its unit code, or the unit alone: "1000.000 QTL" -> "1000.000 क्विंटल". English keeps the text as sent.
String trUnits(String text) => _english ? text : text.replaceAllMapped(_unitWord, (m) => _unit(m[1]!));

/// Units, months, "2.50 L" / "1.20 Cr" and "3 days" beside a number, in a text that may also hold a name.
String trMeasure(String text) {
  if (_english) return text;
  return text
      .replaceAllMapped(_unitAfterNumber, (m) => _unit(m[1]!))
      .replaceAllMapped(_monthInDate, (m) => m[0]!.tr)
      .replaceAllMapped(_amountWord, (m) => m[0]!.tr)
      .replaceAllMapped(_duration, (m) {
    final one = m[1] == '1';
    final key = switch (m[2]![0].toLowerCase()) {
      'd' => one ? '@count day' : '@count days',
      'h' => one ? '@count hour' : '@count hours',
      _ => one ? '@count minute' : '@count minutes',
    };
    return key.trParams({'count': m[1]!});
  });
}

/// A value of a generic record: a known word ("diesel", "National Permit"), else its units and dates.
String trValue(String text) {
  final word = trServer(text);
  return word != text ? word : trMeasure(text);
}

/// "5 minutes ago", "2h ago", "1 hour, 5 minutes ago" (the largest part is kept), "Just now".
String trTimeAgo(String text) {
  if (_english) return text;
  final m = RegExp(r'^(\d+)\s*(mo|[smhdwy])[a-z]*\b.*\bago$', caseSensitive: false).firstMatch(text.trim());
  if (m == null) return trValue(text);
  final unit = switch (m[2]!.toLowerCase()) {
    'h' => 'hour',
    'd' => 'day',
    'w' => 'week',
    'mo' => 'month',
    'y' => 'year',
    's' => 'second',
    _ => 'minute',
  };
  return '@count $unit${m[1] == '1' ? '' : 's'} ago'.trParams({'count': m[1]!});
}

/// Server sentences with a name, number or id inside: the pattern, and the key with its placeholders in group order.
final _sentences = <(RegExp, String, List<String>)>[
  (RegExp(r'^New product added: (.+)$'), 'New product added: @name', ['name']),
  (RegExp(r'^Seller accepted your offer for (.+?)\.?$'), 'Seller accepted your offer for @name.', ['name']),
  (RegExp(r'^Buyer accepted seller response for deal #(\d+)\.?$'), 'Buyer accepted seller response for deal #@id', ['id']),
  (RegExp(r'^Deal #(\d+) has been confirmed successfully\.?$'), 'Deal #@id has been confirmed successfully', ['id']),
  (RegExp(r'^Deal #(\d+) created\.?$'), 'Deal #@id created', ['id']),
  (RegExp(r'^Deal Confirmed by (.+?) Contract ID: (\S+?)\.?$'), 'Deal Confirmed by @name Contract ID: @id', ['name', 'id']),
  (RegExp(r'^Consignment Ready marked for contract (\S+?)\.?$'), 'Consignment Ready marked for contract @id.', ['id']),
  (RegExp(r'^Branch request for (\S+) was (approved|rejected) by (.+?)\.?$'), 'Branch request for @id: @status by @name.', ['id', 'status', 'name']),
  (
    RegExp(r"^Seller '(.+?)' submitted a quotation for '(.+?)'\. Price: (\S+?)\. Quantity: (.+?)\.?$"),
    "Seller '@name' submitted a quotation for '@product'. Price: @rate. Quantity: @quantity.",
    ['name', 'product', 'rate', 'quantity'],
  ),
  (RegExp(r'^User (\S+) deleted successfully\.?$'), 'User @id deleted successfully.', ['id']),
];

/// A whole sentence from the server: a notification text, a success or an error message.
String trMessage(String text) {
  if (_english) return text;
  final whole = trServer(text);
  if (whole != text) return whole;
  for (final (pattern, key, names) in _sentences) {
    final m = pattern.firstMatch(text.trim());
    if (m == null) continue;
    return key.trParams({
      for (final (i, name) in names.indexed)
        name: switch (name) { 'status' => trServer(m[i + 1]!), 'rate' || 'quantity' => trMeasure(m[i + 1]!), _ => m[i + 1]! },
    });
  }
  return text;
}

/// An activity line from the server, "Tur • Buyer: Ram • Seller: Shyam": only the labels are translated, never the names.
String trActivityDetail(String text) => text
    .split('•')
    .map((part) => part.replaceFirstMapped(RegExp(r'^(\s*)(Buyer|Seller|Transporter)(?=\s*:)'), (m) => '${m[1]}${m[2]!.tr}'))
    .join('•');
