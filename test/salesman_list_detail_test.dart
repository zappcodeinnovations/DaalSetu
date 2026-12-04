import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/model/admin_record.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_module_list_screen.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_record_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({'access_token': 'dummy_token'});
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  testWidgets('Salesman list: each salesman as a slip with a status pill, no static subtitle', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final rows = [
      {
        'id': 7,
        'name': 'Prem Verma',
        'status': 'active',
        'mobile': '1473692580',
        'email': 'prem@example.com',
        'roles': [
          {'id': 1, 'name': 'hr'},
        ],
        'company': 'shree balaji',
      },
      {'id': 8, 'name': 'Subas Min', 'status': 'deactivated', 'mobile': '9400000051', 'roles': <dynamic>[], 'company': ''},
    ];
    await http.runWithClient(() async {
      await tester.pumpWidget(const GetMaterialApp(home: AdminModuleListScreen(moduleKey: 'salesman', showAdminDrawer: false)));
      await tester.pumpAndSettle();

      expect(find.text('Salesman'), findsOneWidget);
      expect(find.text('Directory & operational management'), findsNothing);
      expect(find.byKey(const Key('admin-record-7')), findsOneWidget);
      expect(find.text('Prem Verma'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('admin-record-7')), matching: find.text('Active')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('admin-record-8')), matching: find.text('Deactivated')), findsOneWidget);
      expect(find.text('hr'), findsOneWidget);
      // A salesman with no roles or company has no empty rows.
      expect(find.descendant(of: find.byKey(const Key('admin-record-8')), matching: find.text('Roles')), findsNothing);
      expect(find.descendant(of: find.byKey(const Key('admin-record-8')), matching: find.text('Company')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient((request) async {
      return http.Response(jsonEncode({'success': true, 'results': rows}), 200, headers: {'content-type': 'application/json'});
    }));
  });

  testWidgets('Salesman details show only the fields that hold data', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final salesman = AdminModules.byKey('salesman');
    await tester.pumpWidget(GetMaterialApp(
      home: AdminRecordDetailScreen(
        // The real config without its detail URL (no network here): the list row is the detail.
        config: AdminModuleConfig(
          key: salesman.key,
          title: salesman.title,
          icon: salesman.icon,
          listEndpoint: salesman.listEndpoint,
          titleKeys: salesman.titleKeys,
          detailSections: salesman.detailSections,
          customActions: salesman.customActions,
        ),
        record: const AdminRecord({
          'id': 8,
          'name': 'Subas Min',
          'mobile': '9400000051',
          'email': 'subas@example.com',
          'status': 'deactivated',
          'suspension_reason': null,
          'parent_admin': 'Wilderness Test',
          'company': 'Wilderness Test',
          'branch': 'AMR158M (AMA462M)',
          'roles': <dynamic>[],
          'date_joined': '2026-10-12T08:52:00Z',
          'last_login': null,
        }),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Salesman Details'), findsOneWidget);
    expect(find.text('Inspect catalog record fields & metadata'), findsNothing);
    expect(find.text('Not Available'), findsNothing);
    expect(find.text('Suspension Reason'), findsNothing);
    expect(find.text('Roles'), findsNothing);
    expect(find.text('Last Login'), findsNothing);
    expect(find.text('Subas Min'), findsOneWidget);
    expect(find.text('Deactivated'), findsOneWidget);
    expect(find.text('Joined'), findsOneWidget);
    // The date reads on one line.
    expect(find.textContaining('12 Oct 2026, '), findsOneWidget);
    // Activate is the decision (solid green), Permissions an outlined button.
    expect(find.widgetWithText(ElevatedButton, 'Activate'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Permissions'), findsOneWidget);
  });

  testWidgets('a section with no data at all is left out', (tester) async {
    final salesman = AdminModules.byKey('salesman');
    await tester.pumpWidget(GetMaterialApp(
      home: AdminRecordDetailScreen(
        config: AdminModuleConfig(
          key: salesman.key,
          title: salesman.title,
          icon: salesman.icon,
          listEndpoint: salesman.listEndpoint,
          titleKeys: salesman.titleKeys,
          detailSections: salesman.detailSections,
        ),
        record: const AdminRecord({'id': 9, 'name': 'Asha Rao', 'status': 'active'}),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Assignment'), findsNothing);
    expect(find.text('Activity'), findsNothing);
  });
}
