import 'package:daalsetu/modules/dashboard/model/dashboard_model.dart';
import 'package:daalsetu/modules/dashboard/view/admin_dashboard_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Widget _host(Widget child) => GetMaterialApp(
      home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child)),
    );

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  test('the dashboard reads overview, approvals, growth and admin actions from the API', () {
    final data = DashboardModel.fromJson({
      'overview': {'registered_users': 12, 'pending_kyc': '3', 'platform_revenue': 2500.5},
      'approvals': [
        {'key': 'kyc', 'label': 'KYC approvals', 'count': 3},
        {'key': 'brands', 'label': 'Brand approvals', 'count': 0},
      ],
      'growth': {
        'labels': ['Jul 26', 'Aug 26'],
        'new_users': [1, 4],
        'new_buyers': [1, 2],
        'new_sellers': [0, 2],
        'revenue': ['100.5', 0],
      },
      'admin_actions': [
        {'action': 'Category approved', 'object': 'Tur', 'actor': 'Prem', 'at': '2026-12-05T10:15:00+05:30'},
      ],
    });
    expect(data.overview.registeredUsers, 12);
    expect(data.overview.pendingKyc, 3);
    expect(data.overview.platformRevenue, 2500.5);
    expect(data.approvals.map((a) => a.count), [3, 0]);
    expect(data.growth.newUsers, [1, 4]);
    expect(data.growth.revenue, [100.5, 0]);
    expect(data.adminActions.single.object, 'Tur');
    expect(data.adminActions.single.at, isNotNull);

    // An older server without these keys still parses.
    final old = DashboardModel.fromJson({});
    expect(old.approvals, isEmpty);
    expect(old.overview.registeredUsers, 0);
    expect(old.hasOverview, isFalse);
    expect(data.hasOverview, isTrue);
  });

  testWidgets('approvals list each queue with its count and the total waiting', (tester) async {
    await tester.pumpWidget(_host(ApprovalsPanel(
      items: const [
        ApprovalItem(key: 'kyc', label: 'KYC approvals', count: 3),
        ApprovalItem(key: 'branch_requests', label: 'Branch requests', count: 2),
        ApprovalItem(key: 'brands', label: 'Brand approvals', count: 0),
      ],
      onOpened: () {},
    )));
    expect(find.text('Waiting for approval'), findsOneWidget);
    expect(find.text('5 pending'), findsOneWidget);
    expect(find.text('KYC approvals'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('an empty approvals queue adds no status text', (tester) async {
    await tester.pumpWidget(_host(ApprovalsPanel(
      items: const [ApprovalItem(key: 'kyc', label: 'KYC approvals', count: 0)],
      onOpened: () {},
    )));
    expect(find.text('All clear'), findsNothing);
    expect(find.textContaining('pending'), findsNothing);
  });

  testWidgets('platform overview shows the eight figures and opens the tapped one', (tester) async {
    String? opened;
    await tester.pumpWidget(_host(PlatformOverviewPanel(
      overview: const OverviewModel(
        registeredUsers: 40,
        activeCompanies: 22,
        pendingKyc: 4,
        totalBuyers: 20,
        totalSellers: 15,
        totalTransporters: 5,
        totalTransactions: 9,
      ),
      onOpen: (key) => opened = key,
    )));
    for (final label in [
      'Registered users', 'Active companies', 'Pending KYC', 'Transactions',
      'Buyers', 'Sellers', 'Transporters', 'Platform revenue',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('40'), findsOneWidget);
    await tester.tap(find.text('Pending KYC'));
    expect(opened, 'kyc');
  });

  testWidgets('growth switches between registrations and contracts, and says when nothing happened',
      (tester) async {
    await tester.pumpWidget(_host(const GrowthPanel(
      growth: GrowthModel(
        labels: ['Jul 26', 'Aug 26'],
        newUsers: [1, 4],
        newBuyers: [1, 2],
        newSellers: [0, 2],
        newCompanies: [0, 0],
        transactions: [3, 2],
        revenue: [0, 0],
      ),
    )));
    expect(find.text('new users'), findsOneWidget);
    expect(find.text('Buyers 3'), findsOneWidget);
    expect(find.text('Sellers 2'), findsOneWidget);

    await tester.tap(find.text('Contracts'));
    await tester.pump();
    expect(find.text('contracts'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);

    await tester.tap(find.text('Companies'));
    await tester.pump();
    expect(find.text('Nothing recorded in the last six months'), findsOneWidget);
  });

  testWidgets('branch performance searches, sorts and shows more', (tester) async {
    BranchPerformanceModel branch(String name, double gtv, int contracts) => BranchPerformanceModel(
          name: name, admin: 'Admin $name', sellers: 1, buyers: 1, contracts: contracts, gtvMtd: gtv,
          otdPercent: 90, status: 'healthy');
    await tester.pumpWidget(_host(BranchPerformancePanel(
      branches: [for (var i = 1; i <= 7; i++) branch('Branch $i', i * 1000.0, 8 - i)],
      onViewAll: () {},
    )));
    expect(find.text('Branch 7'), findsOneWidget);   // highest GTV first
    expect(find.text('Branch 1'), findsNothing);     // only five shown
    await tester.tap(find.text('Show 2 more'));
    await tester.pump();
    expect(find.text('Branch 1'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Branch 3');
    await tester.pump();
    expect(find.text('Branch 3'), findsOneWidget);
    expect(find.text('Branch 7'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nowhere');
    await tester.pump();
    expect(find.text('No branch matches "nowhere"'), findsOneWidget);
  });

  testWidgets('activity has platform and admin action tabs', (tester) async {
    await tester.pumpWidget(_host(ActivityPanel(
      activities: [ActivityModel(title: 'Deal Finalized', description: 'Tur... • Buyer: A', time: '10:15 05/12')],
      adminActions: const [
        AdminActionModel(action: 'Category approved', object: 'Tur', objectType: 'CategoryMaster', actor: 'Prem'),
      ],
    )));
    expect(find.text('Deal Finalized'), findsOneWidget);
    await tester.tap(find.text('Admin actions'));
    await tester.pump();
    expect(find.text('Category approved'), findsOneWidget);
    expect(find.text('Tur, by Prem'), findsOneWidget);
  });
}
