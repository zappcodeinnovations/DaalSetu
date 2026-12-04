import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/controller/drawer_controller.dart' as admin;
import 'package:daalsetu/modules/admin_catalog/view/admin_drawer.dart';
import 'package:daalsetu/modules/seller/company/model/seller_company_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The side menu names the user's primary company, in full.
const _long = 'Shree Ganesh Dal Mill And Agro Commodities Trading Private Limited';

Map<String, dynamic> _company(int id, String name, {bool primary = false, String status = 'approved'}) =>
    {
      'id': id,
      'legal_name': name,
      'is_primary': primary,
      'approval_status': status,
      'created_at': '2026-12-01T10:00:00Z',
      'updated_at': '2026-12-01T10:00:00Z',
    };

SellerCompanyModel _model(Map<String, dynamic> json) => SellerCompanyModel.fromJson(json);

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'user_role': 'seller', 'access_token': 'test-token'});
  });
  tearDown(Get.reset);

  test('the primary company first, approved before waiting, never a rejected one', () {
    String pick(List<Map<String, dynamic>> rows) =>
        admin.DrawerController.primaryCompanyName(rows.map(_model).toList());
    expect(pick([]), '');
    expect(pick([_company(1, 'Second Traders'), _company(2, 'Main Mill', primary: true)]), 'Main Mill');
    expect(
      pick([_company(1, 'Second Traders'), _company(2, 'Main Mill', primary: true, status: 'rejected')]),
      'Second Traders',
    );
    expect(
      pick([_company(1, 'Waiting Co', primary: true, status: 'pending'), _company(2, 'Approved Co')]),
      'Waiting Co',
    );
  });

  testWidgets('a long company name shows whole, on more lines, never ending in "..."', (tester) async {
    tester.view.physicalSize = const Size(450, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final client = MockClient((request) async {
      if (request.url.path == '/api/company/') {
        return http.Response(jsonEncode([_company(1, 'Other Co'), _company(2, _long, primary: true)]), 200);
      }
      return http.Response('{}', 200);
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            drawer: const AdminDrawer(activeKey: 'dashboard'),
            body: Builder(
              builder: (context) => TextButton(onPressed: () => Scaffold.of(context).openDrawer(), child: const Text('Open')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final name = find.byKey(const Key('drawer-company-name'));
      final text = tester.widget<Text>(name);
      expect(text.data, _long);
      expect(text.maxLines, isNull);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      final paragraph = tester.renderObject<RenderParagraph>(find.descendant(of: name, matching: find.byType(RichText)));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.getSize(name).height, greaterThan(30), reason: 'the name wraps instead of being cut');
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => client);
  });
}
