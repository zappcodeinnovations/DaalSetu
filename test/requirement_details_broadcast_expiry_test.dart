import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:daalsetu/modules/buyer/offers/controller/buyer_offer_detail_controller.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_offer_details_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockBuyerOfferDetailController extends BuyerOfferDetailController {
  final Map<String, dynamic> mockData;
  MockBuyerOfferDetailController(this.mockData) {
    isLoading.value = false;
    offerDetails.value = mockData;
  }

  @override
  Future<void> fetchDetails(
    int id, {
    bool silent = false,
    bool preferBuyerOffer = false,
    bool preferBuyerRequirement = false,
    int? productId,
    int? interestId,
  }) async {
    isLoading.value = false;
    offerDetails.value = mockData;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Broadcast Expiry Formatting Tests', () {
    test('formats ISO datetime with timezone into web format dd MMM yyyy, hh:mm a', () {
      final dt = DateTime.parse("2026-10-22T13:52:00+05:30").toLocal();
      final formatted = DateFormat('dd MMM yyyy, hh:mm a').format(dt);
      expect(formatted, contains('2026'));
      expect(formatted, contains('Oct'));
      expect(formatted, contains('22'));
    });

    test('formats standard ISO string matching web display exactly', () {
      final dt = DateTime(2026, 10, 22, 13, 52);
      final formatted = DateFormat('dd MMM yyyy, hh:mm a').format(dt);
      expect(formatted, '22 Oct 2026, 01:52 PM');
    });
  });

  group('Buyer Requirement Details Screen Tests', () {
    testWidgets('edit and close sit together below the details; closing asks first, Cancel last', (tester) async {
      Get.put<BuyerOfferDetailController>(MockBuyerOfferDetailController({
        'id': 7, 'title': 'Chana Dal', 'status': 'open', 'required_quantity': '1200.000', 'quantity_unit': 'qtl',
        'target_price': '120.00', 'price_unit': 'qtl',
        'permissions': {'is_buyer': true, 'can_edit': true, 'can_close': true},
      }));
      await tester.pumpWidget(const GetMaterialApp(home: BuyerOfferDetailsView(offerId: 7, preferBuyerRequirement: true)));
      await tester.pump();

      final edit = find.byKey(const Key('requirement-edit'));
      final close = find.byKey(const Key('requirement-close'));
      expect(tester.getTopLeft(edit).dx, lessThan(tester.getTopLeft(close).dx));
      expect(tester.getTopLeft(edit).dy, greaterThan(tester.getBottomLeft(find.byKey(const Key('requirement-slip'))).dy));
      expect(find.text('₹1,44,000.00'), findsOneWidget);
      expect(find.text('Live negotiation & trade terms'), findsNothing);

      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.text('Close this requirement?'), findsOneWidget);
      final confirm = find.widgetWithText(ElevatedButton, 'Close Requirement');
      final cancel = find.widgetWithText(OutlinedButton, 'Cancel');
      expect(tester.getTopLeft(confirm).dx, lessThan(tester.getTopLeft(cancel).dx));
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      Get.reset();
    });

    testWidgets('own expired requirement shows edit without interest warning', (tester) async {
      Get.put<BuyerOfferDetailController>(MockBuyerOfferDetailController({
        'id': 101, 'title': 'My expired requirement', 'status': 'expired',
        'expiry_datetime': '2020-01-01T00:00:00Z',
        'permissions': {'is_buyer': true, 'can_edit': true},
      }));
      await tester.pumpWidget(const GetMaterialApp(home: BuyerOfferDetailsView(
        offerId: 101, preferBuyerRequirement: true,
      )));
      await tester.pump();
      expect(find.text('Requirement Expired'), findsOneWidget);
      expect(find.text('Edit Requirement'), findsOneWidget);
      expect(find.text('Deal has expired. You cannot show interest.'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      Get.reset();
    });
    testWidgets('renders Broadcast Expiry row in Requirement Details view', (tester) async {
      final mockData = {
        'id': 101,
        'rfq_id': 'RFQ-20261022-0050',
        'title': 'Need 50 bags of chana - test',
        'category_name': 'URAD DAL',
        'brand_name': 'Organic Tattva',
        'description': 'Need 50 bags of chana - test',
        'buyer_name': 'Test Buyer',
        'required_quantity': '500.000',
        'quantity_unit': 'qtl',
        'target_price': '500.00',
        'price_unit': 'qtl',
        'required_bag_count': 10000,
        'packing_weight_kg': '5.000',
        'status': 'closed',
        'expiry_datetime': '2026-10-22T13:52:00+05:30',
      };
      Get.put<BuyerOfferDetailController>(MockBuyerOfferDetailController(mockData));

      await tester.pumpWidget(
        const GetMaterialApp(
          home: BuyerOfferDetailsView(
            offerId: 101,
            preferBuyerOffer: false,
            preferBuyerRequirement: true,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text("Requirement Details"), findsOneWidget);
      // The slip: quantity x price = total, then the dates.
      final slip = find.byKey(const Key('requirement-slip'));
      for (final shown in ['URAD DAL, Organic Tattva', '500 QTL', '₹500 / QTL', '₹2,50,000.00', 'Broadcast Expiry']) {
        expect(find.descendant(of: slip, matching: find.text(shown)), findsOneWidget, reason: shown);
      }
      // Nothing to edit or close: no action bar.
      expect(find.byKey(const Key('requirement-close')), findsNothing);

      Get.reset();
    });
  });
}
