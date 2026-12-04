import 'package:daalsetu/modules/admin_catalog/config/admin_actions.dart';
import 'package:daalsetu/modules/seller/rfq/controller/seller_rfq_controller.dart';
import 'package:daalsetu/modules/seller/rfq/model/seller_rfq_model.dart';
import 'package:daalsetu/modules/seller/rfq/view/seller_rfq_detail_view.dart';
import 'package:daalsetu/widgets/rfq_buyer_counter_sheet.dart';
import 'package:daalsetu/widgets/rfq_terms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

/// Requirement negotiation: a seller accepts or negotiates, bags follow the seller's packing (KG / QTL /
/// TON), the buyer enters no packing, and both sides can propose a delivery period.
class _RecordingController extends SellerRfqDetailController {
  _RecordingController() : super('RFQ-1');

  final calls = <Map<String, String?>>[];

  @override
  Future<bool> acceptRequirement({String? packingWeight, String? packingUnit}) async {
    calls.add({'action': 'accept', 'packing': packingWeight, 'unit': packingUnit});
    return true;
  }

  @override
  Future<bool> submitQuote({
    required String price,
    required String quantity,
    String? packingWeight,
    String? packingUnit,
    String? deliveryFrom,
    String? deliveryTo,
    String? deliveryTerms,
    String? remark,
  }) async {
    calls.add({'action': 'quote', 'price': price, 'quantity': quantity, 'packing': packingWeight});
    return true;
  }
}

SellerRfqModel _requirement() => SellerRfqModel.fromJson({
      'id': 1,
      'rfq_id': 'RFQ-1',
      'title': 'Chana Dal',
      'required_quantity': '120.000',
      'quantity_unit': 'qtl',
      'target_price': '5200.00',
      'price_unit': 'qtl',
      'status': 'open',
      'delivery_from': '2099-01-10',
      'delivery_to': '2099-01-15',
      'permissions': {'can_quote': true, 'can_accept_requirement': true},
    });

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Finder _field(String label) => find.widgetWithText(TextField, label);

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(Get.reset);

  group('bags', () {
    test('follow the packing, in any unit', () {
      expect(RfqTerms.bags('120', 'qtl', 50), (count: 240, exact: true));
      expect(RfqTerms.bags('120', 'qtl', 56), (count: 214, exact: false));
      expect(RfqTerms.bags('45', 'ton', 1000), (count: 45, exact: true));
      expect(RfqTerms.bagsText('120.000', 'qtl', '50.000', 'qtl'), '240 bags of 0.5 QTL');
      expect(RfqTerms.bagsText('120', 'qtl', null, 'kg'), '');
    });

    test('the nearest whole quantities are offered', () {
      expect(RfqTerms.nearest(120, 'qtl', 56), [(quantity: '119.84', bags: 214), (quantity: '120.4', bags: 215)]);
    });

    test('the new requirement fields are read from the API', () {
      final requirement = _requirement();
      expect(requirement.canAcceptRequirement, isTrue);
      expect(requirement.deliveryFrom, '2099-01-10');
      final quotation = SellerQuotationModel.fromJson({
        'id': 2,
        'accepted_requirement': true,
        'latest_terms': {
          'latest_quantity': '100.300',
          'latest_quantity_unit': 'qtl',
          'latest_packing_weight_kg': '50.000',
          'latest_packing_unit': 'kg',
          'latest_delivery_from': '2099-02-01',
        },
      });
      expect(quotation.acceptedRequirement, isTrue);
      expect(quotation.latestPackingWeightKg, '50.000');
      expect(quotation.latestDeliveryFrom, '2099-02-01');
    });

    test('a counter proposal lists what it changed', () {
      expect(
        rfqCounterLines({
          'counter_price': '5100.00',
          'counter_quantity': '120.000',
          'quantity_unit': 'qtl',
          'packing_weight_kg': '60.000',
          'packing_unit': 'qtl',
          'counter_bag_count': 200,
          'counter_delivery_from': '2099-02-01',
          'counter_delivery_to': '2099-02-01',
        }),
        ['Price: ₹5100.00', 'Quantity: 120 QTL', 'Packing: 0.6 QTL (200 bags)', 'Delivery: 01/02/2099'],
      );
      expect(rfqCounterLines({'message': 'hello'}), isEmpty);
    });
  });

  group('seller', () {
    Future<_RecordingController> pumpRespond(WidgetTester tester) async {
      _tallScreen(tester);
      final controller = _RecordingController();
      await tester.pumpWidget(GetMaterialApp(
        home: Scaffold(body: ListView(children: [SellerRespondCard(controller: controller, rfq: _requirement())])),
      ));
      return controller;
    }

    testWidgets('can accept the requirement as posted, with optional packing', (tester) async {
      final controller = await pumpRespond(tester);
      expect(find.text('Accept Requirement'), findsOneWidget);
      expect(find.text('Negotiate'), findsOneWidget);

      await tester.tap(find.text('Accept Requirement'));
      await tester.pumpAndSettle();
      final primary = find.widgetWithText(ElevatedButton, 'Accept Requirement').last;
      expect(tester.getTopLeft(primary).dx, lessThan(tester.getTopLeft(find.text('Cancel')).dx));

      await tester.enterText(_field('Packing per Bag'), '56');
      await tester.pump();
      expect(find.text('About 214 bags'), findsOneWidget);

      await tester.tap(primary);
      await tester.pumpAndSettle();
      expect(controller.calls, [
        {'action': 'accept', 'packing': '56', 'unit': 'kg'},
      ]);
    });

    testWidgets('negotiating needs a quantity that is a whole number of bags', (tester) async {
      final controller = await pumpRespond(tester);
      await tester.tap(find.text('Negotiate'));
      await tester.pumpAndSettle();

      await tester.enterText(_field('Packing per Bag'), '56');
      await tester.pump();
      expect(find.text('120 QTL is not a whole number of 56 KG bags.'), findsOneWidget);

      await tester.tap(find.text('Use 120.4 QTL (215 bags)'));
      await tester.pump();
      expect(find.text('215 bags'), findsOneWidget);

      await tester.tap(find.text('Submit Quotation'));
      await tester.pumpAndSettle();
      expect(controller.calls.single, {'action': 'quote', 'price': '5200', 'quantity': '120.4', 'packing': '56'});
    });
  });

  testWidgets('the buyer counters price, quantity and delivery period but never packing', (tester) async {
    _tallScreen(tester);
    final sent = <String?>[];
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showRfqBuyerCounterSheet(
              context,
              quotation: {
                'offered_price': '5150.00',
                'price_unit': 'qtl',
                'offered_quantity': '120.000',
                'quantity_unit': 'qtl',
                'packing_weight_kg': '50.000',
                'packing_unit': 'kg',
              },
              onSend: ({price, quantity, deliveryFrom, deliveryTo}) async {
                sent.addAll([price, quantity, deliveryFrom, deliveryTo]);
                return true;
              },
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Packing per Bag'), findsNothing);
    expect(find.text('240 bags of 50 KG'), findsOneWidget);
    expect(find.text('Delivery Period'), findsWidgets);

    await tester.enterText(_field('Counter Quantity (QTL)'), '100.3');
    await tester.pump();
    expect(find.text('About 201 bags of 50 KG'), findsOneWidget);

    await tester.tap(find.text('Send Proposal'));
    await tester.pumpAndSettle();
    expect(sent, ['', '100.3', null, null]);
  });

  testWidgets('the deal approval dialog shows the agreed delivery period', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'user_role': 'sub_admin'});
    _tallScreen(tester);
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => confirmBuyerOffer(context, {
              'id': 1,
              'title': 'Chana Dal',
              'delivery_from': '2099-02-01',
              'delivery_to': '2099-02-01',
            }),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Delivery Period: 01/02/2099'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });
}
