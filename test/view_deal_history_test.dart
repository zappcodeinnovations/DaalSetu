import 'dart:async';
import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/view/negotiation_page.dart';
import 'package:daalsetu/modules/admin_catalog/view/offer_interests_dialog.dart';
import 'package:daalsetu/modules/products/controller/product_controller.dart';
import 'package:daalsetu/modules/products/model/product_model.dart';
import 'package:daalsetu/modules/products/view/product_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "View Deal History" on a product card: with one buyer it opens that negotiation at once; otherwise the
/// Manage Offer popup opens as before, to choose the buyer.
class _Products extends ProductController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchProducts({bool silent = false}) async {}
}

Map<String, dynamic> _interest(int id, {bool takenAsPosted = false}) => {
      'interest_id': id,
      'transaction_id': 'INT-$id',
      'status': 'deal_confirmed',
      'buyer_offered_amount': '50',
      'buyer_required_quantity': '2',
      'is_read_only': true,
      'accept_or_reject_only': takenAsPosted,
    };

void main() {
  setUp(() {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> run(
    WidgetTester tester, {
    required List<Map<String, dynamic>> interests,
    required Future<void> Function() check,
    String role = 'admin',
    bool inStock = false,
    int status = 200,
    Future<void>? hold,
  }) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': role});
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await http.runWithClient(() async {
      final controller = Get.put<ProductController>(_Products());
      controller.products.assignAll([
        ProductModel.fromJson({
          'id': 7,
          'title': 'Yellow Daal',
          'stock_status': inStock ? 'available' : 'out_of_stock',
          'available_quantity': inStock ? '50' : '0',
          'amount': '80',
          'interest_count': interests.length,
          'interested_count': interests.length,
        }),
      ]);
      await tester.pumpWidget(GetMaterialApp(home: ProductScreen()));
      await tester.pump();
      await tester.tap(find.textContaining(inStock ? 'Manage Deal' : 'View Deal History'));
      await settle(tester);
      await check();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 15));
    }, () => MockClient((request) async {
          if (request.url.path.endsWith('/7/interests/')) {
            if (hold != null) await hold;
            return http.Response(jsonEncode({'success': status == 200, 'interests': interests}), status);
          }
          return http.Response(jsonEncode({'product': {'title': 'Yellow Daal', 'quantity': '50', 'amount': '80'}}), 200);
        }));
  }

  testWidgets('one buyer: the negotiation opens at once and Back returns to the products', (tester) async {
    await run(tester, interests: [_interest(11)], check: () async {
      expect(find.byType(NegotiationPage), findsOneWidget);
      expect(tester.widget<NegotiationPage>(find.byType(NegotiationPage)).interest.interestId, 11);
      expect(find.byType(OfferInterestsDialog), findsNothing);
      Navigator.of(tester.element(find.byType(NegotiationPage))).pop();
      await settle(tester);
      expect(find.byType(NegotiationPage), findsNothing);
      expect(find.byType(OfferInterestsDialog), findsNothing);
      expect(find.textContaining('View Deal History'), findsOneWidget);
    });
  });

  testWidgets('several buyers: the popup opens to choose one', (tester) async {
    await run(tester, interests: [_interest(11), _interest(12)], check: () async {
      expect(find.byType(NegotiationPage), findsNothing);
      expect(find.text('Manage Offer: Yellow Daal'), findsOneWidget);
      expect(find.text('History'), findsNWidgets(2));
    });
  });

  testWidgets('a deal taken as posted has no negotiation: the popup opens', (tester) async {
    await run(tester, interests: [_interest(11, takenAsPosted: true)], check: () async {
      expect(find.byType(NegotiationPage), findsNothing);
      expect(find.text('Manage Offer: Yellow Daal'), findsOneWidget);
    });
  });

  testWidgets('a failed load shows the popup with its error', (tester) async {
    await run(tester, interests: [_interest(11)], status: 500, check: () async {
      expect(find.byType(NegotiationPage), findsNothing);
      expect(find.byType(OfferInterestsDialog), findsOneWidget);
      expect(find.text('Manage Offer: Yellow Daal'), findsOneWidget);
    });
  });

  testWidgets('leaving while it loads opens nothing afterwards', (tester) async {
    final gate = Completer<void>();
    await run(tester, interests: [_interest(11)], hold: gate.future, check: () async {
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(find.text('Manage Offer: Yellow Daal'), findsNothing);
      Navigator.of(tester.element(find.byType(OfferInterestsDialog))).pop();
      gate.complete();
      await settle(tester);
      expect(find.byType(NegotiationPage), findsNothing);
      expect(find.byType(OfferInterestsDialog), findsNothing);
      expect(find.byType(ProductScreen), findsOneWidget);
    });
  });

  testWidgets('Manage Deal on an offer in stock still opens the popup', (tester) async {
    await run(tester, interests: [_interest(11)], inStock: true, check: () async {
      expect(find.byType(NegotiationPage), findsNothing);
      expect(find.text('Manage Offer: Yellow Daal'), findsOneWidget);
    });
  });

  testWidgets('another popup on top while it loads: it stays, with the usual popup under it', (tester) async {
    final gate = Completer<void>();
    await run(tester, interests: [_interest(11)], hold: gate.future, check: () async {
      final context = tester.element(find.byType(OfferInterestsDialog));
      showDialog<void>(context: context, builder: (_) => const AlertDialog(title: Text('Other')));
      await tester.pump();
      gate.complete();
      await settle(tester);
      expect(find.text('Other'), findsOneWidget);
      expect(find.byType(NegotiationPage), findsNothing);
      expect(find.text('Manage Offer: Yellow Daal'), findsOneWidget);
    });
  });
}
