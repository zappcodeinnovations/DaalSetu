import 'package:daalsetu/modules/products/view/product_detail.dart';
import 'package:flutter_test/flutter_test.dart';

/// ClickUp 14yjutqh50q: the stock badge showed raw "OUT OF STOCK" (from OUT_OF_STOCK) on the
/// product details screen; the lists already show "Out of Stock".
void main() {
  test('server status codes read as clean words', () {
    expect(ProductDetailScreen.statusLabel('OUT_OF_STOCK'), 'Out of Stock');
    expect(ProductDetailScreen.statusLabel('out_of_stock'), 'Out of Stock');
    expect(ProductDetailScreen.statusLabel('available'), 'Available');
    expect(ProductDetailScreen.statusLabel('deal_confirmed'), 'Deal Confirmed');
    expect(ProductDetailScreen.statusLabel(''), '');
  });
}
