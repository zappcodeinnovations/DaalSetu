// Guards Admin panel localization.
//
// Every file listed in [kCoveredFiles] must show no hard-coded English text,
// and every key it translates must have a real HI/MR/GU entry. Add a file to
// the list once it is fully translated. Put `// l10n-ignore` on a line that
// shows backend data or a brand name on purpose.
import 'dart:io';

import 'package:daalsetu/l10n/admin_translations.dart';
import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/modules/admin_catalog/repository/drawer_menu_service.dart';
import 'package:flutter_test/flutter_test.dart';

const List<String> kCoveredFiles = [
  'lib/modules/settings/view/settings_page.dart',
  'lib/modules/admin_catalog/view/admin_drawer.dart',
  'lib/modules/admin_notifications/view/admin_notification_view.dart',
];

/// Values that are written the same way in every language.
const Set<String> kSameAsEnglishAllowed = {
  'KYC',
  'GTV',
  'GST',
  'PAN',
  'OK',
  'DaalSetu',
  'kg',
  'MT',
};

const String kIgnoreMarker = '// l10n-ignore';

const List<String> kLocales = ['en_US', 'hi_IN', 'mr_IN', 'gu_IN'];

// A single- or double-quoted Dart string literal (group 1 = quote, 2 = body).
const String _lit = r'''(['"])((?:(?!\1)[^\\]|\\.)*)\1''';
// Not followed by .tr / .trParams (but .trim() is fine to flag).
const String _notTr = r'(?!\s*\.tr(?:Params)?\b)';

final RegExp _textLiteral = RegExp(r'\bText\(\s*' + _lit + _notTr);
final RegExp _namedLiteral = RegExp(
  r'\b(?:label|title|hintText|labelText|helperText|tooltip|message|subtitle|semanticLabel|confirmText|cancelText):\s*' +
      _lit +
      _notTr,
);
final RegExp _trLiteral = RegExp(_lit + r'\s*\.tr(?:Params)?\b');
final RegExp _placeholder = RegExp(r'@\w+');

class _Hit {
  _Hit(this.file, this.line, this.text);
  final String file;
  final int line;
  final String text;
  @override
  String toString() => '$file:$line: $text';
}

String _unescape(String s) => s.replaceAllMapped(
      RegExp(r'\\(.)'),
      (m) => switch (m[1]) { 'n' => '\n', 't' => '\t', _ => m[1]! },
    );

/// True when the literal, without `$var` / `${...}` parts, still has letters.
bool _hasWords(String body) {
  final stripped = body
      .replaceAll(RegExp(r'\$\{[^}]*\}'), '')
      .replaceAll(RegExp(r'\$\w+'), '');
  return RegExp(r'[A-Za-z]').hasMatch(stripped);
}

/// AppSnackbar messages stay English at the call site: AppSnackbar picks
/// error vs success from the English words, then translates (see its tests).
bool _insideSnackbarCall(String content, int pos) {
  final statementStart = content.lastIndexOf(RegExp(r'[;{}]'), pos);
  return content.substring(statementStart + 1, pos).contains('AppSnackbar.');
}

Iterable<_Hit> _scan(
  String path,
  RegExp pattern, {
  bool wordsOnly = false,
  bool skipSnackbar = false,
}) sync* {
  final content = File(path).readAsStringSync();
  final lines = content.split('\n');
  for (final m in pattern.allMatches(content)) {
    final body = m[2]!;
    if (wordsOnly && !_hasWords(body)) continue;
    // The literal ends the match (the trailing lookahead is zero-width).
    final litStart = m.end - body.length - 2;
    final lineNo = '\n'.allMatches(content.substring(0, litStart)).length + 1;
    final line = lines[lineNo - 1];
    final trimmed = line.trimLeft();
    if (line.contains(kIgnoreMarker) || trimmed.startsWith('//')) continue;
    if (skipSnackbar && _insideSnackbarCall(content, litStart)) continue;
    yield _Hit(path, lineNo, _unescape(body));
  }
}

Set<String> _trKeysInCoveredFiles() => {
      for (final f in kCoveredFiles)
        for (final hit in _scan(f, _trLiteral)) hit.text,
    };

void main() {
  final keys = AppTranslations().keys;

  test('covered admin files have no hard-coded English UI text', () {
    final hits = <_Hit>[
      for (final f in kCoveredFiles) ...[
        ..._scan(f, _textLiteral, wordsOnly: true, skipSnackbar: true),
        ..._scan(f, _namedLiteral, wordsOnly: true, skipSnackbar: true),
      ],
    ];
    expect(hits, isEmpty, reason: 'Wrap with .tr / .trParams:\n${hits.join('\n')}');
  });

  test('every .tr key in covered files exists in all four locales', () {
    final missing = <String>[
      for (final key in _trKeysInCoveredFiles())
        for (final locale in kLocales)
          if (!keys[locale]!.containsKey(key)) '$locale: "$key"',
    ];
    expect(missing, isEmpty, reason: 'Missing translations:\n${missing.join('\n')}');
  });

  test('HI/MR/GU values are actually translated', () {
    final copied = <String>[
      for (final key in _trKeysInCoveredFiles())
        for (final locale in ['hi_IN', 'mr_IN', 'gu_IN'])
          if (keys[locale]![key] != null &&
              keys[locale]![key] == keys['en_US']![key] &&
              !kSameAsEnglishAllowed.contains(keys[locale]![key]))
            '$locale: "$key"',
    ];
    expect(copied, isEmpty, reason: 'Still English:\n${copied.join('\n')}');
  });

  test('admin drawer menu titles and section headings are translated', () async {
    final menu = await DrawerMenuService().fetchMenu();
    final titles = <String>{
      'Dashboard',
      'Downloads',
      'Settings',
      'Logout',
      for (final section in menu) ...[
        if (section.sectionTitle.isNotEmpty) section.sectionTitle,
        for (final item in section.items) item.title,
      ],
    };
    final bad = <String>[
      for (final t in titles)
        for (final locale in ['hi_IN', 'mr_IN', 'gu_IN'])
          if (keys[locale]![t] == null || keys[locale]![t] == t) '$locale: "$t"',
    ];
    expect(bad, isEmpty, reason: 'Menu text not translated:\n${bad.join('\n')}');
  });

  test('trParams placeholders match across locales', () {
    final maps = {
      'hi': AdminTranslations.hi,
      'mr': AdminTranslations.mr,
      'gu': AdminTranslations.gu,
    };
    final wrong = <String>[];
    AdminTranslations.en.forEach((key, en) {
      final expected = _placeholder.allMatches(en).map((m) => m[0]).toSet();
      if (expected.isEmpty) return;
      maps.forEach((code, map) {
        final got = _placeholder.allMatches(map[key] ?? '').map((m) => m[0]).toSet();
        if (got.length != expected.length || !got.containsAll(expected)) {
          wrong.add('$code: "$key" has $got, expected $expected');
        }
      });
    });
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });
}
