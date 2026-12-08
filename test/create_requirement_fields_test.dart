import 'dart:convert';
import 'package:daalsetu/modules/buyer/offers/view/add_buyer_offer_view.dart';
import 'package:daalsetu/modules/category/view/category_page.dart';
import 'package:daalsetu/widgets/category_tree_picker.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The requirement form options the server sends: Default (admin) categories, then a seller city.
const _tree = [
  {
    'key': 'admin',
    'name': 'Admin / Super Admin Categories',
    'children': [
      {
        'id': 1,
        'name': 'Chana Dal',
        'children': [
          {'id': 2, 'name': 'Kala Chana', 'children': []},
          {'id': 3, 'name': 'Pila Chana', 'children': []},
        ],
      },
    ],
  },
  {
    'key': 'city:NAG',
    'name': 'Nagpur (NAG)',
    'children': [
      {
        'key': 'seller:7',
        'seller_id': 7,
        'name': 'Seller Co',
        'children': [
          {'id': 4, 'name': 'Toor Dal', 'children': []},
        ],
      },
    ],
  },
];

Map<String, dynamic> _options({bool approved = true}) => {
      'categories': approved
          ? [
              {'id': 1, 'category_name': 'Chana Dal'},
              {'id': 2, 'category_name': 'Kala Chana'},
              {'id': 3, 'category_name': 'Pila Chana'},
              {'id': 4, 'category_name': 'Toor Dal'},
            ]
          : [],
      'category_tree': approved ? _tree : [],
      'structural_category_ids': [],
      'branches': [
        {'id': 5, 'location_name': 'Nagpur'},
      ],
    };

http.Client _server({bool approved = true, List<int> pending = const [], void Function(Map<String, dynamic>)? onPost}) =>
    MockClient((request) async {
      if (request.method == 'POST') {
        expect(request.url.path, '/api/rfqs/create/');
        onPost?.call(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'success': true}), 201);
      }
      if (request.url.queryParameters['view'] == 'form_options') {
        final ids = (request.url.queryParameters['category_ids'] ?? '').split(',');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              ..._options(approved: approved),
              'brands': ids.contains('1')
                  ? [
                      {'id': 9, 'brand_name': 'Tata'},
                    ]
                  : [],
            },
          }),
          200,
        );
      }
      if (request.url.path == '/api/buyer-categories/') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'all_categories': [
                {'id': 1, 'category_name': 'Chana Dal'},
              ],
              'assigned_category_ids': [],
              'approved_category_ids': [],
              'pending_category_ids': pending,
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'success': true, 'results': [], 'data': []}), 200);
    });

Future<void> _openForm(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    GetMaterialApp(
      home: Scaffold(
        body: TextButton(
          onPressed: () => Get.to(() => const AddBuyerOfferScreen()),
          child: const Text('Create'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Create'));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, String hint, String value) async {
  final field = find.byWidgetPredicate((widget) => widget is TextField && widget.decoration?.hintText == hint);
  FocusManager.instance.primaryFocus?.unfocus();
  await _scrollTo(tester, field);
  await tester.enterText(field, value);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({'access_token': 'test'}));
  tearDown(Get.reset);

  testWidgets('post requirement: categories in steps, brands come with them, delivery period, no bags / packing / remark',
      (tester) async {
    Map<String, dynamic>? submitted;
    await http.runWithClient(() async {
      await _openForm(tester);
      // Laid out like Create Offer.
      expect(find.text('Category & Brand'), findsOneWidget);
      expect(find.text('Price & Quantity'), findsOneWidget);
      expect(find.text('Delivery & Validity'), findsOneWidget);
      for (final gone in ['Packing (kg)', 'Bags', 'Remark (Optional)', 'Delivery Terms (Optional)']) {
        expect(find.text(gone), findsNothing);
      }

      // Category step: the Default categories only until a city is chosen.
      await _scrollTo(tester, find.byKey(const Key('category-field-0')));
      await tester.tap(find.byKey(const Key('category-field-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('category-option-1')), findsOneWidget);
      expect(find.byKey(const Key('category-option-4')), findsNothing);
      await tester.tap(find.byKey(const Key('category-option-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-sheet-done')));
      await tester.pumpAndSettle();

      // The brand mapped to Chana Dal comes ticked.
      final brand = find.byKey(const Key('requirement-brand-9'));
      await _scrollTo(tester, brand);
      expect(tester.widget<FilterChip>(brand).selected, isTrue);

      await _fill(tester, 'Target Price *', '5000');
      await _fill(tester, 'Quantity *', '10');
      await _scrollTo(tester, find.text('From: '));
      await tester.tap(find.text('From: '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // The description is the last section of the form.
      await _fill(tester, 'Detailed Description (optional)', 'Detailed requirement');
      final post = find.byKey(const Key('post-requirement-button'));
      await _scrollTo(tester, post);
      await tester.tap(post);
      await tester.pumpAndSettle();

      final today = DeliveryPeriodPicker.apiDate(DateTime.now());
      expect(submitted, isNotNull);
      expect(submitted!['description'], 'Detailed requirement');
      expect(submitted!['category_ids'], [1]);
      expect(submitted!['brand_ids'], [9]);
      expect(double.parse('${submitted!['required_quantity']}'), 10);
      expect(double.parse('${submitted!['target_price']}'), 5000);
      expect(submitted!['delivery_from'], today);
      expect(submitted!['delivery_to'], today);
      expect(submitted!['expiry_days'], '7');
      expect(submitted!['target_branches'], [5]);
      for (final gone in ['packing_weight_kg', 'required_bag_count', 'buyer_remark', 'delivery_terms']) {
        expect(submitted!.containsKey(gone), isFalse, reason: gone);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => _server(onPost: (body) => submitted = body));
  });

  testWidgets('the total and the equivalents sit under their fields; a chip switches the unit', (tester) async {
    await http.runWithClient(() async {
      await _openForm(tester);
      await _fill(tester, 'Target Price *', '120');
      await _fill(tester, 'Quantity *', '1200');

      final price = find.byKey(const Key('requirement-price-field'));
      final total = find.byKey(const Key('requirement-price-summary'));
      final quantity = find.byKey(const Key('requirement-quantity-field'));
      await _scrollTo(tester, quantity);
      expect(tester.widget<Text>(total).data, 'Total: \u20B91,44,000');
      expect(tester.getTopLeft(total).dy, greaterThan(tester.getTopLeft(price).dy));
      expect(tester.getTopLeft(total).dy, lessThan(tester.getTopLeft(quantity).dy));
      expect(find.text('= \u20B91,200 / TON'), findsOneWidget);
      expect(find.text('= \u20B91.2 / KG'), findsOneWidget);

      final inTons = find.byKey(const Key('qty-unit-ton'));
      await _scrollTo(tester, inTons);
      expect(tester.getTopLeft(inTons).dy, greaterThan(tester.getTopLeft(quantity).dy));
      await tester.tap(inTons);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('qty-unit-qtl')), findsOneWidget);
      expect(tester.widget<Text>(total).data, 'Equivalent: \u20B91,200 per TON  \u00B7  Total: \u20B91,44,000');
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => _server());
  });

  testWidgets('no approved category: the page says so first, with a button to the categories, and no form',
      (tester) async {
    await http.runWithClient(() async {
      await _openForm(tester);
      expect(find.byKey(const Key('no-approved-categories')), findsOneWidget);
      expect(find.text("You don't have any category"), findsOneWidget);
      expect(find.byKey(const Key('post-requirement-button')), findsNothing);
      expect(find.text('Price & Quantity'), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, 'Select Category'));
      await tester.pumpAndSettle();
      expect(find.byType(CategoryPageView), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => _server(approved: false));
  });

  testWidgets('categories waiting for approval say that instead', (tester) async {
    await http.runWithClient(() async {
      await _openForm(tester);
      expect(find.text('Your categories are waiting for approval'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'View Categories'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => _server(approved: false, pending: [1]));
  });

  testWidgets('a form that cannot be read is not reported as "no category"', (tester) async {
    await http.runWithClient(() async {
      await _openForm(tester);
      expect(find.byKey(const Key('requirement-load-error')), findsOneWidget);
      expect(find.byKey(const Key('no-approved-categories')), findsNothing);
      expect(find.byKey(const Key('requirement-retry')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => MockClient((request) async => http.Response(jsonEncode({'message': 'Server down'}), 400)));
  });

  testWidgets('category steps: city adds its categories, Select all, a parent opens its subcategories, untick clears',
      (tester) async {
    var selected = <int>{};
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            child: CategoryTreePicker(
              groups: CategoryTreeNode.groupsFrom(_tree),
              selected: selected,
              // Chana Dal itself cannot be picked (e.g. already approved); its subcategories can.
              disabled: const {1},
              badges: const {1: 'Approved'},
              onChanged: (next) => setState(() => selected = next),
            ),
          ),
        ),
      ),
    ));

    Future<void> pick(String field, List<String> options, {bool all = false}) async {
      await tester.tap(find.byKey(Key('category-field-$field')));
      await tester.pumpAndSettle();
      if (all) await tester.tap(find.byKey(const Key('category-select-all')));
      for (final option in options) {
        await tester.tap(find.byKey(Key('category-option-$option')));
        await tester.pumpAndSettle();
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-sheet-done')));
      await tester.pumpAndSettle();
    }

    await pick('city', ['city:NAG']);
    // Category step: Default Chana Dal and Nagpur's Toor Dal; Select all takes Toor Dal and opens Chana Dal.
    await pick('0', [], all: true);
    expect(selected, {4});
    expect(find.textContaining('Kala Chana'), findsNothing);
    await pick('1', [], all: true);
    expect(selected, {2, 3, 4});
    expect(find.text('3 categories selected'), findsOneWidget);

    // Untick the city: its categories go.
    await pick('city', ['city:NAG']);
    expect(selected, {2, 3});
    // Untick Chana Dal: everything under it goes.
    await pick('0', ['1']);
    expect(selected, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
