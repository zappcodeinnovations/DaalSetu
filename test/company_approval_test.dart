import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/modules/profile/model/profile_model.dart';
import 'package:daalsetu/modules/seller/company/controller/seller_company_controller.dart';
import 'package:daalsetu/modules/seller/company/model/seller_company_model.dart';
import 'package:daalsetu/modules/seller/company/view/seller_company_view.dart';
import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:daalsetu/widgets/account_status_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Company Registration Approval in the app (same rules as the web Registered Company page): a user's company
/// shows Pending / Approved / Rejected with the message and reason; an Admin / Super Admin reviews submitted
/// companies in the same Registered Company screen (All / Pending / Approved / Rejected, Approve, Reject with
/// a required reason).

SellerCompanyModel _company(int id, String status, {bool primary = false, String reason = ''}) =>
    SellerCompanyModel.fromJson({
      'id': id,
      'legal_name': 'Company $id',
      'year_of_establishment': 2020,
      'is_primary': primary,
      'created_at': '2026-12-01T10:00:00Z',
      'updated_at': '2026-12-01T10:00:00Z',
      'approval_status': status,
      'approval_status_label': {'pending': 'Pending Approval', 'approved': 'Approved', 'rejected': 'Rejected'}[status],
      'approval_message': {
        'pending': 'Your company submission is pending approval. Please wait for Admin/Super Admin approval.',
        'approved': 'Your company has been approved successfully.',
        'rejected': 'Your company submission has been rejected. Please review the reason and contact Admin or '
            'follow the existing correction/resubmission process.',
      }[status],
      'rejection_reason': reason,
      'submitted_at': '2026-12-01T10:00:00Z',
    });

Map<String, dynamic> _review(int id, String status) => {
      'id': id,
      'legal_name': 'Review Co $id',
      'gst_number': '27ABCDE1234F1Z5',
      'pan_number': 'ABCDE1234F',
      'address': 'Plot 7, Nagpur',
      'owner': {'name': 'Nikhil Rao', 'username': 'nikhil', 'mobile': '9400000051', 'email': 'n@example.com'},
      'branch': {'code': 'NAG001', 'name': 'Nagpur Branch'},
      'documents': [
        {'label': 'GST Certificate', 'url': 'https://example.com/doc'},
      ],
      'history': [
        {'action': 'Submitted', 'by': '', 'at_display': '01 Dec 2026, 10:00 AM', 'reason': ''},
      ],
      'approval_status': status,
      'approval_status_label': status == 'pending' ? 'Pending Approval' : 'Approved',
      'rejection_reason': '',
      'submitted_at': '2026-12-01T10:00:00Z',
      'reviewed_by': '',
    };

/// No server: the test sets the lists and records the decisions.
class _FakeCompanies extends SellerCompanyController {
  _FakeCompanies({this.reviewer = false});

  final bool reviewer;
  final decisions = <String>[];
  String lastStatus = '';
  int pending = 1;

  @override
  // ignore: must_call_super
  void onInit() {
    isLoading.value = false;
    isReviewer.value = reviewer;
    if (reviewer) fetchApprovals();
  }

  @override
  Future<void> fetchCompanies() async {}

  @override
  Future<Map<String, dynamic>> loadApprovals({required String status, required String search, required int page}) async {
    lastStatus = status;
    final all = [_review(1, 'pending'), _review(2, 'approved'), if (pending == 2) _review(3, 'pending')];
    return {
      'status': status,
      'counts': {'all': all.length, 'pending': pending, 'approved': 1, 'rejected': 0},
      'page': 1,
      'total_pages': 1,
      'results': status == 'all' ? all : all.where((row) => row['approval_status'] == status).toList(),
    };
  }

  @override
  Future<Map<String, dynamic>> sendDecision(int id, String action, String reason) async {
    decisions.add('$action:$id:$reason');
    return {'success': true, 'message': 'done'};
  }
}

class _OfflineProfile extends ProfileController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchProfile({bool showError = false, bool silent = false}) async {}
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(GetMaterialApp(home: home));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  test('the company model reads the approval status; an older server means approved', () {
    final pending = _company(1, 'pending');
    expect(pending.isPending, isTrue);
    expect(pending.isUsable, isFalse);
    expect(pending.submittedAt, isNotNull);
    final old = SellerCompanyModel.fromJson({
      'id': 2,
      'legal_name': 'Old Co',
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    });
    expect(old.isUsable, isTrue);
    expect(old.approvalStatus, 'approved');
  });

  testWidgets('the owner sees Pending / Rejected with the message and reason; only an approved company can be primary',
      (tester) async {
    final controller = Get.put<SellerCompanyController>(_FakeCompanies());
    controller.companies.assignAll([
      _company(1, 'approved', primary: true),
      _company(2, 'pending'),
      _company(3, 'rejected', reason: 'GST certificate is unclear'),
      _company(4, 'approved'),
    ]);
    await _pump(tester, const SellerCompanyView());

    expect(find.text('Pending Approval'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('company-card-3')), matching: find.text('Rejected')), findsOneWidget);
    expect(find.textContaining('pending approval. Please wait for Admin/Super Admin approval'), findsOneWidget);
    expect(find.text('Reason: GST certificate is unclear'), findsOneWidget);
    expect(find.text('Correct & resubmit'), findsOneWidget);
    // Set Primary only on the approved, non-primary company.
    expect(find.text('Set Primary'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('company-card-4')), matching: find.text('Set Primary')), findsOneWidget);
    // A user never sees the approvals.
    expect(find.byKey(const Key('company-admin-tabs')), findsNothing);
  });

  testWidgets('the owner filters their companies by status and searches by name, GST or city', (tester) async {
    final controller = Get.put<SellerCompanyController>(_FakeCompanies());
    const long = 'Shree Ganesh Dal Mill And Agro Commodities Trading Private Limited';
    controller.companies.assignAll([
      _company(1, 'approved', primary: true),
      _company(2, 'pending'),
      _company(3, 'rejected', reason: 'GST certificate is unclear'),
      SellerCompanyModel.fromJson({
        'id': 4,
        'legal_name': long,
        'gst_number': '27AAACS1234F1Z5',
        'city': 'Akola',
        'state': 'Maharashtra',
        'created_at': '2026-12-01T10:00:00Z',
        'updated_at': '2026-12-01T10:00:00Z',
        'approval_status': 'approved',
      }),
    ]);
    await _pump(tester, const SellerCompanyView());

    // Counts on the chips; the long name shows whole.
    expect(find.descendant(of: find.byKey(const Key('company-filter-all')), matching: find.text('4')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('company-filter-approved')), matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('company-filter-pending')), matching: find.text('1')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('company-filter-rejected')), matching: find.text('1')), findsOneWidget);
    final name = tester.widget<Text>(find.text(long));
    expect(name.maxLines, isNull);
    expect(name.overflow, isNull);
    expect(find.byKey(const Key('company-primary-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('company-filter-pending')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('company-card-2')), findsOneWidget);
    expect(find.byKey(const Key('company-card-1')), findsNothing);

    // Status and search together: nothing, then Clear filters brings every company back.
    await tester.enterText(find.byKey(const Key('company-search')), '27AAACS');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('companies-filtered-empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('company-filters-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('company-card-1')), findsOneWidget);
    expect(find.byKey(const Key('company-card-3')), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('company-search'))).controller!.text, isEmpty);

    // Search alone: by GST, then by city.
    await tester.enterText(find.byKey(const Key('company-search')), '27aaacs');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('company-card-4')), findsOneWidget);
    expect(find.byKey(const Key('company-card-1')), findsNothing);
    await tester.enterText(find.byKey(const Key('company-search')), 'akola');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('company-card-4')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an admin reviews in Registered Company: filters, details, approve, reject needs a reason', (tester) async {
    final controller = _FakeCompanies(reviewer: true);
    Get.put<SellerCompanyController>(controller);
    await _pump(tester, const SellerCompanyView());

    expect(find.byKey(const Key('company-admin-tabs')), findsOneWidget);
    expect(find.text('Approvals (1)'), findsOneWidget);
    expect(find.text('1 Pending'), findsOneWidget);
    expect(find.text('Review Co 1'), findsOneWidget);
    expect(find.text('Review Co 2'), findsNothing); // the default filter is Pending
    expect(find.text('NAG001 Nagpur Branch'), findsOneWidget);
    expect(find.text('9400000051 · n@example.com'), findsOneWidget);
    expect(find.text('GST Certificate'), findsOneWidget);

    await tester.tap(find.byKey(const Key('approval-filter-all')));
    await tester.pumpAndSettle();
    expect(controller.lastStatus, 'all');
    expect(find.text('Review Co 2'), findsOneWidget);
    // only a Pending company has the buttons
    expect(find.byKey(const Key('approve-company-2')), findsNothing);

    // Reject: the reason is required.
    await tester.tap(find.byKey(const Key('reject-company-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reject-company-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Please enter the reason for rejecting this company.'), findsOneWidget);
    expect(controller.decisions, isEmpty);
    await tester.enterText(find.byKey(const Key('reject-company-reason')), 'PAN card unclear');
    await tester.tap(find.byKey(const Key('reject-company-confirm')));
    await tester.pumpAndSettle();
    expect(controller.decisions, ['reject:1:PAN card unclear']);

    // Approve asks first.
    await tester.tap(find.byKey(const Key('approve-company-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('approve-company-confirm')));
    await tester.pumpAndSettle();
    expect(controller.decisions.last, 'approve:1:');
    await tester.pump(const Duration(seconds: 4)); // let the message go

    // The pending badge stays current even on My Companies.
    await tester.tap(find.text('My Companies'));
    await tester.pumpAndSettle();
    expect(find.text('No companies found'), findsOneWidget);
    controller.pending = 2;
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Approvals (2)'), findsOneWidget);
  });

  test('rejecting without a reason is refused before anything is sent', () async {
    final controller = _FakeCompanies(reviewer: true);
    await expectLater(controller.decideCompany(1, 'reject'), throwsA(isA<Exception>()));
    expect(controller.decisions, isEmpty);
  });

  testWidgets('a first company waiting for approval: the lock and the dashboard say so', (tester) async {
    const pendingText =
        'Your company submission is pending approval. Please wait until the Admin/Super Admin approves your company.';
    final profile = Get.put<ProfileController>(_OfflineProfile());
    profile.profile.value = ProfileModel.fromJson({
      'id': 7,
      'username': 'seller7',
      'role': 'seller',
      'kyc_status': 'approved',
      'lock_reason': 'company',
      'company_status': 'pending',
      'company_lock_message': pendingText,
    });
    expect(KycLock.companyStage, isTrue);
    expect(KycLock.companyLockTitle, 'Company approval pending');
    expect(KycLock.companyLockText, pendingText);

    await _pump(tester, const Scaffold(body: AccountStatusCard()));
    expect(find.text(pendingText), findsOneWidget);
    expect(find.text('View'), findsOneWidget);

    // Nothing submitted yet: the registration prompt as before.
    profile.profile.value = ProfileModel.fromJson({
      'id': 7,
      'username': 'seller7',
      'role': 'seller',
      'kyc_status': 'approved',
      'lock_reason': 'company',
      'company_status': 'none',
    });
    await tester.pumpAndSettle();
    expect(find.text('Register'), findsOneWidget);
    expect(KycLock.companyLockTitle, 'Register your company');
  });
}
