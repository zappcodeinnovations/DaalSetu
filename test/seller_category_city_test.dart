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

/// Seller-wise, city-wise categories (same as the web): a seller's category is for a city of the seller's
/// company registration and is shown with its code, "Chana Dal (NAG)". The city is sent with the create request;
/// under the seller's own category the subcategory takes that category's city (nothing to choose).
class _Offline extends SellerCategoryController {
  @override
  Future<void> fetchAllData() async {}

  @override
  Future<void> fetchBrands() async {}

  @override
  Future<void> fetchCities() async {}
}

CategoryTreeModel _node(int id, String name, {String display = '', bool mine = false}) => CategoryTreeModel.fromJson({
      'id': id,
      'name': name,
      'display_name': display,
      'city': display.isEmpty ? '' : 'Nagpur',
      'city_code': display.isEmpty ? '' : 'NAG',
      'level': 0,
      'status': 'active',
      'is_mine': mine,
      'children': [],
    });

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'seller'});
  });
  tearDown(Get.reset);

  test('the tree model keeps the plain name and the name with the city code', () {
    final coded = _node(1, 'Chana Dal', display: 'Chana Dal (NAG)');
    expect((coded.name, coded.displayName, coded.city, coded.cityCode), ('Chana Dal', 'Chana Dal (NAG)', 'Nagpur', 'NAG'));
    final shared = _node(2, 'Moong Dal');
    expect(shared.displayName, 'Moong Dal'); // an older server or an admin category: the plain name
  });

  test('a city is chosen for a main category and under a shared one, not inside the seller\'s own', () {
    final controller = _Offline();
    controller.categoryTree.assignAll([
      _node(1, 'Chana Dal', display: 'Chana Dal (NAG)', mine: true),
      _node(2, 'Moong Dal'),
    ]);
    controller.cityOptions.assignAll([
      {'city': 'Nagpur', 'code': 'NAG'},
    ]);
    controller.selectedCity.value = 'Nagpur';
    expect(controller.needsCity(null), isTrue);
    expect(controller.needsCity(2), isTrue);
    expect(controller.needsCity(1), isFalse);
    expect(controller.cityFor(1), isNull);
    expect(controller.cityFor(2), 'Nagpur');
  });

  Future<_Offline> open(WidgetTester tester, List<Map<String, dynamic>> cities) async {
    final controller = Get.put<SellerCategoryController>(_Offline()) as _Offline;
    controller.isLoading.value = false;
    controller.dashboardData.value = CategoryDashboardModel(total: 1, root: 1, active: 1, pending: 0, sub: 0);
    controller.categoryTree.assignAll([_node(1, 'Chana Dal', display: 'Chana Dal (NAG)', mine: true)]);
    controller.cityOptions.assignAll(cities);
    controller.selectedCity.value = cities.isEmpty ? null : '${cities.first['city']}';
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GetMaterialApp(home: SellerCategoryView()));
    await tester.pump();
    return controller;
  }

  testWidgets('the list shows the category with its city code', (tester) async {
    await open(tester, const []);
    expect(find.text('Chana Dal (NAG)'), findsOneWidget);
  });

  testWidgets('two company cities: the form offers a choice', (tester) async {
    await open(tester, [
      {'city': 'Nagpur', 'code': 'NAG'},
      {'city': 'Katni', 'code': 'KAT'},
    ]);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('category-city-Nagpur')), findsOneWidget);
    expect(find.text('Nagpur (NAG)'), findsOneWidget);
  });

  testWidgets('one company city: shown, nothing to choose', (tester) async {
    await open(tester, [
      {'city': 'Nagpur', 'code': 'NAG'},
    ]);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-city-fixed')), findsOneWidget);
    expect(find.text('Nagpur (NAG)'), findsOneWidget);
  });

  testWidgets('no company city yet: the form says the category will have no code', (tester) async {
    await open(tester, const []);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-city-missing')), findsOneWidget);
  });

  testWidgets('the chosen city goes with the new main category', (tester) async {
    final controller = await open(tester, [
      {'city': 'Nagpur', 'code': 'NAG'},
      {'city': 'Katni', 'code': 'KAT'},
    ]);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    controller.categoryNameController.text = 'Chana Dal';
    controller.selectedCity.value = 'Katni';
    final posts = <http.Request>[];
    await http.runWithClient(() async {
      await controller.addRootCategory();
      await tester.pumpAndSettle();
    }, () => MockClient((request) async {
          posts.add(request);
          return http.Response(
            jsonEncode({
              'success': true,
              'category_id': 9,
              'display_name': 'Chana Dal (KAT)',
              'status': 'pending',
              'message': '"Chana Dal (KAT)" sent to the admin for approval.',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }));
    expect(posts, hasLength(1));
    expect(posts.single.url.path, '/api/categories/create-tree/');
    final body = jsonDecode(posts.single.body) as Map<String, dynamic>;
    expect((body['category_name'], body['city']), ('Chana Dal', 'Katni'));
    await tester.pump(const Duration(seconds: 6)); // the success message goes away
    await tester.pumpAndSettle();
  });
}
