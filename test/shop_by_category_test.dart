import 'dart:convert';

import 'package:daalsetu/modules/buyer/dashboard/controller/buyer_dashboard_controller.dart';
import 'package:daalsetu/modules/buyer/dashboard/view/buyer_dashboard_view.dart';
import 'package:daalsetu/modules/buyer/offers/controller/buyer_offers_controller.dart';
import 'package:daalsetu/modules/buyer/offers/view/add_buyer_offer_view.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_offers_view.dart';
import 'package:daalsetu/modules/category/model/category_model.dart';
import 'package:daalsetu/modules/category/view/category_page.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Shop by Category" on the buyer dashboard: the tapped category's live offers; none: Post Requirement with
/// that category already chosen.
const _categories = [
  {'id': 1, 'category_name': 'Chana Dal', 'parent_id': null},
  {'id': 2, 'category_name': 'Kala Chana', 'parent_id': 1},
  {'id': 4, 'category_name': 'Toor Dal', 'parent_id': null},
];

Map<String, dynamic> _offer(int id, String title, int category, int root) => {
      'id': id,
      'title': title,
      'category': {'id': category, 'name': title},
      'root_category': {'id': root, 'name': 'Root'},
      'amount': '5000',
      'amount_unit': 'qtl',
      'remaining_quantity': '40.000',
      'quantity_unit': 'qtl',
      'is_active': true,
      'status': 'available',
      'can_submit_offer': true,
    };

http.Client _server({List<Map<String, dynamic>> offers = const [], List<int> approved = const [1, 2]}) =>
    MockClient((request) async {
      Object body = {'success': true, 'results': [], 'data': []};
      if (request.url.path == '/api/buyer-categories/') {
        body = {
          'success': true,
          'data': {
            'all_categories': _categories,
            'assigned_category_ids': approved,
            'approved_category_ids': approved,
            'pending_category_ids': approved.isEmpty ? [1] : [],
          },
        };
      } else if (request.url.path == '/api/products/' && request.url.queryParameters['live'] == '1') {
        body = offers;
      } else if (request.url.queryParameters['view'] == 'form_options') {
        body = {
          'success': true,
          'data': {
            'categories': [
              for (final row in _categories)
                if (approved.contains(row['id'])) row,
            ],
            'category_tree': [
              {
                'key': 'admin',
                'name': 'Admin',
                'children': [
                  {
                    'id': 1,
                    'name': 'Chana Dal',
                    'children': [
                      {'id': 2, 'name': 'Kala Chana', 'children': []},
                    ],
                  },
                ],
              },
            ],
            'structural_category_ids': [],
            'brands': [],
            'branches': [],
          },
        };
      }
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
    });

final _chana = CategoryModel(id: 1, categoryName: 'Chana Dal');

Future<void> _open(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(GetMaterialApp(home: page));
  await tester.pumpAndSettle();
}

class _Dashboard extends BuyerDashboardController {
  @override
  Future<void> fetchDashboardData({String? range}) async {}
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test'});
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(Get.reset);

  test('a category covers what is under it, and a requirement starts with its approved categories', () {
    final categories = [for (final row in _categories) CategoryModel.fromJson(row)];
    final whole = BuyerCategoryScope.of(1, categories, {1, 2});
    expect(whole.ids, {1, 2});
    expect(whole.requirementIds, [1]);
    // Only a sub-category is approved: the main category is just the way to it.
    expect(BuyerCategoryScope.of(1, categories, {2}).requirementIds, [2]);
    expect(BuyerCategoryScope.of(1, categories, {4}).requirementIds, isEmpty);
    expect(whole.holds(_offer(1, 'Kala', 2, 1)), isTrue);
    expect(whole.holds(_offer(2, 'Toor', 4, 4)), isFalse);
  });

  testWidgets('a category shows only its own live offers', (tester) async {
    await http.runWithClient(() async {
      await _open(tester, BuyerCategoryOffersView(category: _chana));
      expect(find.textContaining('Kala Chana Lot'), findsWidgets);
      expect(find.textContaining('Toor Lot'), findsNothing);
      expect(find.byKey(const Key('category-post-requirement')), findsNothing);
      expect(find.text('Submit Offer'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => _server(offers: [_offer(10, 'Kala Chana Lot', 2, 1), _offer(11, 'Toor Lot', 4, 4)]));
  });

  testWidgets('no offer: Post Requirement opens with the category chosen, and it can be changed', (tester) async {
    await http.runWithClient(() async {
      await _open(tester, BuyerCategoryOffersView(category: _chana));
      expect(find.text('No active offers'), findsOneWidget);

      await tester.tap(find.byKey(const Key('category-post-requirement')));
      await tester.pumpAndSettle();
      expect(tester.widget<AddBuyerOfferScreen>(find.byType(AddBuyerOfferScreen)).initialCategoryIds, [1]);
      final count = find.byKey(const Key('category-tree-count'));
      await tester.scrollUntilVisible(count, 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(count).data, '1 category selected');

      final clear = find.byKey(const Key('category-clear'));
      await tester.ensureVisible(clear);
      await tester.pumpAndSettle();
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(count).data, '0 categories selected');
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => _server(offers: [_offer(11, 'Toor Lot', 4, 4)]));
  });

  testWidgets('a category waiting for approval offers the category page, not a requirement', (tester) async {
    await http.runWithClient(() async {
      await _open(tester, BuyerCategoryOffersView(category: _chana));
      expect(find.text('Waiting for approval'), findsOneWidget);
      expect(find.byKey(const Key('category-post-requirement')), findsNothing);
      await tester.tap(find.byKey(const Key('category-view-categories')));
      await tester.pumpAndSettle();
      expect(find.byType(CategoryPageView), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => _server(approved: []));
  });

  testWidgets('tapping a category on the dashboard opens its offers', (tester) async {
    await http.runWithClient(() async {
      final dashboard = Get.put<BuyerDashboardController>(_Dashboard());
      Get.put<ProfileController>(ProfileController());
      dashboard.categories.assignAll([_chana]);
      dashboard.categoriesLoaded.value = true;
      await _open(
        tester,
        Scaffold(body: Builder(builder: (context) => BuyerDashboardView().buildCategoriesList(context))),
      );
      await tester.tap(find.byKey(const Key('shop-category-1')));
      await tester.pumpAndSettle();
      expect(find.byType(BuyerCategoryOffersView), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => _server());
  });
}
