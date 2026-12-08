import 'dart:convert';

import 'package:daalsetu/modules/seller/categories/controller/seller_category_controller.dart';
import 'package:daalsetu/modules/seller/categories/model/seller_category_model.dart';
import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:daalsetu/modules/seller/products/view/add_product_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Create Offer: "+ Create New Category / Subcategory" opens the same full form as the Category Master
/// (subcategories, sub-subcategories, city, image). Under a chosen category that category is filled in and
/// cannot be changed.
class _Offer extends SellerProductController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> selectCategory(int? categoryId) async {
    selectedCategoryId.value = categoryId;
  }
}

class _Categories extends SellerCategoryController {
  @override
  Future<void> fetchAllData() async {}

  @override
  Future<void> fetchBrands() async {}

  @override
  Future<void> fetchCities() async {}
}

Map<String, dynamic> _json(int id, String name, int level, {int? parentId, List<dynamic> children = const []}) => {
  'id': id,
  'name': name,
  'level': level,
  'parent_id': parentId,
  'status': 'active',
  'is_mine': true,
  'children_count': children.length,
  'has_children': children.isNotEmpty,
  'brands': <dynamic>[],
  'children': children,
};

List<Map<String, dynamic>> _tree() => [
  _json(1, 'Toor Daal', 0, children: [_json(3, 'Kali Toor', 1, parentId: 1)]),
  _json(2, 'Moong Daal', 0),
];

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  Future<_Offer> open(WidgetTester tester, {bool admin = false}) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': admin ? 'admin' : 'seller'});
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final roots = _tree().map((e) => CategoryTreeModel.fromJson(e)).toList();
    Get.put<SellerCategoryController>(_Categories()).categoryTree.assignAll(roots);
    final offer = Get.put<SellerProductController>(_Offer()) as _Offer;
    offer.categoryRoots.assignAll(roots);
    offer.categories.assignAll(roots);
    offer.categoriesLoaded.value = true;
    offer.approvesCategoriesAtOnce.value = admin;
    await tester.pumpWidget(const GetMaterialApp(home: AddProductView()));
    await tester.pump();
    return offer;
  }

  Future<void> choose(WidgetTester tester, int level, String name) async {
    await tester.tap(find.byKey(Key('offer-category-step-$level')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }

  /// SAVE with the server answering [answer]; the offer's tree then reads [after].
  Future<List<http.Request>> save(WidgetTester tester, Map<String, dynamic> answer, List<dynamic> after) async {
    final posts = <http.Request>[];
    await http.runWithClient(() async {
      await tester.tap(find.text('SAVE'));
      await tester.pumpAndSettle();
    }, () => MockClient((request) async {
          if (request.method == 'POST') posts.add(request);
          final body = request.method == 'POST' ? answer : {'success': true, 'data': after};
          return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
        }));
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    return posts;
  }

  testWidgets('+ Create New Category opens the full Add Category form', (tester) async {
    await open(tester);
    await choose(tester, 0, '+ Create New Category');

    expect(find.text('Add Category'), findsOneWidget);
    expect(find.byKey(const Key('category-main-name')), findsOneWidget);
    expect(find.text('Subcategories & Sub-Subcategories'), findsOneWidget);
    expect(find.byKey(const Key('add-sub-subcategory-field-0')), findsOneWidget);
    expect(find.byKey(const Key('category-image-pick')), findsOneWidget);
    expect(find.text('Pending - active once the admin approves'), findsOneWidget);
    expect(find.byKey(const Key('offer-quick-create')), findsNothing);
  });

  testWidgets('+ Create New Subcategory: the chosen category is filled in and cannot be changed', (tester) async {
    await open(tester);
    await choose(tester, 0, 'Toor Daal');
    await choose(tester, 1, '+ Create New Subcategory');

    expect(find.text('Add Sub-Category'), findsOneWidget);
    final fixed = find.byKey(const Key('category-parent-fixed'));
    expect(find.descendant(of: fixed, matching: find.text('Toor Daal')), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<int?>), findsNothing);
    expect(find.byKey(const Key('category-main-name')), findsNothing);
    expect(find.byKey(const Key('subcategory-field-0')), findsOneWidget);
  });

  testWidgets('a step without any category yet opens the same form under the one above', (tester) async {
    await open(tester);
    await choose(tester, 0, 'Moong Daal');
    await tester.tap(find.byKey(const Key('offer-create-step-1')));
    await tester.pumpAndSettle();

    final fixed = find.byKey(const Key('category-parent-fixed'));
    expect(find.descendant(of: fixed, matching: find.text('Moong Daal')), findsOneWidget);
  });

  testWidgets('an Admin\'s subcategory is approved at once: sent under the category and picked', (tester) async {
    final offer = await open(tester, admin: true);
    await choose(tester, 0, 'Toor Daal');
    await choose(tester, 1, '+ Create New Subcategory');
    await tester.enterText(find.byKey(const Key('subcategory-field-0')), 'Fatak Toor');

    final posts = await save(
      tester,
      {'success': true, 'category_id': 1, 'status': 'active', 'message': 'Created.'},
      [
        _json(1, 'Toor Daal', 0, children: [
          _json(3, 'Kali Toor', 1, parentId: 1),
          _json(12, 'Fatak Toor', 1, parentId: 1),
        ]),
      ],
    );

    expect(posts.single.url.path, '/api/categories/create-tree/');
    final body = jsonDecode(posts.single.body) as Map<String, dynamic>;
    expect(body['parent_id'], 1);
    expect(body['subcategories'], [
      {'name': 'Fatak Toor', 'children': []},
    ]);
    expect(find.byKey(const Key('category-parent-fixed')), findsNothing); // the form closed
    expect(offer.categoryPath.toList(), [1, 12]);
  });

  testWidgets('a new main category approved at once is picked', (tester) async {
    final offer = await open(tester, admin: true);
    await choose(tester, 0, '+ Create New Category');
    await tester.enterText(find.byKey(const Key('category-main-name')), 'Chana Dal');

    await save(tester, {'success': true, 'category_id': 11, 'status': 'active', 'message': 'Created.'},
        [..._tree(), _json(11, 'Chana Dal', 0)]);

    expect(offer.categoryPath.toList(), [11]);
  });

  testWidgets('a Seller\'s waits for approval: the form closes and nothing new is picked', (tester) async {
    final offer = await open(tester);
    await choose(tester, 0, 'Toor Daal');
    await choose(tester, 1, '+ Create New Subcategory');
    await tester.enterText(find.byKey(const Key('subcategory-field-0')), 'Fatak Toor');

    await save(tester, {'success': true, 'category_id': 1, 'status': 'active', 'message': 'Sent to the admin.'},
        _tree());

    expect(find.byKey(const Key('category-parent-fixed')), findsNothing);
    expect(offer.categoryPath.toList(), [1]);
  });

  testWidgets('an Admin\'s form says Active and offers no city note or brand creation', (tester) async {
    await open(tester, admin: true);
    await choose(tester, 0, '+ Create New Category');

    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Pending - active once the admin approves'), findsNothing);
    expect(find.byKey(const Key('category-city-missing')), findsNothing);
    expect(find.byKey(const Key('category-create-brand')), findsNothing);
    expect(find.byKey(const Key('category-add-brand')), findsNothing);
  });
}
