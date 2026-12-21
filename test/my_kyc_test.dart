import 'dart:convert';
import 'dart:io';

import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/modules/profile/model/profile_model.dart';
import 'package:daalsetu/utils/kyc_lock.dart';

import 'package:daalsetu/modules/kyc/model/my_kyc_model.dart';
import 'package:daalsetu/modules/kyc/view/my_kyc_view.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:daalsetu/widgets/account_status_card.dart';

Map<String, dynamic> _payload(String status, {Map<String, dynamic>? extra}) => {
      'status': status,
      'status_label': {
        'incomplete': 'Incomplete',
        'pending': 'Pending',
        'resubmission_required': 'Resubmission Required',
        'approved': 'Approved',
      }[status],
      'is_subject': true,
      'can_submit': status == 'incomplete' || status == 'resubmission_required',
      'company_unlocked': status == 'approved',
      'registration': {
        'user_id': 42,
        'username': '9700000002',
        'full_name': 'Ravi Kumar',
        'email': 'ravi@example.com',
        'mobile': '9700000002',
        'registration_date': '2026-11-01T10:00:00+05:30',
      },
      'history': [],
      'correction_choices': [
        {'field': 'pan_number', 'label': 'PAN Number'},
        {'field': 'pan_document', 'label': 'PAN Card Image'},
      ],
      ...?extra,
    };

class _ApprovalProfile extends ProfileController {
  late ProfileModel current;

  @override
  Future<void> fetchProfile({bool showError = false, bool silent = false}) async {
    profile.value = current;
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test'});
    KycStatusGate.shownThisSession.clear();
  });
  tearDown(Get.reset);

  for (final role in ['buyer', 'seller', 'transporter']) {
    testWidgets('$role follows approvals without a notification', (tester) async {
      ProfileModel account(String stage) => ProfileModel.fromJson({
        'id': 42,
        'role': role,
        'kyc_locked': stage == 'kyc',
        'kyc_status': stage == 'kyc' ? 'pending' : 'approved',
        'lock_reason': stage,
        'company_status': stage == 'company' ? 'pending' : 'approved',
      });
      final profile = _ApprovalProfile()..current = account('kyc');
      Get.put<ProfileController>(profile);
      var status = 'pending';
      await tester.pumpWidget(GetMaterialApp(
        home: KycStatusGate(
          load: () async => MyKycModel.fromJson(_payload(status)),
          child: const Scaffold(body: AccountStatusCard()),
        ),
      ));
      await tester.pumpAndSettle();
      expect(KycLock.active, isTrue);
      expect(find.byType(KycMessageCard), findsOneWidget);
      status = 'approved';
      profile.current = account('company');
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(KycLock.companyStage, isTrue);
      expect(find.byType(CompanyMessageCard), findsOneWidget);
      profile.current = account('');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 10));
      expect(KycLock.companyStage, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(KycLock.active, isFalse);
      expect(find.byType(CompanyMessageCard), findsNothing);
    });
  }

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  testWidgets('an open pending popup clears after approval without a tap', (tester) async {
    var current = MyKycModel.fromJson(_payload('pending', extra: {
      'popup': {'type': 'pending', 'title': 'Pending', 'message': 'Under review', 'button': 'View'},
    }));
    await tester.pumpWidget(GetMaterialApp(
      home: KycStatusGate(load: () async => current, child: const Scaffold(body: AccountStatusCard())),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kyc-popup-pending')), findsOneWidget);
    current = MyKycModel.fromJson(_payload('approved'));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kyc-popup-pending')), findsNothing);
    expect(find.byType(KycMessageCard), findsNothing);
  });

  test('PAN format check', () {
    expect(MyKycModel.panError(''), 'PAN number is required.');
    expect(MyKycModel.panError('ABC123'), isNotNull);
    expect(MyKycModel.panError('abcde1234f'), isNull);
  });

  test('KYC document size and format validation', () async {
    final dir = await Directory.systemTemp.createTemp('kyc_validation_');
    addTearDown(() => dir.delete(recursive: true));

    final valid = File('${dir.path}/pan.png');
    await valid.writeAsBytes(List<int>.filled(1024, 1));
    expect(await validateKycDocumentFile(valid.path), isNull);

    final oversized = File('${dir.path}/aadhaar.jpg');
    await oversized.writeAsBytes(List<int>.filled(2 * 1024 * 1024 + 1, 1));
    expect(await validateKycDocumentFile(oversized.path), 'File must be 2 MB or smaller.');

    final unsupported = File('${dir.path}/gst.webp');
    await unsupported.writeAsBytes(List<int>.filled(1024, 1));
    expect(await validateKycDocumentFile(unsupported.path), 'Only JPG, PNG or PDF files are allowed.');
  });

  testWidgets('My KYC: read-only registration details, PAN and PAN image required, Aadhaar / GST optional',
      (tester) async {
    tall(tester);
    var submitted = false;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const GetMaterialApp(home: MyKycView()));
        await tester.pumpAndSettle();
        for (final text in ['Registration Details', 'Personal PAN Details', 'Documents', 'Ravi Kumar',
            'ravi@example.com', 'PAN Card Image', 'Aadhaar Card Image', 'GST Certificate Image', 'Submit KYC']) {
          expect(find.text(text), findsWidgets, reason: text);
        }
        expect(find.text('Optional'), findsNWidgets(2));
        await tester.tap(find.byKey(const Key('kyc-submit')));
        await tester.pumpAndSettle();
        expect(find.text('PAN number is required.'), findsOneWidget);
        expect(find.text('PAN card image is required.'), findsOneWidget);
        expect(submitted, isFalse); // checked before sending
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/kyc/me/submit/') submitted = true;
        return http.Response(jsonEncode({'success': true, 'data': _payload('incomplete')}), 200);
      }),
    );
  });

  testWidgets('after submitting, the popup asks to wait for the Admin approval', (tester) async {
    tall(tester);
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const GetMaterialApp(home: MyKycView()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('kyc-submit')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('kyc-submitted-dialog')), findsOneWidget);
        expect(find.text('Your KYC is submitted. Please wait for Admin approval.'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async => http.Response(
            jsonEncode({
              'success': true,
              'data': _payload('resubmission_required', extra: {
                'submission': {
                  'id': 1,
                  'pan_number': 'ABCDE1234F',
                  'documents': [
                    {'field': 'pan_document', 'label': 'PAN Card Image', 'required': true, 'uploaded': true},
                  ],
                },
              }),
            }),
            200,
          )),
    );
  });

  testWidgets('a resubmission shows the admin remarks and the item to correct', (tester) async {
    tall(tester);
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const GetMaterialApp(home: MyKycView()));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('kyc-admin-remarks')), findsOneWidget);
        expect(find.text('The PAN image is not readable.'), findsOneWidget);
        expect(find.text('The admin asked for a new document here.'), findsOneWidget);
        expect(find.text('Resubmit KYC'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async => http.Response(
            jsonEncode({
              'success': true,
              'data': _payload('resubmission_required', extra: {
                'admin_remarks': 'The PAN image is not readable.',
                'correction_fields': ['pan_document'],
                'correction_labels': ['PAN Card Image'],
              }),
            }),
            200,
          )),
    );
  });

  testWidgets('the popup shows once per session, then the dashboard shows the KYC message', (tester) async {
    final pending = MyKycModel.fromJson(_payload('pending', extra: {
      'popup': {
        'type': 'pending',
        'title': 'KYC Verification Pending',
        'badge': 'Pending Admin Approval',
        'tone': 'info',
        'message': 'Your KYC verification is currently under review by our Admin team.',
        'button': 'View KYC Status',
        'target': 'kyc',
      },
    }));
    var opened = 0;
    KycStatusGate.openKyc = () async => opened++;
    await tester.pumpWidget(GetMaterialApp(
      home: KycStatusGate(load: () async => pending, child: const Scaffold(body: Column(children: [AccountStatusCard(), Text('dashboard')]))),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kyc-popup-pending')), findsOneWidget);
    await tester.tap(find.byKey(const Key('kyc-popup-action')));
    await tester.pumpAndSettle();
    expect(opened, 1); // redirected to My KYC
    expect(find.byKey(const Key('kyc-popup-pending')), findsNothing); // no popup again this session
    expect(find.byKey(const Key('kyc-message-card')), findsOneWidget);
    expect(find.text('Your KYC is pending. The admin is verifying your documents.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('kyc-message-open')));
    await tester.pumpAndSettle();
    expect(opened, 2);
    expect(find.text('dashboard'), findsOneWidget);
  });

  testWidgets('no KYC popup on top of an open My KYC screen (e.g. back from the camera after submitting)',
      (tester) async {
    KycStatusGate.shownThisSession.clear();
    final pending = MyKycModel.fromJson(_payload('pending', extra: {
      'popup': {
        'type': 'pending', 'title': 'KYC Verification Pending', 'badge': 'Pending Admin Approval', 'tone': 'info',
        'message': 'Under review.', 'button': 'View KYC Status', 'target': 'kyc',
      },
    }));
    MyKycView.openCount = 1;
    addTearDown(() => MyKycView.openCount = 0);
    await tester.pumpWidget(GetMaterialApp(
      home: KycStatusGate(load: () async => pending, child: const Scaffold(body: Column(children: [AccountStatusCard(), Text('dashboard')]))),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kyc-popup-pending')), findsNothing);
  });

  testWidgets('an approval shows without restarting: a notification / pull-to-refresh reads the KYC again',
      (tester) async {
    KycStatusGate.shownThisSession.clear();
    var current = MyKycModel.fromJson(_payload('pending'));
    await tester.pumpWidget(GetMaterialApp(
      home: KycStatusGate(
        load: () async => current,
        child: const Scaffold(body: Column(children: [AccountStatusCard(), Text('dashboard')])),
      ),
    ));
    await tester.pumpAndSettle();
    if (find.byType(AlertDialog).evaluate().isNotEmpty) {
      await tester.tap(find.text('Close').last);
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('kyc-message-card')), findsOneWidget);

    current = MyKycModel.fromJson(_payload('approved'));  // the admin approved it
    await KycStatusGate.refreshAccount();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kyc-message-card')), findsNothing);
  });

  testWidgets('the dashboard message follows the status (rejected shows the reason)', (tester) async {
    final rejected = MyKycModel.fromJson(_payload('incomplete', extra: {
      'status': 'rejected',
      'admin_remarks': 'PAN image is unclear.',
    }));
    await tester.pumpWidget(GetMaterialApp(
      home: KycStatusGate(load: () async => rejected, child: const Scaffold(body: Column(children: [AccountStatusCard(), Text('dashboard')]))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Your KYC has been rejected. Reason: PAN image is unclear.'), findsOneWidget);
    expect(find.text('Resubmit'), findsOneWidget);
  });

  testWidgets('the approved popup offers company registration', (tester) async {
    final approved = MyKycModel.fromJson(_payload('approved', extra: {
      'popup': {
        'type': 'approved',
        'title': 'KYC Approved Successfully',
        'badge': 'Approved',
        'tone': 'success',
        'message': 'Congratulations! Your KYC verification has been completed successfully.',
        'button': 'Register',
        'target': 'company',
      },
    }));
    await http.runWithClient(
      () async {
        await tester.pumpWidget(GetMaterialApp(
          home: KycStatusGate(load: () async => approved, child: const Scaffold(body: Column(children: [AccountStatusCard(), Text('dashboard')]))),
        ));
        await tester.pumpAndSettle();
        expect(find.text('KYC Approved Successfully'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Register'), findsOneWidget);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
      },
      () => MockClient((request) async => http.Response(jsonEncode({'success': true}), 200)),
    );
  });

  for (final registered in [false, true]) {
    testWidgets('approved KYC: the "register your company" note shows only until a company is registered (registered=$registered)',
        (tester) async {
      tall(tester);
      await http.runWithClient(
        () async {
          await tester.pumpWidget(const GetMaterialApp(home: MyKycView()));
          await tester.pumpAndSettle();
          expect(find.textContaining('You can now register your company'), registered ? findsNothing : findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async => http.Response(
            jsonEncode({'success': true, 'data': _payload('approved', extra: {'company_registered': registered})}), 200)),
      );
    });
  }

  test('My KYC refresh preserves unsaved document and PAN drafts', () {
    final source = File('lib/modules/kyc/view/my_kyc_view.dart').readAsStringSync();
    expect(source, contains('Future<void> _refreshDraft() => _load(preserveDraft: true);'));
    expect(source, contains('onRefresh: _refreshDraft'));
    expect(source, contains('onPressed: _refreshDraft'));
    expect(source, contains('if (!preserveDraft)'));
  });

  test('KYC images are validated without pre-submit compression', () {
    final source = File('lib/modules/kyc/view/my_kyc_view.dart').readAsStringSync();
    expect(source, isNot(contains('imageQuality:')));
    expect(source, isNot(contains('maxWidth:')));
  });
}
