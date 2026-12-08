import 'dart:convert';

import 'package:daalsetu/modules/kyc/view/my_kyc_view.dart';
import 'package:daalsetu/modules/kyc_users/view/kyc_resubmission_dialog.dart';
import 'package:daalsetu/modules/kyc_users/view/kyc_user_view.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body) =>
    http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});

Map<String, dynamic> _myKyc({String profilePan = ''}) => {
      'status': 'incomplete',
      'status_label': 'Incomplete',
      'is_subject': true,
      'can_submit': true,
      'profile_pan_number': profilePan,
      'registration': {'user_id': 42, 'username': '9700000002', 'full_name': 'Ravi Kumar'},
      'history': [],
    };

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test'});
    KycStatusGate.shownThisSession.clear();
  });
  tearDown(Get.reset);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(720, 1400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  Future<void> withApi(Future<http.Response> Function(http.Request) handler, Future<void> Function() body) =>
      http.runWithClient(body, () => MockClient(handler));

  testWidgets('My KYC starts with the PAN saved in Edit Profile', (tester) async {
    phone(tester);
    await withApi((_) async => _json({'success': true, 'data': _myKyc(profilePan: 'GAKAL1268G')}), () async {
      await tester.pumpWidget(const GetMaterialApp(home: MyKycView()));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const Key('kyc-pan-number')), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('GAKAL1268G'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets('Submit KYC without a PAN scrolls up to the PAN field', (tester) async {
    phone(tester);
    await withApi((_) async => _json({'success': true, 'data': _myKyc()}), () async {
      await tester.pumpWidget(const GetMaterialApp(home: MyKycView()));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const Key('kyc-submit')), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('kyc-submit')));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('kyc-pan-number'));
      expect(field, findsOneWidget);
      final screen = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(tester.getTopLeft(field).dy, greaterThan(0));
      expect(tester.getBottomLeft(field).dy, lessThan(screen));
      expect(find.text('PAN number is required.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets('Request Resubmission: equal buttons on one row, Cancel first, no example text', (tester) async {
    phone(tester);
    KycResubmission? result;
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await askKycResubmission(context, kycCorrectionChoices),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final send = find.widgetWithText(FilledButton, 'Request Resubmission');
    final cancel = find.widgetWithText(OutlinedButton, 'Cancel');
    expect(tester.getCenter(send).dy, tester.getCenter(cancel).dy);
    expect(tester.getTopRight(cancel).dx, lessThan(tester.getTopLeft(send).dx));
    expect(tester.getSize(send), tester.getSize(cancel));
    expect(tester.widget<TextField>(find.byType(TextField)).decoration?.hintText, isNull);

    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Choose what needs correction.'), findsOneWidget);
    await tester.tap(find.text('PAN Number'));
    await tester.enterText(find.byType(TextField), 'PAN is not readable');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(result?.remarks, 'PAN is not readable');
    expect(result?.fields, ['pan_number']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Resubmit on a KYC card opens the Request Resubmission form directly and sends it', (tester) async {
    // Wider than the other cases: the test font draws every letter much wider than the app's fonts.
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Map<String, dynamic>? sent;
    Future<http.Response> api(http.Request request) async {
      if (request.url.path.endsWith('/request-resubmission/')) {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return _json({'success': true, 'message': 'Resubmission requested.'});
      }
      return _json({
        'success': true,
        'results': [
          {'id': 7, 'username': '1234567896', 'full_name': 'Mahesh Singh', 'role': 'seller', 'kyc_status': 'pending'},
        ],
      });
    }

    await withApi(api, () async {
      await tester.pumpWidget(GetMaterialApp(home: KycUsersScreen()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Resubmit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resubmit'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kyc-resubmission-dialog')), findsOneWidget);
      await tester.tap(find.text('PAN Card Image'));
      await tester.enterText(
        find.descendant(of: find.byKey(const Key('kyc-resubmission-dialog')), matching: find.byType(TextField)),
        'Upload a clear photo',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Request Resubmission'));
      await tester.pumpAndSettle(const Duration(seconds: 5));
      expect(sent?['remarks'], 'Upload a clear photo');
      expect('$sent', contains('pan_document'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });
}
