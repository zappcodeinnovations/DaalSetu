import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/model/admin_record.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_record_detail_screen.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Category Requests Details: every field sits in its own box, as in the QA layout. The details page is shared
/// by the other admin modules, which keep their rows.
Future<void> _open(WidgetTester tester, String key, Map<String, dynamic> data,
    {bool dark = false, Size size = const Size(360, 1400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final real = AdminModules.byKey(key);
  await tester.pumpWidget(MaterialApp(
    theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
    home: AdminRecordDetailScreen(
      // The real config without its detail URL: the list row is the detail (no network in a widget test).
      config: AdminModuleConfig(
        key: real.key,
        title: real.title,
        icon: real.icon,
        listEndpoint: real.listEndpoint,
        titleKeys: real.titleKeys,
        detailSections: real.detailSections,
        customActions: real.customActions,
      ),
      record: AdminRecord(data),
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

Map<String, dynamic> _request({String status = 'pending', List<dynamic>? categories}) => {
      'id': 5,
      'status': status,
      'categories': categories ??
          [
            {'id': 1, 'name': 'Polished Toor Daaal', 'path': 'Toor Daal / Polished Toor Daaal'},
            {'id': 2, 'name': 'organic toor daal', 'path': 'Toor Daal / organic toor daal'},
          ],
      'request_note': 'Buyer requested category approval.',
      'requested_at': '2026-12-08T17:28:00',
      'buyer': {'name': 'Mariegold farm', 'mobile': '1234567891'},
      if (status != 'pending') 'reviewed_by': 'Prem',
    };

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'access_token': 'dummy_token'}));

  Rect box(WidgetTester tester, String key) => tester.getRect(find.byKey(Key('request-box-$key')));

  for (final dark in [false, true]) {
    testWidgets('fields sit in boxes; status and date side by side (${dark ? 'dark' : 'light'})', (tester) async {
      await _open(tester, 'category_requests', _request(), dark: dark);
      final status = box(tester, 'status'), at = box(tester, 'requested_at');
      expect(status.top, at.top);
      expect(status.height, at.height);
      expect(status.right, lessThan(at.left));
      final categories = box(tester, 'categories'), note = box(tester, 'request_note');
      expect(categories.left, status.left);
      expect(categories.right, at.right);
      expect(categories.top, greaterThan(status.bottom));
      expect(note.top, greaterThan(categories.bottom));

      // One category on each line, under the label.
      final first = tester.getTopLeft(find.text('Polished Toor Daaal'));
      final second = tester.getTopLeft(find.text('organic toor daal'));
      expect(first.dx, second.dx);
      expect(second.dy, greaterThan(first.dy));

      expect(find.text('Mariegold farm'), findsOneWidget);
      expect(find.ancestor(of: find.text('1234567891'), matching: find.byType(InkWell)), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Approve'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Reject'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a decided request shows its review; nothing is shown for missing fields', (tester) async {
    await _open(tester, 'category_requests', _request(status: 'approved')..remove('request_note'));
    expect(find.text('Prem'), findsOneWidget);
    expect(find.byKey(const Key('request-box-request_note')), findsNothing);
    expect(find.widgetWithText(ElevatedButton, 'Approve'), findsNothing);
  });

  testWidgets('a pending request has no empty Review part; deleted categories keep their message', (tester) async {
    await _open(tester, 'category_requests', _request(categories: []));
    expect(find.text('Review'), findsNothing);
    expect(find.text('Category removed from Category Master'), findsOneWidget);
  });

  testWidgets('other modules keep the usual rows', (tester) async {
    await _open(tester, 'branch_requests', {'id': 5, 'status': 'pending', 'user': {'name': 'A'}, 'reason': 'Near me'});
    expect(find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('request-box-')), findsNothing);
    expect(find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('detail-section-')), findsWidgets);
  });
}
