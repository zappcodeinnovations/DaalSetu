import 'package:daalsetu/modules/products/model/product_filters.dart';
import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  test('offer filters become the web page query parameters, and only the filled ones', () {
    expect(const ProductFilters().toQuery(), isEmpty);
    expect(const ProductFilters().activeCount, 0);

    final f = ProductFilters(
      search: ' tur ',
      status: 'active',
      categoryId: 4,
      sellerId: 9,
      brandId: 2,
      location: 'Nagpur',
      priceMin: '6000',
      priceMax: '9000',
      qtyMin: '10',
      dateFrom: DateTime(2026, 12, 1),
      dateTo: DateTime(2026, 12, 5),
      sort: 'price_low',
    );
    expect(f.toQuery(), {
      'search': 'tur',
      'product_status': 'active',
      'category_id': '4',
      'seller': '9',
      'brand': '2',
      'location': 'Nagpur',
      'price_min': '6000',
      'price_max': '9000',
      'qty_min': '10',
      'date_from': '2026-12-01',
      'date_to': '2026-12-05',
      'sort': 'price_low',
    });
    expect(f.activeCount, 8);

    final cleared = f.copyWith(brandId: () => null, dateFrom: () => null, dateTo: () => null);
    expect(cleared.toQuery().containsKey('brand'), isFalse);
    expect(cleared.toQuery().containsKey('date_from'), isFalse);
    expect(cleared.activeCount, 6);
  });

  test('filter options read the server lists', () {
    final options = ProductFilterOptions.fromJson({
      'categories': [{'id': 4, 'path': 'Tur > Fatka'}],
      'brands': [{'id': 2, 'name': 'Gold'}],
      'sellers': [{'id': 9, 'name': 'Umesh'}],
      'sorts': [{'value': 'newest', 'label': 'Newest first'}],
    });
    expect(options.categories.single.label, 'Tur > Fatka');
    expect(options.brands.single.id, 2);
    expect(options.sellers.single.label, 'Umesh');
    expect(options.sorts.single.value, 'newest');
  });

  testWidgets('a tapped photo opens the full-screen viewer', (tester) async {
    Get.testMode = true;
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: TapToZoomImage(
          url: 'https://example.com/photo.jpg',
          title: 'Brand logo',
          child: const SizedBox(key: Key('thumb'), width: 60, height: 60),
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('thumb')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('offer-image-pages')), findsOneWidget);
    expect(find.text('Brand logo'), findsOneWidget);
    Get.reset();
  });

  testWidgets('a photo without an address does not open anything', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: TapToZoomImage(url: '', child: SizedBox(key: Key('thumb'), width: 60, height: 60))),
    ));
    expect(find.byType(GestureDetector), findsNothing);
  });
}
