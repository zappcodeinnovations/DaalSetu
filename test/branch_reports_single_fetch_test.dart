import 'dart:async';

import 'package:daalsetu/modules/admin_reports/controller/admin_reports_controller.dart';
import 'package:daalsetu/modules/admin_reports/model/branch_report_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// ClickUp 14yjutqjcrr: Branch Reports showed "Could not refresh branch reports" twice before
/// the data came. Overlapping loads (open + pull to refresh + the refresh button) each failed and
/// each showed a popup.
class _ScriptedReportsController extends AdminReportsController {
  final calls = <Completer<List<BranchReportModel>>>[];

  @override
  Future<List<BranchReportModel>> loadReports(String period) {
    final call = Completer<List<BranchReportModel>>();
    calls.add(call);
    return call.future;
  }
}

BranchReportModel _report(String name) => BranchReportModel.fromJson({
      'branch_name': name,
      'admin_name': 'Admin',
      'contracts_count': 8,
      'gtv_mtd': 19700000.0,
    });

const _popupText = 'Could not refresh branch reports. Please try again.';

void main() {
  late _ScriptedReportsController controller;

  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  // The controller is made inside the test, so its loads run in the test's fake time.
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: Text('Branch Reports'))));
    controller = Get.put<AdminReportsController>(_ScriptedReportsController()) as _ScriptedReportsController;
  }

  testWidgets('a second load for the same period while one runs is not sent again', (tester) async {
    await pumpApp(tester);
    expect(controller.calls.length, 1); // onInit

    unawaited(controller.fetchReports(isRefresh: true));
    unawaited(controller.fetchReports(isRefresh: true));
    expect(controller.calls.length, 1);

    controller.calls.first.complete([_report('pune')]);
    await tester.pumpAndSettle();
    expect(controller.reports.single.branchName, 'pune');
  });

  testWidgets('a failed refresh keeps the reports on screen without a popup', (tester) async {
    await pumpApp(tester);
    controller.calls.first.complete([_report('pune')]);
    await tester.pumpAndSettle();

    final refresh = controller.fetchReports(isRefresh: true);
    controller.calls.last.completeError(Exception('timeout'));
    await refresh;
    await tester.pumpAndSettle();

    expect(controller.reports.single.branchName, 'pune');
    expect(find.text(_popupText), findsNothing);
  });

  testWidgets('a first load that fails shows the popup once', (tester) async {
    await pumpApp(tester);
    controller.calls.first.completeError(Exception('timeout'));
    await tester.pumpAndSettle();
    expect(find.text(_popupText), findsOneWidget);
  });

  testWidgets('a different period while one loads is still fetched, and only the newer result is kept',
      (tester) async {
    await pumpApp(tester);
    controller.setDateRange('Today');
    expect(controller.calls.length, 2);

    controller.calls[1].complete([_report('today branch')]);
    await tester.pumpAndSettle();
    controller.calls[0].complete([_report('stale month branch')]);
    await tester.pumpAndSettle();

    expect(controller.reports.single.branchName, 'today branch');
  });
}
