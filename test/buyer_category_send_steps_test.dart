import 'package:daalsetu/modules/category/controller/category_controller.dart';
import 'package:daalsetu/modules/category/model/category_model.dart';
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

  testWidgets('send for approval: City -> Category steps like Create Offer; approved ones are marked, the rest are sent',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final controller = _Fake();
    Get.put<CategoryController>(controller);
    controller.systemCategories.assignAll([
      for (final (id, name) in const [(1, 'Chana Dal'), (2, 'Kala Chana'), (3, 'Pila Chana'), (4, 'Toor Dal')])
        CategoryModel.fromJson({'id': id, 'category_name': name, 'status': 'active'}),
    ]);
    controller.categoryTree.assignAll(CategoryTreeNode.groupsFrom([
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
            'name': 'Seller Co',
            'children': [
              {'id': 4, 'name': 'Toor Dal', 'children': []},
            ],
          },
        ],
      },
    ]));
    controller.approvedIds.addAll({1, 2, 3});

    await tester.pumpWidget(const GetMaterialApp(home: CategoryPageView()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Send Categories for Approval'), findsOneWidget);
    expect(find.text('3 Approved'), findsOneWidget);
    expect(find.byKey(const Key('category-field-city')), findsOneWidget);

    // Chana Dal (Default) is approved already: marked and not tickable.
    await tester.tap(find.byKey(const Key('category-field-0')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('category-option-1')), matching: find.text('Approved')),
        findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byKey(const Key('category-option-1'))).onChanged, isNull);
    await tester.tap(find.byKey(const Key('category-sheet-done')));
    await tester.pumpAndSettle();

    // A seller city brings its categories.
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
    await tester.tap(find.text('SEND FOR APPROVAL (1)'));
    await tester.pump();
    expect(controller.sent, [4]);
    expect(tester.takeException(), isNull);
  });
}
