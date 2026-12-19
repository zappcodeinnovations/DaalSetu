import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/l10n/status_labels.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  setUpAll(() => Get.addTranslations(AppTranslations().keys));
  tearDown(() => Get.locale = AppTranslations.fallbackLocale);

  test('backend code in any case maps to the Hindi word', () {
    Get.locale = const Locale('hi', 'IN');
    expect(trStatus('PENDING'), 'लंबित'); // shared Buyer key keeps the Buyer word
    expect(trStatus('suspended'), 'सस्पेंड');
  });

  test('underscore and dash codes map too', () {
    Get.locale = const Locale('mr', 'IN');
    expect(trStatus('in_transit'), 'वाहतुकीत');
    expect(trStatus('in-transit'), 'वाहतुकीत');
  });

  test('English shows a readable word', () {
    Get.locale = const Locale('en', 'US');
    expect(trStatus('approved'), 'Approved');
    expect(trStatus('in_transit'), 'In Transit');
  });

  test('unknown or empty codes are shown unchanged', () {
    Get.locale = const Locale('gu', 'IN');
    expect(trStatus('weird_code'), 'weird_code');
    expect(trStatus(null), '');
    expect(trStatus('  '), '  ');
  });

  test('every known status has HI/MR/GU text', () {
    final keys = AppTranslations().keys;
    for (final label in kStatusLabels.values) {
      for (final locale in ['hi_IN', 'mr_IN', 'gu_IN']) {
        final v = keys[locale]![label];
        expect(v != null && v != label, isTrue, reason: '$locale "$label"');
      }
    }
  });
}
