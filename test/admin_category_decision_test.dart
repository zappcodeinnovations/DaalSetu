import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/view/admin_category_master_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Category Master for the admin: Approve / Reject (a reason is mandatory) right in the list, who sent the
/// request and when, and Approved / Pending / Rejected tabs with counts - the same as the web.
void main() {
  setUp(() {
    Get.testMode = true;
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'admin'});
  });
  tearDown(() => Get.reset());

  Map<String, dynamic> node(
    int id,
    String name,
    String status, {
    int level = 0,
    int? parentId,
    String reason = '',
    String seller = '',
    String submitted = '',
    List<Map<String, dynamic>> children = const [],
    List<Map<String, dynamic>> brands = const [],
  }) => {
    'id': id,
    'name': name,
    'level': level,
    'parent_id': parentId,
    'image': null,
    'status': status,
    'rejection_reason': reason,
    'is_mine': false,
    'seller': seller,
    'submitted_at': submitted,
    'can_edit': true,
    'children_count': children.length,
    'has_children': children.isNotEmpty,
    'brands': brands,
    'children': children,
  };

  List<Map<String, dynamic>> tree({bool decided = false}) => [
    node(1, 'Toor Dal', 'active'),
    node(
      2,
      'Masoor Dal',
      decided ? 'rejected' : 'pending',
      seller: 'Sharma Traders',
      submitted: '02 Dec 2026, 10:15 AM',
      reason: decided ? 'Name unclear' : '',
      children: [
        node(3, 'Small', decided ? 'rejected' : 'pending', level: 1, parentId: 2),
      ],
    ),
    node(4, 'Moong Dal', 'rejected', reason: 'Add the grade', seller: 'Verma Agro', submitted: '01 Dec 2026, 09:00 AM'),
  ];

  Future<List<http.Request>> pumpScreen(WidgetTester tester, Future<void> Function(List<http.Request> posts) body) async {
    final posts = <http.Request>[];
    var decided = false;
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await http.runWithClient(() async {
      await tester.pumpWidget(const GetMaterialApp(home: AdminCategoryMasterScreen()));
      await tester.pumpAndSettle();
      await body(posts);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient((request) async {
      if (request.method == 'POST') {
        posts.add(request);
        decided = true;
        return http.Response(jsonEncode({'success': true, 'message': 'done'}), 200, headers: {'content-type': 'application/json'});
      }
      final data = request.url.path.contains('/tree/') ? tree(decided: decided) : <dynamic>[];
      return http.Response(jsonEncode({'success': true, 'data': data}), 200, headers: {'content-type': 'application/json'});
    }));
    return posts;
  }

  testWidgets('tabs show the counts, a pending request shows who sent it and when', (tester) async {
    await pumpScreen(tester, (_) async {
      expect(find.text('All (4)'), findsOneWidget);
      expect(find.text('Approved (1)'), findsOneWidget);
      expect(find.text('Pending (2)'), findsOneWidget);
      expect(find.text('Rejected (1)'), findsOneWidget);
      expect(find.text('Sent by Sharma Traders'), findsOneWidget);
      expect(find.text('Submitted 02 Dec 2026, 10:15 AM'), findsOneWidget);
      // The decision is on the request (the main category), not on each subcategory sent with it.
      expect(find.byKey(const ValueKey('category-approve-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('category-reject-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('category-approve-3')), findsNothing);
      // A rejected category shows its reason.
      expect(find.text('Rejected: Add the grade'), findsOneWidget);
      // A category that is already approved has nothing to decide.
      expect(find.byKey(const ValueKey('category-approve-1')), findsNothing);
    });
  });

  testWidgets('the Pending tab lists only what waits for a decision', (tester) async {
    await pumpScreen(tester, (_) async {
      await tester.tap(find.byKey(const ValueKey('category-tab-pending')));
      await tester.pumpAndSettle();
      expect(find.text('Masoor Dal'), findsOneWidget);
      expect(find.text('Toor Dal'), findsNothing);
      expect(find.text('Moong Dal'), findsNothing);
    });
  });

  testWidgets('Reject needs a reason, then it is sent and the list refreshes', (tester) async {
    final posts = await pumpScreen(tester, (posts) async {
      await tester.tap(find.byKey(const ValueKey('category-reject-2')));
      await tester.pumpAndSettle();

      // No reason: the dialog stays and nothing is sent.
      await tester.tap(find.byKey(const ValueKey('category-reject-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Please give a reason for rejecting the category.'), findsOneWidget);
      expect(posts, isEmpty);

      await tester.enterText(find.byKey(const ValueKey('category-reject-reason')), 'Name unclear');
      await tester.tap(find.byKey(const ValueKey('category-reject-confirm')));
      await tester.pumpAndSettle();

      // The list is read again: the request is now rejected and shows the reason.
      expect(find.text('Rejected: Name unclear'), findsOneWidget);
      expect(find.byKey(const ValueKey('category-reject-2')), findsNothing);
      expect(find.text('Rejected (3)'), findsOneWidget);
    });
    expect(posts, hasLength(1));
    expect(posts.single.url.path, '/api/categories/2/decision/');
    expect(jsonDecode(posts.single.body), {'action': 'reject', 'reason': 'Name unclear'});
  });

  testWidgets('Approve asks first, then sends the decision', (tester) async {
    final posts = await pumpScreen(tester, (posts) async {
      await tester.tap(find.byKey(const ValueKey('category-approve-2')));
      await tester.pumpAndSettle();
      expect(find.text('Approve Category?'), findsOneWidget);
      expect(posts, isEmpty);
      await tester.tap(find.byKey(const ValueKey('category-approve-confirm')));
      await tester.pumpAndSettle();
    });
    expect(posts, hasLength(1));
    expect(posts.single.url.path, '/api/categories/2/decision/');
    expect(jsonDecode(posts.single.body), {'action': 'approve'});
  });
}
