import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:daalsetu/modules/buyer/delivery_challan/controller/buyer_delivery_challan_controller.dart';
import 'package:daalsetu/modules/buyer/delivery_challan/view/buyer_delivery_challan_view.dart';
import 'package:daalsetu/modules/admin_dc/controller/admin_dc_list_controller.dart';
import 'package:daalsetu/modules/admin_dc/model/admin_challan_model.dart';
import 'package:daalsetu/utils/challan_filter.dart';
import 'package:daalsetu/modules/seller/challans/controller/seller_challan_controller.dart';
import 'package:daalsetu/modules/seller/challans/view/seller_delivery_challan_view.dart';

class _Offline extends BuyerDeliveryChallanController {
  final loads = <String>[];
  @override
  Future<void> fetchChallans({bool isRefresh = false}) async {
    final f = filter.value;
    final query = f.query;
    loads.add('${f.search}|${f.status}|${f.company}|${query['date_from'] ?? ''}|${query['date_to'] ?? ''}');
  }
}

class _OfflineSeller extends SellerChallanController {
  final loads = <String>[];
  @override
  // ignore: must_call_super
  void onInit() => hasServerFilters.value = true;
  @override
  Future<void> fetchChallans({bool silent = false}) async => loads.add(filter.value.status);
}

void main() {
  tearDown(Get.reset);

  testWidgets('Seller challans: same filters; In Transit asks the server for dispatched only', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = Get.put<SellerChallanController>(_OfflineSeller()) as _OfflineSeller;
    await tester.pumpWidget(const GetMaterialApp(home: SellerDeliveryChallanView(statusFilter: 'dispatched')));
    await tester.pump();

    expect(c.loads, ['dispatched']);
    expect(find.text('This week'), findsOneWidget);
    expect(find.byKey(const Key('challan-company-filter')), findsOneWidget);
    expect(find.byKey(const Key('challan-status-filter')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('Admin challans are filtered on the phone by status, company, date and text', () {
    AdminChallanModel challan(int id, String company, String status, String created) => AdminChallanModel.fromJson({
      'id': id,
      'challan_number': 'DC-$id',
      'status': status,
      'created_at': created,
      'company': {'legal_name': company},
    });
    final controller = AdminDCListController();
    controller.challans.assignAll([
      challan(1, 'Farmland', 'draft', '2026-11-20T12:00:00'),
      challan(2, 'Agro Mills', 'delivered', '2026-12-03T12:00:00'),
    ]);
    List<int> shown(ChallanFilter filter) {
      controller.setFilter(filter);
      return controller.filteredChallans.map((c) => c.id).toList();
    }

    expect(controller.companies, ['Agro Mills', 'Farmland']);
    expect(shown(const ChallanFilter()), [1, 2]);
    expect(shown(const ChallanFilter(status: 'draft')), [1]);
    expect(shown(const ChallanFilter(company: 'Agro Mills')), [2]);
    expect(shown(const ChallanFilter(search: 'dc-1')), [1]);
    expect(
      shown(const ChallanFilter().withPeriod('custom', DateTimeRange(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 3)))),
      [2],
    );
  });

  testWidgets('Delivery Challans: date, company and status filters; hidden on a server without them', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = Get.put<BuyerDeliveryChallanController>(_Offline()) as _Offline;
    await tester.pumpWidget(const GetMaterialApp(home: BuyerDeliveryChallanView()));
    await tester.pump();
    // An old server: only search and status.
    expect(find.text('This week'), findsNothing);
    c.companies.assignAll(['FARMLAND', 'A Very Long Company Name Private Limited For Pulses']);
    c.hasServerFilters.value = true;
    await tester.pump();
    c.loads.clear();
    await tester.tap(find.text('This week'));
    await tester.pump();
    expect(c.loads.last, isNot(endsWith('||')));
    await tester.tap(find.byKey(const Key('challan-company-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FARMLAND').last);
    await tester.pumpAndSettle();
    expect(c.loads.last, contains('|FARMLAND|'));
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(c.loads.last, endsWith('|FARMLAND||'));
    c.applyFilter(c.filter.value.withPeriod('custom', DateTimeRange(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 5))));
    await tester.pumpAndSettle();
    expect(c.loads.last, endsWith('|2026-12-01|2026-12-05'));
    expect(find.byKey(const Key('challan-date-range')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
