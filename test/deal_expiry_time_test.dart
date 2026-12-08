import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:daalsetu/modules/seller/products/offer_date_defaults.dart';
import 'package:daalsetu/modules/seller/products/view/add_product_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// A deal expiry picked by hand starts at 11:59 PM, the same as the one filled in from Loading To.
class _Offline extends SellerProductController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'seller'}));
  tearDown(Get.reset);

  test('the time picker starts at 11:59 PM of the chosen day, today included', () {
    final day = DateTime(2026, 12, 20);
    expect(OfferDateDefaults.expiryStart(null, day), const TimeOfDay(hour: 23, minute: 59));
    expect(OfferDateDefaults.expiryStart(DateTime(2026, 12, 18, 10, 30), day), const TimeOfDay(hour: 23, minute: 59));
    final today = DateTime.now();
    expect(OfferDateDefaults.expiryStart(null, today), const TimeOfDay(hour: 23, minute: 59));
  });

  test('a time already chosen for that day is kept while it is still ahead', () {
    final ahead = DateTime.now().add(const Duration(days: 5));
    final chosen = DateTime(ahead.year, ahead.month, ahead.day, 14, 15);
    expect(OfferDateDefaults.expiryStart(chosen, ahead), const TimeOfDay(hour: 14, minute: 15));
    final past = DateTime(2020, 1, 1, 9);
    expect(OfferDateDefaults.expiryStart(past, past), const TimeOfDay(hour: 23, minute: 59));
  });

  testWidgets('Create Offer: picking the date and keeping the offered time gives 11:59 PM', (tester) async {
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = Get.put<SellerProductController>(_Offline());
    await tester.pumpWidget(const GetMaterialApp(home: AddProductView()));
    await tester.pump();

    await tester.tap(find.text('Deal Expiry (date & time) *'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK')); // the date
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK')); // the time
    await tester.pumpAndSettle();

    final expiry = controller.dealExpiry.value!;
    expect([expiry.hour, expiry.minute], [23, 59]);
  });
}
