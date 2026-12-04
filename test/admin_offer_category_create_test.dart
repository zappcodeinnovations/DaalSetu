import 'dart:convert';

import 'package:daalsetu/modules/seller/categories/model/seller_category_model.dart';
import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:daalsetu/modules/seller/products/view/add_product_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Create Offer for an Admin: "+ Create New Category" is approved at once, shared with every seller and
/// picked straight away (a seller's waits for the admin); brands are only added by sellers.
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

Map<String, dynamic> _json(int id, String name, int level, {int? parentId}) => {
  'id': id,
  'name': name,
  'level': level,
  'parent_id': parentId,
  'status': 'active',
  'children_count': 0,
  'has_children': false,
  'brands': <dynamic>[],
  'children': <dynamic>[],
};

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  /// The server: [created] is what the category POST answers; the tree then holds the new category too.
  MockClient server({required Map<String, dynamic> created, required List<http.Request> posts, bool inTree = true}) =>
      MockClient((request) async {
        if (request.method == 'POST') {
          posts.add(request);
          return http.Response(jsonEncode(created), 201, headers: {'content-type': 'application/json'});
        }
        final tree = [
          _json(1, 'Toor Daal', 0),
          if (inTree) _json(11, 'Chana Dal', 0),
        ];
        return http.Response(jsonEncode({'success': true, 'data': tree}), 200, headers: {'content-type': 'application/json'});
      });

  test('an Admin\'s new category is approved at once: the tree reloads and it is picked', () async {
    final controller = _Offline();
    controller.categoryRoots.assignAll([_node(1, 'Toor Daal', 0)]);
    final posts = <http.Request>[];
    late String message;
    await http.runWithClient(() async {
      message = await controller.createCategoryStep(0, 'Chana Dal');
    }, () => server(created: {'id': 11, 'category_name': 'Chana Dal', 'status': 'active'}, posts: posts));
    expect(posts, hasLength(1));
    expect(message, 'Category "Chana Dal" created and selected.');
    expect(controller.categoryRoots.map((c) => c.name), contains('Chana Dal'));
    expect(controller.categoryPath.toList(), [11]);
    expect(controller.selectedCategoryId.value, 11);
  });

  test('a Seller\'s new category waits for approval and is not picked', () async {
    final controller = _Offline();
    controller.categoryRoots.assignAll([_node(1, 'Toor Daal', 0)]);
    final posts = <http.Request>[];
    late String message;
    await http.runWithClient(() async {
      message = await controller.createCategoryStep(0, 'Chana Dal');
    }, () => server(created: {'id': 11, 'category_name': 'Chana Dal', 'status': 'pending'}, posts: posts, inTree: false));
    expect(message, contains('sent for admin approval'));
    expect(controller.categoryPath, isEmpty);
    expect(controller.selectedCategoryId.value, isNull);
    expect(controller.categoryRoots.map((c) => c.name), ['Toor Daal']);
  });

  test('a new subcategory under the chosen category is picked at its own step', () async {
    final controller = _Offline();
    controller.categoryRoots.assignAll([_node(1, 'Toor Daal', 0)]);
    controller.categoryPath.assignAll([1]);
    final posts = <http.Request>[];
    late String message;
    await http.runWithClient(() async {
      message = await controller.createCategoryStep(1, 'Kali Toor');
    }, () => MockClient((request) async {
      if (request.method == 'POST') {
        posts.add(request);
        return http.Response(
          jsonEncode({'success': true, 'message': 'Subcategory created successfully.', 'data': {'id': 12, 'status': 'active'}}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      final tree = _json(1, 'Toor Daal', 0)..['children'] = [_json(12, 'Kali Toor', 1, parentId: 1)];
      return http.Response(jsonEncode({'success': true, 'data': [tree]}), 200, headers: {'content-type': 'application/json'});
    }));
    expect(posts.single.url.path, '/api/categories/1/sub-category/');
    expect(message, 'Subcategory "Kali Toor" created and selected.');
    expect(controller.categoryPath.toList(), [1, 12]);
  });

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

  testWidgets('the popup tells an Admin the category is approved at once', (tester) async {
    await open(tester, admin: true);
    await tester.tap(find.byKey(const Key('offer-category-step-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Create New Category').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('approved at once'), findsOneWidget);
    expect(find.textContaining('sent to the admin for approval'), findsNothing);
  });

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
