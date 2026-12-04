import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/model/admin_record.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_record_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'access_token': 'dummy_token'}));
  tearDown(Get.reset);

  // The real Branch Master config without its detail URL (no network here): the list row is the detail.
  Future<void> pumpBranch(WidgetTester tester, Object isActive) async {
    final branches = AdminModules.byKey('branches');
    await tester.pumpWidget(GetMaterialApp(
      home: AdminRecordDetailScreen(
        config: AdminModuleConfig(
          key: branches.key,
          title: branches.title,
          icon: branches.icon,
          listEndpoint: branches.listEndpoint,
          titleKeys: branches.titleKeys,
          detailSections: branches.detailSections,
        ),
        record: AdminRecord({
          'id': 4,
          'location_name': 'Jhawar Contract Register',
          'branch_code': 'NAG251M',
          'state': 'Maharashtra',
          'city': 'Nagpur',
          'is_active': isActive,
        }),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('an active branch reads Active on its details, as it does in the list', (tester) async {
    await pumpBranch(tester, true);
    expect(find.text('Active'), findsWidgets);
    expect(find.text('Inactive'), findsNothing);
  });

  testWidgets('an inactive branch reads Inactive', (tester) async {
    await pumpBranch(tester, false);
    expect(find.text('Inactive'), findsOneWidget);
  });
}
