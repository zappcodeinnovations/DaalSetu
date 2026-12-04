import 'dart:convert';

import 'package:daalsetu/modules/seller/categories/model/seller_category_model.dart';
import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:daalsetu/modules/seller/products/view/add_product_view.dart';
import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

CategoryTreeModel _node(int id, String name, int level, {int? parentId, List<CategoryTreeModel> children = const []}) =>
    CategoryTreeModel(
      id: id,
      name: name,
      level: level,
      parentId: parentId,
      status: 'active',
      childrenCount: children.length,
      hasChildren: children.isNotEmpty,
      brands: const [],
      children: children,
    );

/// No network: choosing a category only records it.
class _Offline extends SellerProductController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> selectCategory(int? categoryId) async {
    selectedCategoryId.value = categoryId;
  }
}

Future<_Offline> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = Get.put<SellerProductController>(_Offline()) as _Offline;
  controller.categoryRoots.assignAll([
    _node(1, 'Toor Daal', 0, children: [
      _node(3, 'Kali Toor', 1, parentId: 1, children: [
        _node(5, 'Polish', 2, parentId: 3),
        _node(6, 'Unpolish', 2, parentId: 3),
      ]),
      _node(4, 'Fatak Toor', 1, parentId: 1),
    ]),
    _node(2, 'Moong Daal', 0),
  ]);
  controller.categories.assignAll(controller.categoryRoots);
  controller.categoriesLoaded.value = true;
  await tester.pumpWidget(const GetMaterialApp(home: AddProductView()));
  await tester.pump();
  return controller;
}

Future<void> _choose(WidgetTester tester, int level, String name) async {
  await tester.tap(find.byKey(Key('offer-category-step-$level')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  testWidgets('Toor Daal > Kali Toor > Unpolish: each step appears after the one above it', (tester) async {
    final controller = await _open(tester);
    expect(find.byKey(const Key('offer-category-step-0')), findsOneWidget);
    expect(find.byKey(const Key('offer-category-step-1')), findsNothing);

    await _choose(tester, 0, 'Toor Daal');
    expect(find.byKey(const Key('offer-category-step-1')), findsOneWidget); // Subcategory
    expect(find.byKey(const Key('offer-category-step-2')), findsNothing);

    await _choose(tester, 1, 'Kali Toor');
    expect(find.byKey(const Key('offer-category-step-2')), findsOneWidget); // Product Quality

    await _choose(tester, 2, 'Unpolish');
    expect(controller.categoryPath.toList(), [1, 3, 6]);
    expect(controller.selectedCategoryId.value, 6); // the offer's category is the last step
  });

  testWidgets('a changed parent clears what was under it; a category without children skips the next step',
      (tester) async {
    final controller = await _open(tester);
    await _choose(tester, 0, 'Toor Daal');
    await _choose(tester, 1, 'Kali Toor');
    expect(controller.categoryPath.toList(), [1, 3]);

    await _choose(tester, 0, 'Moong Daal'); // no subcategories
    expect(controller.categoryPath.toList(), [2]);
    expect(controller.selectedCategoryId.value, 2);
    expect(find.byKey(const Key('offer-category-step-1')), findsNothing); // skipped
    expect(find.byKey(const Key('offer-create-step-1')), findsOneWidget); // but one can still be added
  });

  testWidgets('+ Create New Category is always a choice and opens the popup with the approval rule', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('offer-category-step-0')));
    await tester.pumpAndSettle();
    expect(find.text('+ Create New Category'), findsWidgets);
    await tester.tap(find.text('+ Create New Category').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('offer-quick-create')), findsOneWidget);
    expect(find.textContaining('sent to the admin for approval'), findsOneWidget);
    // An empty name is refused in the popup.
    await tester.tap(find.byKey(const Key('offer-quick-save')));
    await tester.pump();
    expect(find.text('Please enter a name.'), findsOneWidget);
  });

  /// Taps Create in the open "Create New ..." popup with the server answering [answer].
  Future<List<http.Request>> quickSave(WidgetTester tester, Map<String, dynamic> answer, {int status = 201}) async {
    final posts = <http.Request>[];
    await http.runWithClient(() async {
      await tester.tap(find.byKey(const Key('offer-quick-save')));
      await tester.pumpAndSettle();
    }, () => MockClient((request) async {
          posts.add(request);
          return http.Response(jsonEncode(answer), status, headers: {'content-type': 'application/json'});
        }));
    return posts;
  }

  testWidgets('+ Create New Category: the popup closes once it is saved (it used to keep spinning)', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'seller'});
    await _open(tester);
    await tester.tap(find.byKey(const Key('offer-category-step-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Create New Category').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('offer-quick-name')), 'Urad Dal');
    final posts = await quickSave(tester, {'id': 12, 'category_name': 'Urad Dal', 'status': 'pending'});
    expect(posts.single.url.path, '/api/categories/');
    expect(find.byKey(const Key('offer-quick-create')), findsNothing);
    expect(find.textContaining('sent for admin approval'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('+ Create New Brand: the popup closes even while a message is on screen', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'seller'});
    await _open(tester);
    await _choose(tester, 0, 'Toor Daal');
    await tester.tap(find.text('No brand yet - create one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Create New Brand').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('offer-quick-name')), 'Tata');
    AppSnackbar.snackbar('Saved', 'Category "Urad Dal" sent for admin approval.');
    await tester.pump();
    expect(Get.isSnackbarOpen, isTrue);
    final posts = await quickSave(tester, {'success': true, 'data': {'id': 7, 'brand_name': 'Tata'}});
    expect(posts.single.url.path, '/api/brands/');
    expect(jsonDecode(posts.single.body)['category_ids'], [1]); // the brand belongs to the chosen category
    expect(find.byKey(const Key('offer-quick-create')), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('"Add Tag" is always there, even before any tag exists', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('offer-add-tag')), findsOneWidget);
  });

  testWidgets('Total Bags is calculated live; a partial bag shows the error', (tester) async {
    final controller = await _open(tester);
    controller.attachCalculationListeners();
    controller.packingWeightController.text = '50';
    controller.setQuantityUnit('ton');
    controller.quantityController.text = '10';
    await tester.pump();
    expect(find.text('200 bags'), findsOneWidget);
    expect(find.byKey(const Key('offer-bags-error')), findsNothing);

    controller.setQuantityUnit('kg');
    controller.quantityController.text = '10030';
    await tester.pump();
    expect(find.text('200 bags'), findsNothing);
    expect(find.byKey(const Key('offer-bags-error')), findsOneWidget);
    expect(find.textContaining('10,000 Kg (200 bags)'), findsOneWidget);
  });

  testWidgets('no Title box; package weight has its own unit', (tester) async {
    final controller = await _open(tester);
    controller.attachCalculationListeners();
    expect(find.textContaining('Offer Title'), findsNothing);

    controller.setQuantityUnit('ton');
    controller.quantityController.text = '10';
    controller.setPackingUnit('qtl');
    controller.packingWeightController.text = '0.5'; // 0.5 quintal = 50 kg
    await tester.pump();
    expect(find.text('200 bags'), findsOneWidget);

    // Changing the unit does not convert the number: the same 0.5 now means 0.5 Kg, so the bags change.
    controller.setPackingUnit('kg');
    expect(controller.packingWeightController.text, '0.5');
    await tester.pump();
    expect(find.text('20000 bags'), findsOneWidget);
  });

  testWidgets('price and quantity are whole numbers: digits only; a unit change that would give a decimal is refused',
      (tester) async {
    final controller = await _open(tester);
    await tester.enterText(find.descendant(of: find.byKey(const Key('offer-price-field')), matching: find.byType(TextField)), '40.5');
    await tester.pump();
    expect(controller.amountController.text, '405'); // the dot cannot be typed

    controller.quantityUnit.value = 'kg';
    controller.quantityController.text = '10030';
    controller.setQuantityUnit('ton'); // 10.03 ton: not whole -> stays kg
    await tester.pump();
    expect(controller.quantityUnit.value, 'kg');
    expect(controller.quantityController.text, '10030');
    expect(find.byKey(const Key('offer-whole-number-hint')), findsOneWidget);
  });

  testWidgets('after Category > Subcategory > Product Quality the link makes a new Product Category, not a fourth level',
      (tester) async {
    await _open(tester);
    await _choose(tester, 0, 'Toor Daal');
    await _choose(tester, 1, 'Kali Toor');
    await _choose(tester, 2, 'Unpolish');
    expect(find.text('Create New Product Quality'), findsNothing);
    expect(find.text('Create New Product Category'), findsOneWidget);
    await tester.tap(find.byKey(const Key('offer-create-step-3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('offer-quick-create')), findsOneWidget);
    expect(find.text('Product Category name'), findsOneWidget);
  });
}
