import 'package:daalsetu/modules/seller/categories/model/seller_category_model.dart';
import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:daalsetu/modules/seller/products/view/add_product_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Create Offer for an Admin: brands are only added by sellers.
CategoryTreeModel _node(int id, String name, int level, {int? parentId}) => CategoryTreeModel(
  id: id,
  name: name,
  level: level,
  parentId: parentId,
  status: 'active',
  childrenCount: 0,
  hasChildren: false,
  brands: const [],
  children: const [],
);

/// No network except what a test mocks: choosing a category only records it.
class _Offline extends SellerProductController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> selectCategory(int? categoryId) async {
    selectedCategoryId.value = categoryId;
  }
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  Future<_Offline> open(WidgetTester tester, {required bool admin}) async {
    // The form reads who is signed in when it opens.
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': admin ? 'admin' : 'seller'});
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = Get.put<SellerProductController>(_Offline()) as _Offline;
    controller.categoryRoots.assignAll([_node(1, 'Toor Daal', 0)]);
    controller.categories.assignAll(controller.categoryRoots);
    controller.categoriesLoaded.value = true;
    controller.approvesCategoriesAtOnce.value = admin;
    controller.canCreateBrand.value = !admin;
    await tester.pumpWidget(const GetMaterialApp(home: AddProductView()));
    await tester.pump();
    return controller;
  }

  testWidgets('an Admin cannot create a brand: no "+ Create New Brand", the hint says so', (tester) async {
    final controller = await open(tester, admin: true);
    controller.selectedCategoryId.value = 1;
    await tester.pump();
    expect(find.text('No brand for this category'), findsOneWidget);
    expect(find.text('No brand yet - create one'), findsNothing);
  });

  testWidgets('a Seller still gets "+ Create New Brand"', (tester) async {
    final controller = await open(tester, admin: false);
    controller.selectedCategoryId.value = 1;
    await tester.pump();
    expect(find.text('No brand yet - create one'), findsOneWidget);
  });
}
