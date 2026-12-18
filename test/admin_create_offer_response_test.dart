import 'package:daalsetu/modules/products/view/add_product.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

/// ClickUp 14yjutqjcrp: the Admin's Create Offer always said "Offer could not be created. Please
/// verify all fields." - the server's own reason was dropped - and it failed when the new offer's
/// id came wrapped in "data" / "product".
void main() {
  group('offerErrorText', () {
    test("shows the server's reason from the API client", () {
      expect(
        AddProductScreen.offerErrorText(
          const ApiRequestException('Amount unit: Price unit cannot be bigger than the quantity unit.'),
        ),
        'Amount unit: Price unit cannot be bigger than the quantity unit.',
      );
    });

    test('still reads a raw field error', () {
      expect(
        AddProductScreen.offerErrorText(Exception('{"amount": ["This field is required."]}')),
        'amount: This field is required.',
      );
    });

    test('anything else gets the general message', () {
      expect(
        AddProductScreen.offerErrorText(StateError('boom')),
        'Offer could not be created. Please verify all fields.',
      );
      expect(
        AddProductScreen.offerErrorText(const ApiRequestException('  ')),
        'Offer could not be created. Please verify all fields.',
      );
    });
  });

  group('offerIdFrom', () {
    test('reads the id at the top, under data or under product', () {
      expect(AddProductScreen.offerIdFrom({'id': 5}), 5);
      expect(AddProductScreen.offerIdFrom({'success': true, 'data': {'id': '6'}}), 6);
      expect(AddProductScreen.offerIdFrom({'product': {'id': 7}}), 7);
    });

    test('no id is null', () {
      expect(AddProductScreen.offerIdFrom({}), isNull);
      expect(AddProductScreen.offerIdFrom({'data': 'ok'}), isNull);
      expect(AddProductScreen.offerIdFrom(null), isNull);
    });
  });
}
