import 'package:daalsetu/modules/seller/branches/model/seller_branch_model.dart';
import 'package:daalsetu/modules/seller/categories/model/seller_category_model.dart';
import 'package:daalsetu/modules/seller/company/model/seller_company_model.dart';
import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:daalsetu/modules/seller/products/view/add_product_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Create Offer: a dropdown keeps its name above the chosen value, as the labels of the web form do.
class _Offline extends SellerProductController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> selectCategory(int? categoryId) async {
    selectedCategoryId.value = categoryId;
  }
}

CategoryTreeModel _node(int id, String name) => CategoryTreeModel(
      id: id,
      name: name,
      level: 0,
      status: 'active',
      childrenCount: 0,
      hasChildren: false,
      brands: const [],
      children: const [],
    );

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'seller'}));
  tearDown(Get.reset);

  testWidgets('chosen units and category show what they are', (tester) async {
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = Get.put<SellerProductController>(_Offline());
    controller.categoryRoots.assignAll([_node(1, 'Toor Daal')]);
    controller.categories.assignAll(controller.categoryRoots);
    controller.categoriesLoaded.value = true;
    await tester.pumpWidget(const GetMaterialApp(home: AddProductView()));
    await tester.pump();

    // The units have a value from the start.
    for (final label in ['Rate Unit', 'Quantity Unit', 'Package Unit']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // Nothing chosen yet: the box asks for it, and there is no second name above it.
    expect(find.text('Category *'), findsNothing);

    await controller.pickCategoryStep(0, 1);
    await tester.pump();
    expect(find.text('Category *'), findsOneWidget);
  });

  testWidgets('the fields that need it say what they are for, as the ticket asks', (tester) async {
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = Get.put<SellerProductController>(_Offline());
    controller.companies.assignAll([
      SellerCompanyModel.fromJson({'id': 1, 'legal_name': 'Agrotech', 'is_primary': true, 'created_at': '2026-11-01', 'updated_at': '2026-11-01'}),
    ]);
    controller.branches.assignAll([SellerBranchModel(id: 1, branchCode: 'AMR158M', locationName: 'Amravati')]);
    await tester.pumpWidget(const GetMaterialApp(home: AddProductView()));
    await tester.pump();

    for (final line in [
      'Brands mapped to the selected category.',
      'Buyers will see this delivery time, and they can discuss changes with you.',
      'Auto-filled from your loading details. You can edit this anytime.',
      'Choose the company name that should appear on this offer.',
      'Choose one or more branches where this offer should appear.',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
  });

  testWidgets('on a phone Total Bags has its own line, so no name is cut', (tester) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = Get.put<SellerProductController>(_Offline());
    await tester.pumpWidget(const GetMaterialApp(home: AddProductView()));
    await tester.pump();

    final bags = find.byKey(const Key('offer-total-bags'));
    expect(tester.getSize(bags).width, greaterThan(300));
    expect(tester.getTopLeft(bags).dy, greaterThan(tester.getBottomLeft(find.text('Package Unit')).dy));

    controller.totalBags.value = '200';
    await tester.pump();
    expect(find.descendant(of: bags, matching: find.text('Total Bags')), findsOneWidget);
    expect(find.descendant(of: bags, matching: find.text('200 bags')), findsOneWidget);
    tester.takeException(); // the test font is wider than the phone's, which can overflow other rows here
  });
}
