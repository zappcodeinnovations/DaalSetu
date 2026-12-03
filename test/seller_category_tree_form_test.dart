import 'dart:convert';

import 'package:daalsetu/modules/seller/categories/controller/seller_category_controller.dart';
import 'package:daalsetu/modules/seller/categories/model/category_dashboard_model.dart';
import 'package:daalsetu/modules/seller/categories/model/seller_category_model.dart';
import 'package:daalsetu/modules/seller/categories/view/seller_category_view.dart';
import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Create Category in the app is the web page's form: a main category (or "Add under" an approved one), its
/// subcategories and, under each, its sub-subcategories - sent together to POST /api/categories/create-tree/.
class _Offline extends SellerCategoryController {
  @override
  Future<void> fetchAllData() async {}

  @override
  Future<void> fetchBrands() async {}

  @override
  Future<void> fetchCities() async {}
}

CategoryTreeModel _node(int id, String name, int level,
        {String status = 'active', List<CategoryTreeModel> children = const []}) =>
    CategoryTreeModel(
      id: id,
      name: name,
      level: level,
      status: status,
      isMine: true,
      childrenCount: children.length,
      hasChildren: children.isNotEmpty,
      brands: const [],
      children: children,
    );

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'seller'});
  });
  tearDown(Get.reset);

  Future<_Offline> open(WidgetTester tester) async {
    final controller = Get.put<SellerCategoryController>(_Offline()) as _Offline;
    controller.isLoading.value = false;
    controller.dashboardData.value = CategoryDashboardModel(total: 3, root: 2, active: 2, pending: 1, sub: 1);
    controller.categoryTree.assignAll([
      _node(1, 'Toor Dal', 0, children: [
        _node(3, 'Kali Toor', 1, children: [_node(5, 'Polished', 2)]),
      ]),
      _node(2, 'Chana Dal', 0, status: 'pending'),
    ]);
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GetMaterialApp(home: SellerCategoryView()));
    await tester.pump();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    return controller;
  }

  Future<List<http.Request>> save(WidgetTester tester, Map<String, dynamic> answer) async {
    final posts = <http.Request>[];
    await http.runWithClient(() async {
      await tester.tap(find.text('SAVE'));
      await tester.pumpAndSettle();
    }, () => MockClient((request) async {
          posts.add(request);
          return http.Response(jsonEncode(answer), 200, headers: {'content-type': 'application/json'});
        }));
    return posts;
  }

  testWidgets('each subcategory has its own sub-subcategories; the whole tree goes in one request', (tester) async {
    final controller = await open(tester);
    expect(find.byKey(const Key('add-sub-subcategory-field-0')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('category-main-name')), 'Moong Dal');
    await tester.enterText(find.byKey(const Key('subcategory-field-0')), 'Chilka');
    await tester.tap(find.byKey(const Key('add-sub-subcategory-field-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('add-sub-subcategory-field-0')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('sub-subcategory-field-0-0')), 'Polished');
    await tester.enterText(find.byKey(const Key('sub-subcategory-field-0-1')), 'Unpolished');
    await tester.tap(find.byKey(const Key('add-subcategory-field')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('subcategory-field-1')), 'Mogar');
    expect(find.byKey(const Key('add-sub-subcategory-field-1')), findsOneWidget);

    // A message still on screen must not keep the form open (GetX's Get.back() would close the message only).
    AppSnackbar.snackbar('Saved', 'Brand "Tata" is ready to use.');
    await tester.pump();
    expect(Get.isSnackbarOpen, isTrue);

    final posts = await save(tester, {
      'success': true,
      'category_id': 11,
      'status': 'pending',
      'message': '"Moong Dal (NAG)" sent to the admin for approval.',
    });
    expect(posts.single.url.path, '/api/categories/create-tree/');
    final body = jsonDecode(posts.single.body) as Map<String, dynamic>;
    expect(body['category_name'], 'Moong Dal');
    expect(body['parent_id'], isNull);
    expect(body['subcategories'], [
      {'name': 'Chilka', 'children': ['Polished', 'Unpolished']},
      {'name': 'Mogar', 'children': []},
    ]);
    expect(find.byKey(const Key('category-main-name')), findsNothing); // the form closed
    expect(controller.subcategoryControllers.length, 1); // and is empty for the next one
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('"Add under": approved categories and subcategories with their path; only the new rows are sent',
      (tester) async {
    final controller = await open(tester);
    expect(controller.parentOptions.map((o) => o.value).toList(), ['Toor Dal', 'Toor Dal > Kali Toor']);
    controller.selectedParentId.value = 3; // Toor Dal > Kali Toor
    await tester.pump();
    expect(find.byKey(const Key('category-main-name')), findsNothing); // nothing to name: it exists
    await tester.enterText(find.byKey(const Key('subcategory-field-0')), 'Sortex');
    await tester.tap(find.byKey(const Key('add-sub-subcategory-field-0')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('sub-subcategory-field-0-0')), 'Bold');

    final posts = await save(tester, {'success': true, 'category_id': 3, 'status': 'active', 'message': 'Saved.'});
    final body = jsonDecode(posts.single.body) as Map<String, dynamic>;
    expect((body['category_name'], body['parent_id']), ('', 3));
    expect(body['subcategories'], [
      {'name': 'Sortex', 'children': ['Bold']},
    ]);
    expect(body.containsKey('brand_ids'), isFalse); // brands stay on the main category
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('removing a subcategory takes its sub-subcategories with it', (tester) async {
    final controller = await open(tester);
    controller.subcategoryControllers[0].text = 'Kali';
    controller.addSubSubcategoryField(0);
    controller.subSubcategoryControllers[0][0].text = 'Polished';
    controller.addSubcategoryField();
    controller.subcategoryControllers[1].text = 'Fatak';
    controller.addSubSubcategoryField(1);
    controller.subSubcategoryControllers[1][0].text = 'Unpolished';
    controller.removeSubcategoryField(0);
    expect(controller.subcategoryTree, [
      {'name': 'Fatak', 'children': ['Unpolished']},
    ]);
    controller.removeSubSubcategoryField(0, 0);
    expect(controller.subcategoryTree, [
      {'name': 'Fatak', 'children': <String>[]},
    ]);
  });
}
