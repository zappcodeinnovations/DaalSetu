import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/l10n/seller_translations.dart';
import 'package:daalsetu/l10n/transporter_translations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SellerTranslations has identical keys and non-empty values across all locales', () {
    final baseKeys = SellerTranslations.en.keys.toSet();
    for (final entry in {
      'hi': SellerTranslations.hi,
      'mr': SellerTranslations.mr,
      'gu': SellerTranslations.gu,
    }.entries) {
      expect(entry.value.keys.toSet(), baseKeys, reason: 'Mismatch in SellerTranslations.${entry.key}');
      for (final value in entry.value.values) {
        expect(value.trim(), isNotEmpty);
      }
    }
  });

  test('TransporterTranslations has identical keys and non-empty values across all locales', () {
    final baseKeys = TransporterTranslations.en.keys.toSet();
    for (final entry in {
      'hi': TransporterTranslations.hi,
      'mr': TransporterTranslations.mr,
      'gu': TransporterTranslations.gu,
    }.entries) {
      expect(entry.value.keys.toSet(), baseKeys, reason: 'Mismatch in TransporterTranslations.${entry.key}');
      for (final value in entry.value.values) {
        expect(value.trim(), isNotEmpty);
      }
    }
  });

  test('AppTranslations merges Buyer, Seller, and Transporter keys for all 4 locales', () {
    final keys = AppTranslations().keys;
    expect(keys.keys, containsAll(['en_US', 'hi_IN', 'mr_IN', 'gu_IN']));
    expect(keys['hi_IN']!['My Offers & Stock'], SellerTranslations.hi['My Offers & Stock']);
    expect(keys['mr_IN']!['Find Loads'], TransporterTranslations.mr['Find Loads']);
    expect(keys['gu_IN']!['Assign Vehicle & Driver'], TransporterTranslations.gu['Assign Vehicle & Driver']);
  });
}
