import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a comma decimal is read as a decimal (iOS keypads), not as "not a number"', () {
    expect(SellerProductController.parseDecimalInput('12,5'), 12.5);
    expect(SellerProductController.parseDecimalInput(' 30 '), 30);
    expect(SellerProductController.parseDecimalInput('abc'), isNull);
  });

  test('bags are calculated from the quantity and the package weight (comma decimals too)', () {
    final controller = SellerProductController();
    controller.attachCalculationListeners();
    controller.packingWeightController.text = '25,5'; // comma decimal
    controller.setOfferUnit('kg');
    controller.quantityController.text = '1020';
    expect(controller.totalBags.value, '40'); // 1020 / 25.5, a whole number
    expect(controller.bagsError.value, isEmpty);
  });
}
