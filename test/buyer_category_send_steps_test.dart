import 'package:daalsetu/modules/category/controller/category_controller.dart';
import 'package:daalsetu/modules/category/model/category_model.dart';
import 'package:daalsetu/modules/category/model/my_category_model.dart';
import 'package:daalsetu/modules/category/view/category_page.dart';
import 'package:daalsetu/widgets/category_tree_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Fake extends CategoryController {
  List<int> sent = [];

  @override
  Future<void> fetchCategories() async {}

  @override
  Future<bool> sendForApproval({List<int>? categoryIds, String? categoryName, String? note}) async {
    sent = categoryIds ?? [];
    return true;
  }
}

void main() {
  setUp(Get.reset);
  tearDown(Get.reset);

  _Fake setUpController() {
    final controller = _Fake();
    Get.put<CategoryController>(controller);
    controller.systemCategories.assignAll([
      for (final (id, name) in const [(1, 'Chana Dal'), (2, 'Kala Chana'), (3, 'Pila Chana'), (4, 'Toor Dal'), (5, 'Moong Dal')])
        CategoryModel.fromJson({'id': id, 'category_name': name, 'status': 'active'}),
    ]);
    controller.approvedIds.addAll({1, 2, 3});
    controller.assignedIds.add(1);
    // The server leaves the approved ones (Chana Dal and its subcategories) out of the New Categories tree.
    controller.requestTree.assignAll(CategoryTreeNode.groupsFrom([
      {
        'key': 'admin',
        'name': 'Admin / Super Admin Categories',
        'children': [
          {'id': 5, 'name': 'Moong Dal', 'children': []},
        ],
      },
      {
        'key': 'city:NAG',
        'name': 'Nagpur (NAG)',
        'children': [
          {
            'key': 'seller:7',
            'name': 'Seller Co',
            'children': [
              {'id': 4, 'name': 'Toor Dal', 'children': []},
            ],
          },
        ],
      },
    ]));
    controller.approvedCategories.assignAll([
      const MyCategoryRow(id: 1, name: 'Chana Dal', status: 'active', ownerType: 'admin'),
      const MyCategoryRow(id: 2, name: 'Kala Chana', parentId: 1, status: 'active', ownerType: 'admin'),
      const MyCategoryRow(id: 3, name: 'Pila Chana', parentId: 1, status: 'active', ownerType: 'admin'),
    ]);
    controller.hasMyCategories.value = true;
    return controller;
  }

  testWidgets('New Categories: the dropdowns hold only categories not asked for yet; the picked ones are sent',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final controller = setUpController();

    await tester.pumpWidget(const GetMaterialApp(home: CategoryPageView()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('New Categories'), findsOneWidget);
    expect(find.text('Send Categories for Approval'), findsOneWidget);
    expect(find.byKey(const Key('category-field-city')), findsOneWidget);

    // Default categories: only Moong Dal - the approved Chana Dal is not offered at all.
    await tester.tap(find.byKey(const Key('category-field-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-option-5')), findsOneWidget);
    expect(find.byKey(const Key('category-option-1')), findsNothing);
    await tester.tap(find.byKey(const Key('category-sheet-done')));
    await tester.pumpAndSettle();

    // A seller city brings its new categories.
    await tester.tap(find.byKey(const Key('category-field-city')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-option-city:NAG')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-sheet-done')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-field-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-option-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-sheet-done')));
    await tester.pumpAndSettle();

    expect(find.text('SEND FOR APPROVAL (1)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('send-approval-button')));
    await tester.pump();
    expect(controller.sent, [4]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Approved: the approved categories as a tree of cards, like the seller\'s Categories', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    setUpController();

    await tester.pumpWidget(const GetMaterialApp(home: CategoryPageView()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Approved'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('approved-category-1')), findsOneWidget);
    expect(find.text('Main Category · 2 sub-categories'), findsOneWidget);
    expect(find.byKey(const Key('approved-category-2')), findsOneWidget); // expanded: a short list
    expect(find.text('Status: APPROVED'), findsNWidgets(3));
    // No send button here.
    expect(find.byKey(const Key('send-approval-button')), findsNothing);

    // The search keeps a match and the categories above it.
    await tester.enterText(find.byType(TextField), 'pila');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('approved-category-3')), findsOneWidget);
    expect(find.byKey(const Key('approved-category-2')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nothing left to ask for: New Categories says so, without a send button', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final controller = setUpController();
    controller.requestTree.clear();

    await tester.pumpWidget(const GetMaterialApp(home: CategoryPageView()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('no-new-categories')), findsOneWidget);
    expect(find.byKey(const Key('send-approval-button')), findsNothing);
    expect(find.byKey(const Key('category_send_for_approval')), findsNothing);

    await tester.tap(find.text('View Approved Categories'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('approved-category-1')), findsOneWidget);
  });
}
