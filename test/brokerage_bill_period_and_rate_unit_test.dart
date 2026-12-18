import 'package:daalsetu/modules/admin_catalog/view/admin_brokerage_bills_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ClickUp 14yjutqj8hu: Period showed "— — —" for a bill with no period, and the dates were lost.
  group('billingPeriodText', () {
    test('both dates show as a range', () {
      expect(billingPeriodText('2026-12-14', '2026-12-20'), '14/12/2026 - 20/12/2026');
    });

    test('no period is a single dash', () {
      expect(billingPeriodText(null, null), '-');
      expect(billingPeriodText('', ' '), '-');
      expect(billingPeriodText('null', null), '-');
    });

    test('only one date shows that date', () {
      expect(billingPeriodText('2026-12-14', null), '14/12/2026');
      expect(billingPeriodText(null, '2026-12-20'), '20/12/2026');
    });
  });

  // ClickUp 14yjutqj8hr: the Line brokerage rate box did not say whether the number is % or Rupees.
  group('brokerageRateUnit', () {
    test('a percentage commission is %', () {
      expect(brokerageRateUnit('percentage'), '%');
      expect(brokerageRateUnit('PERCENT'), '%');
    });

    test('a per quantity commission is Rupees per the line unit', () {
      expect(brokerageRateUnit('per_quantity'), '₹ / QTL');
      expect(brokerageRateUnit('per_quantity', unit: 'ton'), '₹ / TON');
    });

    test('a per bag commission is Rupees per bag', () {
      expect(brokerageRateUnit('per_bag'), '₹ / bag');
    });

    test('a fixed commission is Rupees', () {
      expect(brokerageRateUnit('fixed'), '₹');
      expect(brokerageRateUnit('flat'), '₹');
    });

    test('an unknown or empty type shows no unit', () {
      expect(brokerageRateUnit(''), '');
      expect(brokerageRateUnit('something_else'), '');
    });
  });
}
