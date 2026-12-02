import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// Create Offer: Total Bags = Total Quantity (kg) / Package Weight (kg), calculated and never typed; a
/// quantity that is not a whole number of bags is an error, never rounded.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Total Bags', () {
    late SellerProductController controller;

    setUp(() {
      controller = SellerProductController();
      controller.attachCalculationListeners();
    });

    test('10 Ton at 50 kg is 200 bags (the spec example), whatever the unit it is typed in', () {
      controller.packingWeightController.text = '50';
      controller.setQuantityUnit('ton');
      controller.quantityController.text = '10';
      expect(controller.totalBags.value, '200');

      controller.setQuantityUnit('kg'); // the same goods: 10,000 kg
      expect(controller.quantityController.text, '10000');
      expect(controller.totalBags.value, '200');

      controller.setQuantityUnit('qtl'); // 100 quintal
      expect(controller.quantityController.text, '100');
      expect(controller.totalBags.value, '200');
    });

    test('changing the package weight recalculates the bags; the quantity is not touched', () {
      controller.setQuantityUnit('qtl');
      controller.quantityController.text = '100'; // 10,000 kg
      controller.packingWeightController.text = '50';
      expect(controller.totalBags.value, '200');
      controller.packingWeightController.text = '25';
      expect(controller.totalBags.value, '400');
      expect(controller.quantityController.text, '100');
    });

    test('a partial bag is an error with the nearest valid quantities - not rounded up', () {
      controller.setQuantityUnit('kg');
      controller.packingWeightController.text = '50';
      controller.quantityController.text = '10030'; // 200.6 bags
      expect(controller.totalBags.value, isEmpty);
      expect(controller.bagsError.value, contains('not a whole number'));
      expect(controller.bagsError.value, contains('200.6 bags'));
      expect(controller.bagsError.value, contains('10,000 Kg (200 bags)'));
      expect(controller.bagsError.value, contains('10,050 Kg (201 bags)'));

      controller.quantityController.text = '10050';
      expect(controller.bagsError.value, isEmpty);
      expect(controller.totalBags.value, '201');
    });

    test('less than one bag only suggests one bag', () {
      final message = SellerProductController.bagsProblem(quantity: 20, unit: 'kg', packingKg: 50);
      expect(message, contains('Use 50 Kg (1 bags)'));
      expect(message, isNot(contains(' or ')));
    });

    test('nothing to calculate without a quantity and a package weight', () {
      controller.packingWeightController.text = '50';
      controller.quantityController.text = '';
      expect(controller.totalBags.value, isEmpty);
      expect(controller.bagsError.value, isEmpty);
    });
  });
}
