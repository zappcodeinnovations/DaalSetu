import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/controller/admin_catalog_controller.dart';
import 'package:daalsetu/modules/admin_catalog/model/admin_record.dart';
import 'package:daalsetu/modules/admin_catalog/repository/admin_catalog_repository.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/widgets/admin_common_widgets.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Branch Master in the app, same as the web page: deleting a branch asks for the signed-in user's own
/// account password, with "Forgot password?" in the same dialog; a wrong password is shown under the field
/// and the dialog stays open.

/// No server: the branch delete answers like the backend (the password goes in the body).
class _FakeBranches extends AdminCatalogRepository {
  _FakeBranches() : super(AdminModules.byKey('branches'));

  final sent = <String>[];

  @override
  Future<AdminPageResult> fetch({
    required int page,
    required int pageSize,
    String search = '',
    String filter = '',
    String dateFrom = '',
    String dateTo = '',
  }) async =>
      const AdminPageResult(records: [], hasNext: false, total: 0);

  @override
  Future<void> delete(String id, {String? password}) async {
    sent.add('$id:$password');
    if (password != 'right-pass') throw Exception('Incorrect account password.');
  }
}

Future<void> _openDialog(WidgetTester tester, Future<String?> Function(String) onConfirm, List<bool?> result) async {
  await tester.pumpWidget(
    GetMaterialApp(
      getPages: [
        GetPage(name: AppRoutes.forgot_password, page: () => const Scaffold(body: Text('Reset your password'))),
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async => result.add(await showAdminPasswordDeleteDialog(context, onConfirm: onConfirm)),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  test('only Branch Master asks for the password on delete', () {
    expect(AdminModules.byKey('branches').deleteAsksPassword, isTrue);
    expect(AdminModules.byKey('users').deleteAsksPassword, isFalse);
  });

  testWidgets('the password is required; a wrong one shows under the field and the dialog stays',
      (tester) async {
    final tried = <String>[];
    final result = <bool?>[];
    await _openDialog(tester, (password) async {
      tried.add(password);
      return password == 'right-pass' ? null : 'Incorrect account password.';
    }, result);

    expect(find.text('Your account password'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete-dialog-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your account password to confirm.'), findsOneWidget);
    expect(tried, isEmpty); // nothing sent without a password

    await tester.enterText(find.byKey(const Key('delete-password-field')), 'guess');
    await tester.tap(find.byKey(const Key('delete-dialog-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect account password.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(result, isEmpty);

    await tester.enterText(find.byKey(const Key('delete-password-field')), 'right-pass');
    await tester.pumpAndSettle();
    expect(find.text('Incorrect account password.'), findsNothing); // typing clears the message
    await tester.tap(find.byKey(const Key('delete-dialog-confirm')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(result, [true]);
    expect(tried, ['guess', 'right-pass']);
  });

  testWidgets('after a wrong password the field has the focus with the text selected; deleting shows a spinner',
      (tester) async {
    final answer = Completer<String?>();
    await _openDialog(tester, (_) => answer.future, <bool?>[]);
    await tester.enterText(find.byKey(const Key('delete-password-field')), 'guess');
    await tester.tap(find.byKey(const Key('delete-dialog-confirm')));
    await tester.pump();
    expect(find.bySemanticsLabel('Deleting'), findsOneWidget); // busy: a labelled spinner, buttons off
    expect(tester.widget<FilledButton>(find.byKey(const Key('delete-dialog-confirm'))).onPressed, isNull);

    answer.complete('Incorrect account password.');
    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);
    expect(field.controller.selection, const TextSelection(baseOffset: 0, extentOffset: 5));
    expect(find.bySemanticsLabel('Deleting'), findsNothing);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAdminPasswordDeleteDialog(context, onConfirm: (_) async => null),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // no overflow
    await tester.scrollUntilVisible(find.text('Forgot password?'), 50, scrollable: find.byType(Scrollable).last);
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('Delete comes first and Cancel second; Cancel deletes nothing', (tester) async {
    final result = <bool?>[];
    await _openDialog(tester, (_) async => null, result);
    final delete = tester.getTopLeft(find.byKey(const Key('delete-dialog-confirm')));
    final cancel = tester.getTopLeft(find.widgetWithText(OutlinedButton, 'Cancel'));
    expect(delete.dx, lessThan(cancel.dx));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, [false]);
  });

  testWidgets('Forgot password? opens the reset screen', (tester) async {
    await _openDialog(tester, (_) async => null, <bool?>[]);
    await tester.tap(find.byKey(const Key('delete-forgot-password')));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password'), findsOneWidget);
  });

  testWidgets('the controller sends the password and reports the server message', (tester) async {
    final repository = _FakeBranches();
    final controller = Get.put(AdminCatalogController(repository));
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    const branch = AdminRecord({'id': 7, 'location_name': 'Pune Branch', 'branch_code': 'PUN01'});

    expect(await controller.deleteWithPassword(branch, 'guess'), 'Incorrect account password.');
    expect(await controller.deleteWithPassword(branch, 'right-pass'), isNull);
    expect(repository.sent, ['7:guess', '7:right-pass']);
    await tester.pump(const Duration(seconds: 4)); // let the snackbar go
  });
}
