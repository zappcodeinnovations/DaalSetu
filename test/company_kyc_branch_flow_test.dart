import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/modules/profile/model/profile_model.dart';
import 'package:daalsetu/utils/company_location.dart';
import 'package:daalsetu/widgets/branch_join_gate.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:daalsetu/modules/kyc/model/my_kyc_model.dart';
import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:daalsetu/modules/nav_bar/view/nav_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:daalsetu/widgets/account_status_card.dart';
import 'package:daalsetu/modules/buyer/offers/model/buyer_offer_model.dart';

/// A profile controller that never calls the server.
class _OfflineProfile extends ProfileController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchProfile({bool showError = false, bool silent = false}) async {}
}

ProfileModel _profile(Map<String, dynamic> extra) => ProfileModel.fromJson({
      'id': 7,
      'username': '7999840592',
      'role': 'seller',
      'kyc_status': 'approved',
      ...extra,
    });

Future<void> _pumpGate(WidgetTester tester, ProfileModel profile) async {
  final controller = Get.put<ProfileController>(_OfflineProfile());
  controller.profile.value = profile;
  await tester.pumpWidget(GetMaterialApp(
    home: Scaffold(body: BranchJoinGate(child: const Column(children: [AccountStatusCard(), Center(child: Text('dashboard'))]))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  test('the profile carries the branch state and the trading permission from the server', () {
    final profile = _profile({
      'can_perform_actions': false,
      'action_block_message': 'Your request to join branch AMA462M was rejected. Reason: Wrong branch.',
      'needs_branch_code': true,
      'branch_message': 'Your request to join branch AMA462M was rejected. Reason: Wrong branch.',
      'branch_membership': {'status': 'rejected', 'branch_code': 'AMA462M', 'review_note': 'Wrong branch'},
    });
    expect(profile.canPerformActions, isFalse);
    expect(profile.needsBranchCode, isTrue);
    expect(profile.branchStatus, 'rejected');
    expect(profile.branchReviewNote, 'Wrong branch');
    // Old servers send none of it: nothing is blocked by the app.
    final old = _profile({});
    expect(old.canPerformActions, isTrue);
    expect(old.needsBranchCode, isFalse);
    expect(old.branchMessage, isNull);
  });

  test("a new offer's Loading To starts with the buyer's company location; a revision keeps the earlier one", () {
    final controller = Get.put<ProfileController>(_OfflineProfile());
    controller.profile.value = _profile({'role': 'buyer', 'company_location': 'Shop 4, Itwari, Nagpur, Maharashtra, India'});
    expect(buyerDeliveryLocationDefault(BuyerOfferModel(id: 1)), 'Shop 4, Itwari, Nagpur, Maharashtra, India');
    expect(
      buyerDeliveryLocationDefault(BuyerOfferModel(id: 1, interestId: 5, pickupTo: 'Godown 2, Akola, Maharashtra')),
      'Godown 2, Akola, Maharashtra',
    );
  });

  test('company address rules follow the country', () {
    expect(CompanyLocation.isIndia(''), isTrue);
    expect(CompanyLocation.isIndia('India'), isTrue);
    expect(CompanyLocation.isIndia('Nepal'), isFalse);
    expect(CompanyLocation.postalCodeError('India', '440001'), isNull);
    expect(CompanyLocation.postalCodeError('India', '4400'), isNotNull);
    expect(CompanyLocation.postalCodeError('United Kingdom', 'SW1A 1AA'), isNull);
    expect(CompanyLocation.postalCodeError('Nepal', '!'), isNotNull);
    expect(CompanyLocation.postalCodeLabel('Nepal'), 'Postal Code');
  });

  testWidgets('KYC approved without a branch: the Branch Code popup and the banner', (tester) async {
    await _pumpGate(tester, _profile({
      'can_perform_actions': false,
      'needs_branch_code': true,
      'branch_message': 'Your KYC is approved. Enter your branch code to join a branch and start trading.',
      'branch_membership': {'status': 'none'},
    }));
    expect(find.byKey(const Key('branch-code-dialog')), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('branch-join-banner')), findsOneWidget);
    expect(find.text('Enter code'), findsOneWidget);
    expect(find.text('dashboard'), findsOneWidget);
  });

  testWidgets('a pending branch request shows its status and no popup', (tester) async {
    await _pumpGate(tester, _profile({
      'can_perform_actions': false,
      'needs_branch_code': false,
      'branch_message': 'Your request to join branch AMA462M is waiting for admin approval.',
      'branch_membership': {'status': 'pending', 'branch_code': 'AMA462M'},
    }));
    expect(find.byKey(const Key('branch-code-dialog')), findsNothing);
    expect(find.text('Your request to join branch AMA462M is waiting for admin approval.'), findsOneWidget);
  });

  testWidgets('a rejected request shows the admin remark in the popup', (tester) async {
    await _pumpGate(tester, _profile({
      'can_perform_actions': false,
      'needs_branch_code': true,
      'branch_message': 'Your request to join branch AMA462M was rejected. Reason: Wrong branch.',
      'branch_membership': {'status': 'rejected', 'branch_code': 'AMA462M', 'review_note': 'Wrong branch'},
    }));
    expect(find.textContaining('was rejected: Wrong branch'), findsOneWidget);
  });

  testWidgets('pending KYC shows the server reason and an approved branch shows nothing', (tester) async {
    await _pumpGate(tester, _profile({
      'kyc_status': 'pending',
      'can_perform_actions': false,
      'action_block_message': 'Waiting for KYC approval by admin.',
    }));
    expect(find.text('Waiting for KYC approval by admin.'), findsOneWidget);
    expect(find.byKey(const Key('branch-code-dialog')), findsNothing);

    Get.find<ProfileController>().profile.value = _profile({
      'can_perform_actions': true,
      'branch_membership': {'status': 'approved', 'branch_code': 'AMA462M'},
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('branch-join-banner')), findsNothing);
  });

  test('KYC pending locks business menus, company and branches; My KYC stays open', () {
    final controller = Get.put<ProfileController>(_OfflineProfile());
    controller.profile.value = _profile({'kyc_status': 'pending', 'kyc_locked': true});
    expect(KycLock.active, isTrue);
    for (final key in ['offers', 'create_offer', 'masters', 'deals', 'contracts', 'buyer_requirements', 'drivers',
        'company', 'registered_company', 'branches']) {
      expect(KycLock.locks(key), isTrue, reason: key);
    }
    for (final key in ['dashboard', 'my_kyc', 'settings', 'logout']) {
      expect(KycLock.locks(key), isFalse, reason: key);
    }
    expect(MainNavigationScreen.tabLocked('seller', 0), isFalse); // Dashboard
    expect(MainNavigationScreen.tabLocked('seller', 1), isTrue); // Products
    expect(MainNavigationScreen.tabLocked('seller', 2), isTrue); // Deals/Contracts
    expect(MainNavigationScreen.tabLocked('buyer', 3), isTrue); // Branch: after KYC approval and company registration
    expect(MainNavigationScreen.tabLocked('transporter', 2), isTrue); // Drivers

    controller.profile.value = _profile({'kyc_status': 'approved', 'kyc_locked': false});
    expect(KycLock.locks('offers'), isFalse);
    expect(MainNavigationScreen.tabLocked('seller', 1), isFalse);
    expect(MainNavigationScreen.tabLocked('seller', 2), isFalse);
  });

  test('screens opened from KPI cards / buttons are locked by name; KYC stays open, company and branch wait', () {
    final controller = Get.put<ProfileController>(_OfflineProfile());
    controller.profile.value = _profile({'kyc_status': 'pending', 'kyc_locked': true});
    for (final name in ['/SellerProductView', '/seller/contracts', '/buyer/offers/today', '/SellerConsignmentsView',
        '/transporter/bidding', '/TransporterDriversView', '/admin/deals/contracts', '/BuyerOrdersView',
        '/AddCompanyView', '/seller/branches', '/BuyerBranchView', '/TransporterCompanyForm', '/SellerCompanyView']) {
      expect(KycLock.screenLocked(name), isTrue, reason: name);
    }
    for (final name in ['/MyKycView', '/transporter/kyc', '/transporter/dashboard',
        '/profile', '/notifications', '/settings']) {
      expect(KycLock.screenLocked(name), isFalse, reason: name);
    }
    controller.profile.value = _profile({'kyc_status': 'approved', 'kyc_locked': false});
    expect(KycLock.screenLocked('/SellerProductView'), isFalse);
  });

  test('KYC approved without a company: only company registration opens, the rest stays locked', () {
    final controller = Get.put<ProfileController>(_OfflineProfile());
    controller.profile.value = _profile({'kyc_status': 'approved', 'kyc_locked': false, 'lock_reason': 'company'});
    expect(KycLock.active, isTrue);
    expect(KycLock.companyStage, isTrue);
    for (final key in ['company', 'registered_company', 'dashboard', 'my_kyc']) {
      expect(KycLock.locks(key), isFalse, reason: key);
    }
    for (final key in ['offers', 'deals', 'masters', 'branches', 'contracts']) {
      expect(KycLock.locks(key), isTrue, reason: key);
    }
    expect(KycLock.screenLocked('/SellerCompanyView'), isFalse);
    expect(KycLock.screenLocked('/transporter/company'), isFalse);
    expect(KycLock.screenLocked('/SellerProductView'), isTrue);
    expect(KycLock.screenLocked('/seller/branches'), isTrue);
    expect(MainNavigationScreen.tabLocked('seller', 1), isTrue);

    controller.profile.value = _profile({'kyc_status': 'approved', 'kyc_locked': false});
    expect(KycLock.active, isFalse);
    expect(KycLock.locks('offers'), isFalse);
  });

  testWidgets('KYC approved without a company: the dashboard asks to complete the company registration',
      (tester) async {
    final controller = Get.put<ProfileController>(_OfflineProfile());
    controller.profile.value = _profile({'kyc_status': 'approved', 'kyc_locked': false, 'lock_reason': 'company'});
    var opened = 0;
    KycStatusGate.openCompany = () async => opened++;
    final approved = MyKycModel.fromJson({'status': 'approved', 'status_label': 'Approved', 'is_subject': true});
    await tester.pumpWidget(GetMaterialApp(
      home: KycStatusGate(load: () async => approved, child: const Scaffold(body: Column(children: [AccountStatusCard(), Text('dashboard')]))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Your company registration is incomplete. Please complete it.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('company-message-open')));
    await tester.pumpAndSettle();
    expect(opened, 1);

    controller.profile.value = _profile({'kyc_status': 'approved', 'kyc_locked': false});
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('company-message-card')), findsNothing);
  });

  testWidgets('opening a business screen while KYC is pending closes it and explains why', (tester) async {
    final controller = Get.put<ProfileController>(_OfflineProfile());
    controller.profile.value = _profile({'kyc_status': 'pending', 'kyc_locked': true});
    await tester.pumpWidget(GetMaterialApp(
      navigatorObservers: [KycRouteGuard()],
      home: const Scaffold(body: Center(child: Text('dashboard'))),
    ));
    Get.to(() => const _FakeOfferView());
    await tester.pumpAndSettle();
    expect(find.text('offer screen'), findsNothing);
    expect(find.byKey(const Key('kyc-lock-dialog')), findsOneWidget);
    expect(find.text('dashboard'), findsOneWidget);
  });
}

class _FakeOfferView extends StatelessWidget {
  const _FakeOfferView();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('offer screen'));
}
