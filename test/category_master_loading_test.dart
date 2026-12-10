import 'dart:async';
import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/controller/admin_category_master_controller.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_category_master_screen.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Category Master while it loads: no false 0 counts, no waiting for the brands, and the last list at once
/// when the page is opened again.
void main() {
  late Completer<http.Response> tree;
  late Completer<http.Response> brands;
  late List<http.Request> patches;

  http.Response ok(Object data) => http.Response(
    jsonEncode({'success': true, 'data': data}),
    200,
    headers: {'content-type': 'application/json'},
  );

  Map<String, dynamic> node(int id, String name, String status) => {
    'id': id,
    'name': name,
    'level': 0,
    'parent_id': null,
    'status': status,
    'children': <dynamic>[],
    'brands': [
      {'id': 9, 'brand_name': 'Gold'},
    ],
  };
  final two = [node(1, 'Toor Dal', 'active'), node(2, 'Moong Dal', 'pending')];
  final gold = [
    {'id': 9, 'brand_name': 'Gold'},
  ];

  void waitAgain() {
    tree = Completer();
    brands = Completer();
  }

  setUp(() {
    Get.testMode = true;
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'admin'});
    AppPreferences.sessionVersion++; // Nothing kept from the test before.
    patches = [];
  });
  tearDown(() => Get.reset());

  Future<void> run(WidgetTester tester, Future<void> Function() body) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    waitAgain();
    await http.runWithClient(() async {
      await body();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5)); // The moving search hint ends its timer.
    }, () => MockClient((request) {
      if (request.method == 'PATCH') {
        patches.add(request);
        return Future.value(ok({}));
      }
      return request.url.path.contains('/tree/') ? tree.future : brands.future;
    }));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: AdminCategoryMasterScreen()));
    await settle(tester);
  }

  /// Leaves the page: the next opening makes a new controller, as in the app.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    Get.delete<AdminCategoryMasterController>(force: true);
    waitAgain();
  }

  testWidgets('no 0 counts while loading; a real 0 shows once loaded', (tester) async {
    await run(tester, () async {
      await open(tester);
      expect(find.text('0'), findsNothing);
      expect(find.textContaining('(0)'), findsNothing);
      expect(find.text('–'), findsNWidgets(5));
      expect(find.text('All (–)'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      tree.complete(ok(two));
      brands.complete(ok(gold));
      await settle(tester);
      expect(find.text('All (2)'), findsOneWidget);
      expect(find.text('Pending (1)'), findsOneWidget);
      expect(find.text('Rejected (0)'), findsOneWidget);
      expect(find.text('–'), findsNothing);
    });
  });

  testWidgets('the list shows without waiting for the brands', (tester) async {
    await run(tester, () async {
      await open(tester);
      tree.complete(ok(two));
      await settle(tester);
      expect(find.text('Toor Dal'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      brands.complete(ok(gold));
      await settle(tester);
    });
  });

  testWidgets('saving before the brands arrive keeps the brands of the category', (tester) async {
    await run(tester, () async {
      await open(tester);
      tree.complete(ok(two));
      await settle(tester);
      await tester.tap(find.text('Add Category'));
      await settle(tester);
      expect(find.text('Loading brands…'), findsOneWidget);
      expect(find.text('No brands selected.'), findsNothing);

      final controller = Get.find<AdminCategoryMasterController>();
      controller.openForm(category: controller.treeCategories.first);
      unawaited(controller.submitCategory());
      await settle(tester);
      expect(jsonDecode(patches.single.body)['brand_ids'], [9]);

      brands.complete(ok(gold));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Loading brands…'), findsNothing);
    });
  });

  testWidgets('opened again: the last list at once, then the new one', (tester) async {
    await run(tester, () async {
      await open(tester);
      tree.complete(ok(two));
      brands.complete(ok(gold));
      await settle(tester);
      await leave(tester);

      await open(tester);
      expect(find.text('All (2)'), findsOneWidget);
      expect(find.text('Toor Dal'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      tree.complete(ok([node(1, 'Toor Dal', 'active')]));
      brands.complete(ok(gold));
      await settle(tester);
      expect(find.text('All (1)'), findsOneWidget);
      expect(find.text('Moong Dal'), findsNothing);
    });
  });

  testWidgets('another login never sees the last list, even one that arrives late', (tester) async {
    await run(tester, () async {
      await open(tester);
      AppPreferences.sessionVersion++; // Signed out while it was loading.
      tree.complete(ok(two));
      brands.complete(ok(gold));
      await settle(tester);
      await leave(tester);

      await open(tester);
      expect(find.text('Toor Dal'), findsNothing);
      expect(find.text('All (–)'), findsOneWidget);
      tree.complete(ok(two));
      brands.complete(ok(gold));
      await settle(tester);
    });
  });

  testWidgets('Approve Category: Cancel is on the left, Approve on the right', (tester) async {
    await run(tester, () async {
      await open(tester);
      tree.complete(ok(two));
      brands.complete(ok(gold));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('category-approve-2')));
      await settle(tester);
      final cancel = tester.getRect(find.widgetWithText(OutlinedButton, 'Cancel'));
      final approve = tester.getRect(find.byKey(const ValueKey('category-approve-confirm')));
      expect(cancel.right, lessThan(approve.left));
      expect(cancel.size, approve.size);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
    });
  });

  testWidgets('a failed load offers Retry, not an empty list', (tester) async {
    await run(tester, () async {
      await open(tester);
      tree.complete(http.Response(jsonEncode({'success': false}), 200));
      brands.complete(ok(gold));
      await settle(tester);
      expect(find.text('No categories found.'), findsNothing);
      expect(find.text('Could not load the categories.'), findsOneWidget);

      waitAgain();
      tree.complete(ok(two));
      brands.complete(ok(gold));
      await tester.tap(find.text('Retry'));
      await settle(tester);
      expect(find.text('Toor Dal'), findsOneWidget);
    });
  });
}
