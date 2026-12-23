import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../utils/app_preferences.dart';
import 'admin_translations.dart';
import 'buyer_translations.dart';
import 'seller_translations.dart';
import 'transporter_translations.dart';

class AppLanguageOption {
  const AppLanguageOption({
    required this.code,
    required this.locale,
    required this.name,
    required this.nativeName,
  });

  final String code;
  final Locale locale;
  final String name;
  final String nativeName;
}

class AppTranslations extends Translations {
  static const Locale fallbackLocale = Locale('en', 'US');

  static const List<AppLanguageOption> supportedLanguages = [
    AppLanguageOption(
      code: 'en',
      locale: Locale('en', 'US'),
      name: 'English',
      nativeName: 'English',
    ),
    AppLanguageOption(
      code: 'hi',
      locale: Locale('hi', 'IN'),
      name: 'Hindi',
      nativeName: 'हिन्दी',
    ),
    AppLanguageOption(
      code: 'mr',
      locale: Locale('mr', 'IN'),
      name: 'Marathi',
      nativeName: 'मराठी',
    ),
    AppLanguageOption(
      code: 'gu',
      locale: Locale('gu', 'IN'),
      name: 'Gujarati',
      nativeName: 'ગુજરાતી',
    ),
  ];

  static AppLanguageOption optionForCode(String code) {
    final normalized = code.trim().toLowerCase();
    return supportedLanguages.firstWhere(
      (lang) => lang.code == normalized,
      orElse: () => supportedLanguages.first,
    );
  }

  static Locale localeForCode(String code) => optionForCode(code).locale;

  static String currentCode() {
    final code = Get.locale?.languageCode.toLowerCase() ?? 'en';
    return optionForCode(code).code;
  }

  /// Converts ASCII digits `0-9` to Devanagari (`०-९`) for Hindi/Marathi
  /// or Gujarati (`૦-૯`) for Gujarati; returns [input] unchanged for English.
  static String localizeDigits(String input) {
    final code = currentCode();
    if (code == 'en') return input;
    const devanagari = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    const gujarati = ['૦', '૧', '૨', '૩', '૪', '૫', '૬', '૭', '૮', '૯'];
    final digits = code == 'gu' ? gujarati : devanagari;
    final buf = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 48 && rune <= 57) {
        buf.write(digits[rune - 48]);
      } else {
        buf.writeCharCode(rune);
      }
    }
    return buf.toString();
  }

  static Future<void> setLanguage(String code) async {
    final option = optionForCode(code);
    await AppPreferences.setLanguageCode(option.code);
    await Get.updateLocale(option.locale);
  }

  /// Later maps win: Buyer and Admin wording stays as approved when a Seller / Transporter key repeats it.
  @override
  Map<String, Map<String, String>> get keys => {
        'en_US': {
          ...SellerTranslations.en,
          ...TransporterTranslations.en,
          ...BuyerTranslations.en,
          ...AdminTranslations.en,
        },
        'hi_IN': {
          ...SellerTranslations.hi,
          ...TransporterTranslations.hi,
          ...BuyerTranslations.hi,
          ...AdminTranslations.hi,
        },
        'mr_IN': {
          ...SellerTranslations.mr,
          ...TransporterTranslations.mr,
          ...BuyerTranslations.mr,
          ...AdminTranslations.mr,
        },
        'gu_IN': {
          ...SellerTranslations.gu,
          ...TransporterTranslations.gu,
          ...BuyerTranslations.gu,
          ...AdminTranslations.gu,
        },
      };
}
