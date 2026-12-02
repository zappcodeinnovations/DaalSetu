import 'package:daalsetu/modules/transporter/drivers/model/driver_model.dart';
import 'package:daalsetu/modules/transporter/vehicles/view/create_driver_sheet.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Create Driver inside Assign Driver (as the web vehicle form): name, phone number, licence number and an
/// optional licence expiry; the same checks as the web panel, then the new driver is handed back to be picked.
void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  DriverModel driver(int id) => DriverModel.fromJson({
    'id': id,
    'driver_name': 'Ramesh',
    'phone_number': '9876543210',
    'license_number': 'MH1234567',
    'status': 'active',
  });

  /// Opens the panel from a button, as the Assign Driver sheet does; [result] receives what it closes with.
  Future<void> open(
    WidgetTester tester,
    CreateDriverCall onCreate,
    void Function(DriverModel?) result,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open'),
                onPressed: () async => result(await showCreateDriverSheet(context, onCreate: onCreate)),
                child: const Text('Create Driver'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open')));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, {String name = '', String phone = '', String license = ''}) async {
    await tester.enterText(find.byKey(const ValueKey('new-driver-name')), name);
    await tester.enterText(find.byKey(const ValueKey('new-driver-phone')), phone);
    await tester.enterText(find.byKey(const ValueKey('new-driver-license')), license);
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('new-driver-save')));
    await tester.pumpAndSettle();
  }

  testWidgets('empty fields say what is missing and nothing is sent', (tester) async {
    var calls = 0;
    await open(tester, ({required name, required phone, required license, expiry}) async {
      calls++;
      return driver(1);
    }, (_) {});
    await save(tester);
    expect(find.text('Please enter driver name.'), findsOneWidget);
    expect(find.text('Please enter phone number.'), findsOneWidget);
    expect(find.text('Please enter license number.'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('the phone number needs 10 to 15 digits', (tester) async {
    var calls = 0;
    await open(tester, ({required name, required phone, required license, expiry}) async {
      calls++;
      return driver(1);
    }, (_) {});
    await fill(tester, name: 'Ramesh', phone: '98765', license: 'MH12');
    await save(tester);
    expect(find.text('Phone number must be 10 to 15 digits.'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('the licence is sent in capitals without spaces, no expiry when none is picked', (tester) async {
    Map<String, String?>? sent;
    DriverModel? closedWith = driver(0);
    await open(tester, ({required name, required phone, required license, expiry}) async {
      sent = {'name': name, 'phone': phone, 'license': license, 'expiry': expiry};
      return driver(7);
    }, (d) => closedWith = d);
    await fill(tester, name: '  Ramesh Kumar ', phone: '9876543210', license: 'mh 12 2020 0001');
    await save(tester);
    expect(sent, {'name': 'Ramesh Kumar', 'phone': '9876543210', 'license': 'MH1220200001', 'expiry': null});
    // The sheet closes with the new driver so it can be picked for the vehicle at once.
    expect(closedWith?.id, 7);
    expect(find.byKey(const ValueKey('new-driver-save')), findsNothing);
  });

  testWidgets('what the server refuses is shown under its field and the panel stays open', (tester) async {
    DriverModel? closedWith;
    await open(tester, ({required name, required phone, required license, expiry}) async {
      throw const ApiRequestException(
        'Driver with this license number already exists.',
        fieldErrors: {'license_number': 'Driver with this license number already exists.'},
      );
    }, (d) => closedWith = d);
    await fill(tester, name: 'Ramesh', phone: '9876543210', license: 'MH1234567');
    await save(tester);
    expect(find.text('Driver with this license number already exists.'), findsOneWidget);
    expect(find.byKey(const ValueKey('new-driver-save')), findsOneWidget);
    expect(closedWith, isNull);

    // Typing in that field clears its message.
    await tester.enterText(find.byKey(const ValueKey('new-driver-license')), 'MH7654321');
    await tester.pump();
    expect(find.text('Driver with this license number already exists.'), findsNothing);
  });

  testWidgets('an error that is not about one field is said once', (tester) async {
    await open(tester, ({required name, required phone, required license, expiry}) async {
      throw const ApiRequestException('Select the transporter first.');
    }, (_) {});
    await fill(tester, name: 'Ramesh', phone: '9876543210', license: 'MH1234567');
    await save(tester);
    expect(find.text('Select the transporter first.'), findsOneWidget);
  });

  testWidgets('Cancel closes the panel without saving', (tester) async {
    var calls = 0;
    DriverModel? closedWith = driver(0);
    await open(tester, ({required name, required phone, required license, expiry}) async {
      calls++;
      return driver(1);
    }, (d) => closedWith = d);
    await tester.tap(find.byKey(const ValueKey('new-driver-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('new-driver-save')), findsNothing);
    expect(closedWith, isNull);
    expect(calls, 0);
  });
}
