import 'package:daalsetu/modules/seller/products/offer_date_defaults.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OfferDateDefaults', () {
    final dec5 = DateTime(2026, 12, 5);
    final dec10 = DateTime(2026, 12, 10);

    test('delivery and expiry follow the loading dates; expiry ends at 11:59:59 PM', () {
      final d = OfferDateDefaults();
      expect(d.follow('loading_from', dec5), {'delivery_from': dec5});
      final fromLoadingTo = d.follow('loading_to', dec10);
      expect(fromLoadingTo['delivery_to'], dec10);
      expect(fromLoadingTo['deal_expiry_datetime'], DateTime(2026, 12, 10, 23, 59, 59));
    });

    test('a date the user changed is kept when the loading date changes again', () {
      final d = OfferDateDefaults();
      d.markUserChange('delivery_to', DateTime(2026, 12, 12));
      d.markUserChange('deal_expiry_datetime', DateTime(2026, 12, 8, 18));
      expect(d.follow('loading_to', DateTime(2026, 12, 11)), isEmpty);
      // Clearing it lets it follow again.
      d.markUserChange('delivery_to', null);
      expect(d.follow('loading_to', DateTime(2026, 12, 11)).keys, ['delivery_to']);
    });

    test('on an edit, dates equal to their loading dates still follow', () {
      final d = OfferDateDefaults()
        ..initFromValues({
          'loading_from': dec5,
          'loading_to': dec10,
          'delivery_from': dec5,
          'delivery_to': DateTime(2026, 12, 12),
          'deal_expiry_datetime': DateTime(2026, 12, 10, 23, 59, 59),
        }, edit: true);
      expect(d.isManual('delivery_from'), isFalse);
      expect(d.isManual('delivery_to'), isTrue);
      expect(d.isManual('deal_expiry_datetime'), isFalse);
    });
  });
}
