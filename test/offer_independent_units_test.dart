import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// MoM point 7: rate unit and quantity unit are chosen independently.
void main() {
  test('10 TON at Rs 40,000 / TON shown in quintal: 100 QTL, Rs 4,000 per QTL, Rs 4,00,000 total', () {
    final controller = SellerProductController();
    controller.amountUnit.value = 'ton';
    controller.quantityUnit.value = 'ton';
    controller.amountController.text = '40000';
    controller.quantityController.text = '10';

    controller.setQuantityUnit('qtl');
    expect(controller.quantityController.text, '100'); // same goods in quintal
    expect(controller.amountController.text, '40000'); // the rate keeps its own unit
    expect(controller.amountUnit.value, 'ton');

    final summary = SellerProductController.priceSummary(
      rateText: controller.amountController.text,
      rateUnit: controller.amountUnit.value,
      quantityText: controller.quantityController.text,
      quantityUnit: controller.quantityUnit.value,
    );
    expect(summary, contains('Equivalent: ₹4,000 per QTL'));
    expect(summary, contains('Total: ₹4,00,000'));
  });

  test('changing the rate unit converts the rate; same units show only the total', () {
    final controller = SellerProductController();
    controller.amountUnit.value = 'qtl';
    controller.amountController.text = '4000';
    controller.setRateUnit('ton');
    expect(controller.amountController.text, '40000');
    expect(
      SellerProductController.priceSummary(rateText: '40000', rateUnit: 'ton', quantityText: '10', quantityUnit: 'ton'),
      'Total: ₹4,00,000',
    );
  });
}
