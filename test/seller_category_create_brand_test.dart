import 'dart:convert';

import 'package:daalsetu/modules/seller/categories/controller/seller_category_controller.dart';
import 'package:daalsetu/modules/seller/categories/model/category_dashboard_model.dart';
import 'package:daalsetu/modules/seller/categories/model/seller_category_model.dart';
import 'package:daalsetu/modules/seller/categories/view/seller_category_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Create Category for a seller: "+ Create Brand" when there is none and "+ Add New Brand" after (a seller's
/// brand is ready to use at once); the new brand is ticked so it is mapped to the main category on save.
class _Offline extends SellerCategoryController {
  @override
  Future<void> fetchAllData() async {}

  // The brand list comes from the test, not the network, until a brand is created.
  List<BrandModel> afterCreate = const [];
  bool created = false;

  @override
  Future<void> fetchBrands() async {
    if (created) brandsList.assignAll(afterCreate);
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'seller'});
  });
  tearDown(Get.reset);

  Future<_Offline> open(WidgetTester tester, {List<BrandModel> brands = const []}) async {
    final controller = Get.put<SellerCategoryController>(_Offline()) as _Offline;
    controller.isLoading.value = false;
    controller.dashboardData.value = CategoryDashboardModel(total: 0, root: 0, active: 0, pending: 0, sub: 0);
    controller.brandsList.assignAll(brands);
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GetMaterialApp(home: SellerCategoryView()));
    await tester.pump();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    return controller;
  }

  MockClient brandServer(List<http.Request> posts) => MockClient((request) async {
    posts.add(request);
    return http.Response(
      jsonEncode({'success': true, 'data': {'id': 31, 'brand_name': 'Tata Sampann', 'status': 'active'}}),
      201,
      headers: {'content-type': 'application/json'},
    );
  });

  testWidgets('with no brand the form offers Create Brand and says it needs no approval', (tester) async {
    await open(tester);
    expect(find.byKey(const Key('category-create-brand')), findsOneWidget);
    expect(find.byKey(const Key('category-add-brand')), findsNothing);
    expect(find.textContaining('ready to use at once'), findsOneWidget);
    expect(find.textContaining('stay pending'), findsNothing);
  });

  testWidgets('with brands the form offers Add New Brand beside Select Brands', (tester) async {
    await open(tester, brands: [BrandModel(id: 5, brandName: 'Fortune')]);
    expect(find.byKey(const Key('category-add-brand')), findsOneWidget);
    expect(find.byKey(const Key('category-create-brand')), findsNothing);
    expect(find.text('Fortune'), findsOneWidget);
  });

  testWidgets('a created brand is ticked for this category and the dialog closes', (tester) async {
    final controller = await open(tester);
    final posts = <http.Request>[];
    controller.afterCreate = [BrandModel(id: 31, brandName: 'Tata Sampann')];

    await tester.tap(find.byKey(const Key('category-create-brand')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('category-brand-name')), '  Tata Sampann ');

    await http.runWithClient(() async {
      controller.created = true;
      await controller.createBrand();
      await tester.pumpAndSettle();
    }, () => brandServer(posts));

    expect(posts, hasLength(1));
    expect(posts.single.url.path, '/api/brands/');
    expect(jsonDecode(posts.single.body), {'brand_name': 'Tata Sampann'});
    expect(controller.selectedBrandIds.toList(), [31]);
    expect(find.byKey(const Key('category-brand-name')), findsNothing); // the brand dialog is closed
    expect(find.text('Tata Sampann'), findsOneWidget); // listed and ticked in the form
    await tester.pump(const Duration(seconds: 6)); // the success message goes away
    await tester.pumpAndSettle();
  });

  testWidgets('an empty brand name is refused and nothing is sent', (tester) async {
    final controller = await open(tester);
    final posts = <http.Request>[];
    await http.runWithClient(() async {
      controller.brandNameController.text = '   ';
      await controller.createBrand();
      await tester.pump();
    }, () => brandServer(posts));
    expect(posts, isEmpty);
    expect(controller.selectedBrandIds, isEmpty);
  });
}
