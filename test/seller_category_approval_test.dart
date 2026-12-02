import 'package:daalsetu/modules/seller/categories/controller/seller_category_controller.dart';
import 'package:daalsetu/modules/seller/categories/model/category_dashboard_model.dart';
import 'package:daalsetu/modules/seller/categories/model/seller_category_model.dart';
import 'package:daalsetu/modules/seller/categories/view/seller_category_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Offline extends SellerCategoryController {
  final resubmitted = <int>[];

  @override
  Future<void> fetchAllData() async {}

  @override
  Future<void> fetchBrands() async {}

  @override
  Future<void> resubmitCategory(int id) async => resubmitted.add(id);
}

CategoryTreeModel _node(int id, String name, String status, {String reason = '', bool mine = true}) =>
    CategoryTreeModel(
      id: id,
      name: name,
      level: 0,
      status: status,
      rejectionReason: reason,
      isMine: mine,
      childrenCount: 0,
      hasChildren: false,
      brands: const [],
      children: const [],
    );

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'user_role': 'seller'});
  });
  tearDown(Get.reset);

  Future<_Offline> open(WidgetTester tester) async {
    final controller = Get.put<SellerCategoryController>(_Offline()) as _Offline;
    controller.isLoading.value = false;
    controller.dashboardData.value = CategoryDashboardModel(total: 2, root: 2, active: 0, pending: 1, sub: 0);
    controller.categoryTree.assignAll([
      _node(1, 'Toor Dal', 'rejected', reason: 'Name unclear'),
      _node(2, 'Moong Dal', 'rejected', reason: 'Not yours', mine: false),
      _node(3, 'Chana', 'pending'),
    ]);
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GetMaterialApp(home: SellerCategoryView()));
    await tester.pump();
    return controller;
  }

  testWidgets('a rejected category shows its reason and can be resubmitted; others cannot', (tester) async {
    final controller = await open(tester);
    expect(find.byKey(const Key('category-rejection-1')), findsOneWidget);
    expect(find.text('Reason: Name unclear'), findsOneWidget);
    expect(find.byKey(const Key('category-resubmit-1')), findsOneWidget);
    expect(find.byKey(const Key('category-resubmit-2')), findsNothing); // not the seller's own
    expect(find.byKey(const Key('category-resubmit-3')), findsNothing); // pending, nothing to resubmit

    await tester.tap(find.byKey(const Key('category-resubmit-1')));
    await tester.pump();
    expect(controller.resubmitted, [1]);
  });

  testWidgets('subcategory boxes: add, remove, blanks and duplicates are left out', (tester) async {
    final controller = await open(tester);
    controller.resetAddForm();
    expect(controller.subcategoryControllers.length, 1);
    controller.addSubcategoryField();
    controller.addSubcategoryField();
    controller.subcategoryControllers[0].text = 'Kali Toor';
    controller.subcategoryControllers[1].text = 'kali toor';
    controller.subcategoryControllers[2].text = '  Fatak Toor ';
    expect(controller.subcategoryNames, ['Kali Toor', 'Fatak Toor']);
    controller.removeSubcategoryField(0);
    expect(controller.subcategoryNames, ['kali toor', 'Fatak Toor']); // the duplicate counts once its twin is gone
  });
}
