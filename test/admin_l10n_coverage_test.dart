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
  'lib/modules/admin_guide/admin_task_guide.dart',
  'lib/modules/settings/view/settings_page.dart',
  'lib/modules/admin_catalog/view/admin_drawer.dart',
  'lib/modules/admin_notifications/view/admin_notification_view.dart',
  // Task 5: dashboard
  'lib/modules/dashboard/view/dashboard_page.dart',
  'lib/modules/dashboard/view/admin_dashboard_sections.dart',
  'lib/modules/dashboard/view/admin_overview_kpis_view.dart',
  'lib/modules/dashboard/view/admin_global_search.dart',
  'lib/modules/dashboard/view/my_branches_sheet.dart',
  'lib/modules/dashboard/view/admin_deals_in_negotiation_view.dart',
  // Task 6: users
  'lib/modules/users/view/user_view.dart',
  'lib/modules/users/view/add_user_screen.dart',
  'lib/modules/users/view/edit_user_screen.dart',
  'lib/modules/users/view/role_management_card.dart',
  'lib/modules/users/view/user_detail_screen.dart',
  'lib/modules/users/view/user_form_parts.dart',
  'lib/modules/users/controller/user_controller.dart',
  'lib/modules/users/controller/add_user_controller.dart',
  // Task 7: generic module screens
  'lib/modules/admin_catalog/view/admin_module_list_screen.dart',
  'lib/modules/admin_catalog/view/admin_record_detail_screen.dart',
  'lib/modules/admin_catalog/view/admin_record_form_screen.dart',
  'lib/widgets/admin_common_widgets.dart',
  'lib/modules/admin_catalog/controller/admin_catalog_controller.dart',
  // Task 8: Offers & deals
  'lib/modules/admin_catalog/view/admin_offers_list_screen.dart',
  'lib/modules/admin_catalog/view/negotiation_page.dart',
  'lib/modules/admin_catalog/view/offer_interests_dialog.dart',
  'lib/modules/admin_catalog/view/approve_deal_dialog.dart',
  'lib/modules/admin_catalog/view/on_behalf_actions.dart',
  'lib/modules/admin_catalog/view/tag_users_sheet.dart',
  'lib/modules/admin_catalog/view/stock_history_dialog.dart',
  'lib/modules/admin_catalog/config/admin_actions.dart',
  'lib/modules/admin_catalog/controller/admin_offers_controller.dart',
  // Task 9: Brokerage bills
  'lib/modules/admin_catalog/view/admin_brokerage_bills_screen.dart',
  // Task 10: Category & complaints
  'lib/modules/admin_catalog/view/admin_category_master_screen.dart',
  'lib/modules/admin_catalog/view/admin_complaints_view.dart',
  'lib/modules/admin_catalog/controller/admin_category_master_controller.dart',
  // Task 11: Roles, permissions, branch, reports
  'lib/modules/admin_catalog/view/admin_roles_screen.dart',
  'lib/modules/admin_catalog/view/admin_sub_admin_permissions_screen.dart',
  'lib/modules/admin_catalog/view/admin_permission_toggle_panel.dart',
  'lib/modules/admin_catalog/view/admin_permissions_matrix_screen.dart',
  'lib/modules/admin_catalog/view/admin_branch_settings_screen.dart',
  'lib/modules/admin_reports/view/admin_branch_reports_view.dart',
  'lib/modules/admin_reports/controller/admin_reports_controller.dart',
  // Task 12: Logistics
  'lib/modules/admin_dc/controller/admin_create_dc_controller.dart',
  'lib/modules/admin_dc/controller/admin_dc_details_controller.dart',
  'lib/modules/admin_dc/controller/admin_dc_list_controller.dart',
  'lib/modules/admin_dc/view/admin_create_dc_view.dart',
  'lib/modules/admin_dc/view/admin_dc_details_view.dart',
  'lib/modules/admin_dc/view/admin_dc_list_view.dart',
  'lib/modules/admin_dc/view/admin_manual_dc_view.dart',
  'lib/modules/admin_catalog/view/transport_bids_sheet.dart',
  'lib/modules/admin_catalog/view/assign_driver_dialog.dart',
  'lib/modules/admin_catalog/view/assign_vehicle_dialog.dart',
  'lib/modules/admin_catalog/view/assign_picker_sheet.dart',
  'lib/modules/admin_dc/widgets/admin_challan_card.dart',
  // Dashboard period filter (shared by every dashboard) and approvals
  'lib/widgets/dashboard_period_bar.dart',
  'lib/utils/dashboard_filter.dart',
  'lib/modules/dashboard/view/admin_dashboard_sections.dart',
  // KYC tab (admin bottom navigation)
  'lib/modules/kyc_users/view/kyc_user_view.dart',
  'lib/modules/kyc_users/view/kyc_review_screen.dart',
  'lib/modules/kyc_users/view/kyc_resubmission_dialog.dart',
  'lib/modules/kyc_users/controller/kyc_user_controller.dart',
  // Shared screens and widgets an admin also opens
  'lib/modules/contracts/controller/contract_controller.dart',
  'lib/modules/contracts/view/contract_details_view.dart',
  'lib/modules/contracts/view/contract_edit_view.dart',
  'lib/modules/contracts/view/contract_view.dart',
  'lib/modules/products/controller/product_controller.dart',
  'lib/modules/products/model/product_filters.dart',
  'lib/modules/products/view/add_product.dart',
  'lib/modules/products/view/edit_product.dart',
  'lib/modules/products/view/product_detail.dart',
  'lib/modules/products/view/product_filter_bar.dart',
  'lib/modules/products/view/product_view.dart',
  'lib/modules/profile/controller/profile_controller.dart',
  'lib/modules/profile/view/profile_page.dart',
  'lib/modules/profile/view/edit_profile_page.dart',
  'lib/modules/analytics/view/my_analytics_screen.dart',
  'lib/modules/Auth/change_password/view/change_password_page.dart',
  'lib/modules/Auth/change_password/controller/change_password_controller.dart',
  'lib/modules/downloads/view/downloads_view.dart',
  'lib/modules/admin_reports/widgets/branch_report_card.dart',
  'lib/modules/admin_notifications/controller/admin_notification_controller.dart',
  'lib/modules/seller/company/controller/seller_company_controller.dart',
  'lib/modules/seller/company/view/add_company_view.dart',
  'lib/modules/seller/company/view/seller_company_view.dart',
  'lib/modules/shared/view/offer_interest_negotiation_chat_view.dart',
  'lib/modules/kyc/view/kyc_document_tile.dart',
  'lib/modules/kyc/model/my_kyc_model.dart',
  'lib/modules/transporter/vehicles/view/create_driver_sheet.dart',
  'lib/modules/dashboard/controller/dashboard_controller.dart',
  'lib/widgets/app_calendar_picker.dart',
  'lib/widgets/app_search_bar.dart',
  'lib/widgets/authenticated_video_player.dart',
  'lib/widgets/category_tree_picker.dart',
  'lib/widgets/challan_filter_bar.dart',
  'lib/widgets/company_filter_bar.dart',
  'lib/widgets/company_type_field.dart',
  'lib/widgets/confirm_actions.dart',
  'lib/widgets/delivery_period_picker.dart',
  'lib/widgets/dispatch_bills_section.dart',
  'lib/widgets/load_more.dart',
  'lib/widgets/offer_card_parts.dart',
  'lib/widgets/offer_media_viewer.dart',
  'lib/widgets/profile_photo_cropper.dart',
  'lib/widgets/realtime_notification_banner_overlay.dart',
  'lib/widgets/rfq_terms.dart',
  'lib/widgets/searchable_selection_sheet.dart',
  'lib/widgets/status_filter_dropdown.dart',
  'lib/widgets/unit_equivalent_chips.dart',
  'lib/utils/challan_filter.dart',
  'lib/utils/company_location.dart',
  'lib/utils/input_validators.dart',
  'lib/utils/tax_id_formatters.dart',
  'lib/utils/price_unit_rules.dart',
  'lib/utils/admin_on_behalf.dart',
  'lib/utils/global_error_handler.dart',
];

/// Values that are written the same way in every language.
const Set<String> kSameAsEnglishAllowed = {
  'KYC',
  'GTV',
  'GST',
  'PAN',
  'OK',
  'GST:',
  'DaalSetu',
  'L1', // category level codes, same as the L1/L2 badge
  'L2',
  'kg',
  'MT',
  'KYC @status', // the status word is translated via trStatus
  // Vehicle brand names and fuel codes are written the same everywhere.
  'Ashok Leyland', 'BharatBenz', 'Eicher', 'Isuzu', 'Mahindra', 'Tata', 'CNG',
};

const String kIgnoreMarker = '// l10n-ignore';

const List<String> kLocales = ['en_US', 'hi_IN', 'mr_IN', 'gu_IN'];

// A single- or double-quoted Dart string literal (group 1 = quote, 2 = body).
const String _lit = r'''(['"])((?:(?!\1)[^\\]|\\.)*)\1''';
// Not followed by .tr / .trParams (but .trim() is fine to flag).
const String _notTr = r'(?!\s*\.tr(?:Params)?\b)';

final RegExp _textLiteral = RegExp(r'\bText\(\s*' + _lit + _notTr);
final RegExp _namedLiteral = RegExp(
  r'\b(?:label|title|hintText|labelText|helperText|tooltip|message|subtitle|semanticLabel|confirmText|cancelText|actionLabel):\s*' +
      _lit +
      _notTr,
);
final RegExp _trLiteral = RegExp(_lit + r'\s*\.tr(?:Params)?\b');

// First positional text argument of a helper (`_infoRow('Status', ...)`,
// `UserFormSection('Documents')`): visible text unless the call is plumbing.
// Group 1 = function name, 2 = quote, 3 = body. Only text starting with a
// capital letter: lowercase literals are keys, codes and field names.
final RegExp _positionalLiteral = RegExp(
  r'''\b(_?[A-Za-z]\w*)\(\s*(['"])([A-Z](?:(?!\2)[^\\]|\\.)*)\2(?!\s*\.tr(?:Params)?\b)''',
);
const Set<String> kNonDisplayCalls = {
  'Text', // checked by _textLiteral
  'replaceFirst', 'replaceAll', 'contains', 'startsWith', 'endsWith', 'split',
  'indexOf', 'writeln', 'write', 'print', 'debugPrint', 'log', 'Exception',
  'FormatException', 'ApiRequestException', 'StateError', 'ArgumentError', 'DateFormat', 'NumberFormat',
  'RegExp', 'Uri', 'parse', 'tryParse', 'Key', 'ValueKey', 'ObjectKey',
  'PageStorageKey', 'GlobalObjectKey', 'setFilter', 'containsKey', 'remove',
  'add', 'toNamed', 'offNamed', 'offAllNamed', 'byKey', 'adminModule',
  'TextCellValue', 'Locale', 'snackbar', 'showError', 'showSuccess', '_showAdminToast', '_toast',
  'showWarning', 'showInfo', 'showNotice', 'showValidation', 'trStatus',
};

/// Helpers that apply .tr themselves: their literal must be a known key.
const Set<String> kTranslatedInsideCalls = {'_MenuGroup'};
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
      // `'${row['x']}'`: the body pattern stops at the inner quote, all code so far.
      .replaceAll(RegExp(r'\$\{[^}]*$'), '')
      .replaceAll(RegExp(r'\$\w+'), '');
  return RegExp(r'[A-Za-z]').hasMatch(stripped);
}

/// AppSnackbar messages stay English at the call site: AppSnackbar picks
/// error vs success from the English words, then translates (see its tests).
/// File text with `/* ... */` blocks blanked (line numbers stay the same).
String _source(String path) => File(path).readAsStringSync().replaceAllMapped(
      RegExp(r'^[ \t]*/\*[\s\S]*?\*/', multiLine: true),
      (m) => '\n' * '\n'.allMatches(m[0]!).length,
    );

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
  final content = _source(path);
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

Iterable<_Hit> _scanPositional(String path, Map<String, Map<String, String>> keys) sync* {
  final content = _source(path);
  final lines = content.split('\n');
  for (final m in _positionalLiteral.allMatches(content)) {
    if (kNonDisplayCalls.contains(m[1])) continue;
    if (kTranslatedInsideCalls.contains(m[1]) &&
        ['hi_IN', 'mr_IN', 'gu_IN'].every((l) => keys[l]![m[3]] != null)) {
      continue;
    }
    final body = m[3]!;
    if (!_hasWords(body)) continue;
    final litStart = m.end - body.length - 2;
    final lineNo = '\n'.allMatches(content.substring(0, litStart)).length + 1;
    final line = lines[lineNo - 1];
    if (line.contains(kIgnoreMarker) || line.trimLeft().startsWith('//')) continue;
    if (_insideSnackbarCall(content, litStart)) continue;
    yield _Hit(path, lineNo, _unescape(body));
  }
}

/// Literals picked by a condition: `Text(busy ? 'Saving' : 'Save')`,
/// `label: ok ? 'Yes' : 'No'`. Looks only at the argument itself (bracket
/// depth 0), so `(busy ? 'Saving' : 'Save').tr` and nested calls are fine.
Iterable<_Hit> _scanConditional(String path) sync* {
  final content = _source(path);
  final lines = content.split('\n');
  final starts = RegExp(
    r'\bText\(|\b(?:label|title|hintText|labelText|helperText|tooltip|subtitle|confirmText|emptyText):',
  );
  final literal = RegExp(_lit);
  for (final start in starts.allMatches(content)) {
    var depth = 0;
    var conditional = false;
    for (var i = start.end; i < content.length; i++) {
      final c = content[i];
      if (c == "'" || c == '"') {
        final m = literal.matchAsPrefix(content, i);
        if (m == null) break;
        final translated = RegExp(r'\s*\.tr(?:Params)?\b').matchAsPrefix(content, m.end) != null;
        final compared = RegExp(r'[=!]=\s*$').hasMatch(content.substring(start.end, i));
        final lineNo = '\n'.allMatches(content.substring(0, i)).length + 1;
        final line = lines[lineNo - 1];
        if (depth == 0 &&
            conditional &&
            !translated &&
            !compared &&
            !m[2]!.startsWith('.tr') && // code between two inner literals
            _hasWords(m[2]!) &&
            !kSameAsEnglishAllowed.contains(m[2]) &&
            !line.contains(kIgnoreMarker) &&
            !line.trimLeft().startsWith('//') &&
            !_insideSnackbarCall(content, i)) {
          yield _Hit(path, lineNo, _unescape(m[2]!));
        }
        i = m.end - 1;
      } else if ('([{'.contains(c)) {
        depth++;
      } else if (')]}'.contains(c)) {
        if (depth-- == 0) break;
      } else if (c == '?' && depth == 0) {
        conditional = true;
      } else if ((c == ',' || c == ';') && depth == 0) {
        break;
      }
    }
  }
}

Set<String> _trKeysInCoveredFiles() => {
      for (final f in kCoveredFiles)
        for (final hit in _scan(f, _trLiteral, wordsOnly: true)) hit.text,
    };

void main() {
  final keys = AppTranslations().keys;

  test('covered admin files have no hard-coded English UI text', () {
    final hits = <_Hit>[
      for (final f in kCoveredFiles) ...[
        ..._scan(f, _textLiteral, wordsOnly: true, skipSnackbar: true),
        ..._scan(f, _namedLiteral, wordsOnly: true, skipSnackbar: true),
        ..._scanPositional(f, keys),
        ..._scanConditional(f),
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

  test('AppSnackbar messages in covered files are translatable keys', () {
    final bad = <String>[];
    for (final f in kCoveredFiles) {
      final content = File(f).readAsStringSync();
      for (final call in RegExp(r'AppSnackbar\.(\w+)\(').allMatches(content)) {
        final end = content.indexOf(';', call.end);
        final args = content.substring(call.end, end < 0 ? content.length : end);
        final lineNo = '\n'.allMatches(content.substring(0, call.start)).length + 1;
        if (content.split('\n')[lineNo - 1].contains(kIgnoreMarker)) continue;
        var first = true;
        // Own literal pattern: the leading group shifts the quote to group 2.
        final lit = RegExp(r'''(title:\s*)?(['"])((?:(?!\2)[^\\]|\\.)*)\2''');
        for (final m in lit.allMatches(args)) {
          // Only direct arguments: skip map keys (`r['message']`) and helper
          // arguments (`.replaceFirst('Exception: ', '')`).
          final before = args.substring(0, m.start);
          final depth = RegExp(r'[(\[{]').allMatches(before).length -
              RegExp(r'[)\]}]').allMatches(before).length;
          if (depth > 0) continue;
          // snackbar(title, message): the title only picks the colour.
          final isTitle = m[1] != null || (call[1] == 'snackbar' && first);
          first = false;
          final body = _unescape(m[3]!);
          if (isTitle || !_hasWords(body)) continue;
          if (body.contains(r'$')) {
            bad.add('$f:$lineNo: use @placeholders + params: "$body"');
            continue;
          }
          for (final locale in ['hi_IN', 'mr_IN', 'gu_IN']) {
            final v = keys[locale]![body];
            if (v == null || v == body) bad.add('$f:$lineNo: $locale "$body"');
          }
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('admin module config titles, field labels and option labels are translated', () {
    // These screens show config text through variables (field.label.tr,
    // config.title.tr), so the literals live here, not in the screens.
    final src = File('lib/modules/admin_catalog/config/admin_module_config.dart').readAsStringSync();
    final labels = <String>{
      for (final m in RegExp(r"\b(?:title|createLabel):\s*'([^']+)'").allMatches(src)) m[1]!,
      for (final m in RegExp(r"\bAdmin(?:Field|DetailField)\w*\(\s*'[^']*',\s*'([^']+)'").allMatches(src)) m[1]!,
      for (final block in RegExp(r'optionLabels:\s*(?:const\s*)?\{([^}]*)\}').allMatches(src))
        for (final m in RegExp(r"'[^']*'\s*:\s*'([^']+)'").allMatches(block[1]!)) m[1]!,
      // Dialog texts shown by adminConfirmAndRun (title.tr, message.tr, ...).
      for (final m in RegExp(r'''\b(?:confirmMessage|noteLabel|confirmText):\s*(?:'([^'$]+)'|"([^"$]+)")''').allMatches(src))
        (m[1] ?? m[2])!,
    }..removeWhere((l) => !RegExp(r'[A-Za-z]').hasMatch(l) || kSameAsEnglishAllowed.contains(l));
    final bad = <String>[
      for (final l in labels)
        for (final locale in ['hi_IN', 'mr_IN', 'gu_IN'])
          if (keys[locale]![l] == null || (keys[locale]![l] == l && !kSameAsEnglishAllowed.contains(l)))
            '$locale: "$l"',
    ];
    expect(labels.length, greaterThan(100), reason: 'config scan found too few labels');
    expect(bad, isEmpty, reason: 'Config text not translated:\n${bad.join('\n')}');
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

  test('each admin translation uses only its own script', () {
    final devanagari = RegExp(r'[\u0900-\u097F]');
    final gujarati = RegExp(r'[\u0A80-\u0AFF]');
    final mixed = <String>[
      for (final e in AdminTranslations.hi.entries)
        if (gujarati.hasMatch(e.value)) 'hi: "${e.key}" -> ${e.value}',
      for (final e in AdminTranslations.mr.entries)
        if (gujarati.hasMatch(e.value)) 'mr: "${e.key}" -> ${e.value}',
      for (final e in AdminTranslations.gu.entries)
        if (devanagari.hasMatch(e.value)) 'gu: "${e.key}" -> ${e.value}',
    ];
    expect(mixed, isEmpty, reason: 'Mixed scripts:\n${mixed.join('\n')}');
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

  test('no letter is written in two broken pieces', () {
    // A vowel letter followed by a vowel sign shows a dotted circle on the phone: Marathi "Admin" needs U+0972.
    final broken = RegExp(r'[\u0904-\u0914\u0972-\u0977\u0A85-\u0A94][\u200C\u200D]?[\u093E-\u094D\u0ABE-\u0ACD]');
    final bad = <String>[
      for (final locale in AppTranslations().keys.entries)
        for (final e in locale.value.entries)
          if (broken.hasMatch(e.value)) '${locale.key}: ${e.key} -> ${e.value}',
    ];
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
