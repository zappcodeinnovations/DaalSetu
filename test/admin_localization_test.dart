import 'package:flutter_test/flutter_test.dart';
import 'package:daalsetu/l10n/admin_translations.dart';
import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/l10n/buyer_translations.dart';

void main() {
  test('AdminTranslations has matching non-empty keys across EN, HI, MR, GU', () {
    final enKeys = AdminTranslations.en.keys.toSet();
    expect(enKeys, isNotEmpty);

    for (final entry in {
      'hi': AdminTranslations.hi,
      'mr': AdminTranslations.mr,
      'gu': AdminTranslations.gu,
    }.entries) {
      expect(
        entry.value.keys.toSet(),
        equals(enKeys),
        reason: 'Key mismatch in AdminTranslations.${entry.key}',
      );
      for (final kv in entry.value.entries) {
        expect(
          kv.value.trim(),
          isNotEmpty,
          reason: 'Empty translation in AdminTranslations.${entry.key} for "${kv.key}"',
        );
      }
    }
  });

  test('AdminTranslations does not overwrite any BuyerTranslations key', () {
    final buyerKeys = BuyerTranslations.en.keys.toSet();
    final adminKeys = AdminTranslations.en.keys.toSet();
    final collisions = buyerKeys.intersection(adminKeys);
    expect(
      collisions,
      isEmpty,
      reason: 'Conflicting keys between Buyer and Admin translations: $collisions',
    );
  });

  test('AppTranslations merges both Buyer and Admin keys for all locales', () {
    final allKeys = AppTranslations().keys;
    for (final localeKey in ['en_US', 'hi_IN', 'mr_IN', 'gu_IN']) {
      final map = allKeys[localeKey]!;
      expect(map.containsKey('Admin Dashboard'), isTrue);
      expect(map.containsKey('Dashboard'), isTrue);
    }
  });
}
