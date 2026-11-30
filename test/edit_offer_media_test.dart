import 'dart:convert';
import 'package:daalsetu/modules/products/model/product_model.dart';
import 'package:daalsetu/modules/products/view/product_detail.dart';
import 'package:daalsetu/modules/seller/products/view/edit_offer_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Edit Offer manages the offer details and its media on one screen; the seller's offer page opens it.
void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test'});
  });
  tearDown(Get.reset);

  final offer = {
    'id': 1,
    'title': 'Toor Dal',
    'category_id': 3,
    'category_name': 'Toor',
    'brand_name': 'Setu Select',
    'amount': '8000',
    'amount_unit': 'qtl',
    'loading_from': '2099-01-05',
    'loading_to': '2099-01-10',
    'deal_expiry_datetime': '2099-01-10T23:59:59',
    'images': [
      {'id': 11, 'image_url': '/media/a.jpg', 'is_primary': true},
      {'id': 12, 'image_url': '/media/b.jpg'},
    ],
    'product_videos': [
      {'id': 21, 'video_url': '/media/v.mp4', 'title': 'Product Video'},
    ],
  };

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  testWidgets('Edit Offer shows the Create Offer sections and the offer media; an image can be removed', (tester) async {
    tall(tester);
    final deleted = <String>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const GetMaterialApp(home: EditOfferView(productId: 1)));
        await tester.pumpAndSettle();

        for (final section in ['Offer Details', 'Category & Brand', 'Pricing', 'Loading & Validity', 'Offer Media']) {
          expect(find.text(section), findsOneWidget, reason: section);
        }
        expect(find.text('Brand: Setu Select'), findsOneWidget);
        expect(find.text('2 of 10 images'), findsOneWidget);
        expect(find.text('PRIMARY'), findsOneWidget);
        expect(find.text('Tap to play'), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'Replace'), findsOneWidget);
        expect(find.text('SAVE CHANGES'), findsOneWidget);

        await tester.tap(find.byKey(const Key('edit-offer-remove-image-12')));
        await tester.pumpAndSettle();
        expect(find.text('Remove image?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();
        expect(deleted, ['/api/product-images/12/']);

        // Tapping an image offers preview / replace / remove.
        await tester.tap(find.byKey(const Key('edit-offer-image-11')));
        await tester.pumpAndSettle();
        expect(find.text('Preview'), findsOneWidget);
        expect(find.text('Replace'), findsNWidgets(2));
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async {
        if (request.method == 'DELETE') {
          deleted.add(request.url.path);
          return http.Response('', 204);
        }
        if (request.url.path == '/api/offers/1/') {
          return http.Response(jsonEncode(offer), 200);
        }
        if (request.url.path.startsWith('/api/product-')) {
          return http.Response(jsonEncode([]), 200);
        }
        return http.Response(jsonEncode({'data': {}}), 200);
      }),
    );
  });

  testWidgets('the seller offer page has Edit Offer; other pages do not', (tester) async {
    final product = ProductModel.fromJson({'id': 1, 'title': 'Toor Dal', 'amount': '8000', 'is_active': true});
    await tester.pumpWidget(GetMaterialApp(
      home: ProductDetailScreen(productId: 1, initialProduct: product, canEditOffer: true),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('product-edit-offer')), findsOneWidget);
    expect(find.text('Edit Offer'), findsOneWidget);

    await tester.pumpWidget(GetMaterialApp(
      home: ProductDetailScreen(productId: 1, initialProduct: product),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('product-edit-offer')), findsNothing);
  });
}
