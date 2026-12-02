import 'package:daalsetu/modules/admin_catalog/config/admin_actions.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_record_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The vehicle form has "Create Driver" beside Assign driver (as the web form): the admin picks the
/// transporter first, makes the driver, and the new driver is picked with its phone and licence filled in.
void main() {
  testWidgets('Create Driver needs the transporter first, then picks the new driver and fills its details', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final drivers = <String, List<AdminOption>>{
      '1': [const AdminOption('7', 'Prem (7585859594)', extras: {'phone': '7585859594', 'license': 'MH12202612453'})],
    };
    final createdFor = <String>[];
    Future<List<AdminOption>> transporters() async => const [AdminOption('1', 'Fast Movers')];
    Future<List<AdminOption>> driversOf(String transporter, String? vehicle) async => drivers[transporter] ?? const [];
    Future<AdminOption?> createDriver(BuildContext context, String transporterId) async {
      createdFor.add(transporterId);
      const created = AdminOption('9', 'Ravi (9000000009)', extras: {'phone': '9000000009', 'license': 'MH14201111111'});
      drivers[transporterId] = [...?drivers[transporterId], created];
      return created;
    }

    final config = AdminModuleConfig(
      key: 'vehicles_demo',
      title: 'Vehicles',
      icon: Icons.local_shipping_outlined,
      listEndpoint: '/api/vehicles/',
      titleKeys: const ['vehicle_number'],
      createEndpoint: '/api/vehicles/',
      fields: [
        AdminFieldConfig('transporter_id', 'Transporter', optionsLoader: transporters),
        AdminFieldConfig(
          'driver_profile_id',
          'Assign driver',
          dependsOn: 'transporter_id',
          dependentOptionsLoader: driversOf,
          createLabel: 'Create Driver',
          createOption: createDriver,
        ),
        const AdminFieldConfig('driver_phone_number', 'Driver phone number', derivedFrom: 'driver_profile_id', derivedKey: 'phone'),
        const AdminFieldConfig('driver_license_number', 'Driver license number', derivedFrom: 'driver_profile_id', derivedKey: 'license'),
      ],
    );

    await tester.pumpWidget(MaterialApp(home: AdminRecordFormScreen(config: config)));
    await tester.pumpAndSettle();

    expect(find.text('Create Driver'), findsOneWidget);
    await tester.tap(find.text('Transporter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fast Movers').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('create-option-driver_profile_id')));
    await tester.pumpAndSettle();
    expect(createdFor, ['1']);
    // The new driver is selected, and the read-only phone / licence follow it.
    expect(find.text('Ravi (9000000009)'), findsOneWidget);
    expect(find.text('9000000009'), findsOneWidget);
    expect(find.text('MH14201111111'), findsOneWidget);

    // It is in the list now, next to the driver that was already there.
    await tester.tap(find.text('Ravi (9000000009)'));
    await tester.pumpAndSettle();
    expect(find.text('Prem (7585859594)'), findsWidgets);
  });

  testWidgets('without a transporter nothing is created', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    var created = 0;
    Future<List<AdminOption>> transporters() async => const [AdminOption('1', 'Fast Movers')];
    final config = AdminModuleConfig(
      key: 'vehicles_demo',
      title: 'Vehicles',
      icon: Icons.local_shipping_outlined,
      listEndpoint: '/api/vehicles/',
      titleKeys: const ['vehicle_number'],
      createEndpoint: '/api/vehicles/',
      fields: [
        AdminFieldConfig('transporter_id', 'Transporter', optionsLoader: transporters),
        AdminFieldConfig(
          'driver_profile_id',
          'Assign driver',
          dependsOn: 'transporter_id',
          dependentOptionsLoader: (parent, vehicle) async => const [],
          createLabel: 'Create Driver',
          createOption: (context, parent) async {
            created++;
            return null;
          },
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp(home: AdminRecordFormScreen(config: config)));
    await tester.pumpAndSettle();
    expect(find.text('Select the Transporter first.'), findsOneWidget); // the picker's own hint
    await tester.tap(find.byKey(const ValueKey('create-option-driver_profile_id')));
    await tester.pumpAndSettle();
    expect(created, 0);
  });

  testWidgets('a cancelled Create Driver changes nothing', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    var asked = 0;
    Future<List<AdminOption>> transporters() async => const [AdminOption('1', 'Fast Movers')];
    final config = AdminModuleConfig(
      key: 'vehicles_demo',
      title: 'Vehicles',
      icon: Icons.local_shipping_outlined,
      listEndpoint: '/api/vehicles/',
      titleKeys: const ['vehicle_number'],
      createEndpoint: '/api/vehicles/',
      fields: [
        AdminFieldConfig('transporter_id', 'Transporter', optionsLoader: transporters),
        AdminFieldConfig(
          'driver_profile_id',
          'Assign driver',
          dependsOn: 'transporter_id',
          dependentOptionsLoader: (parent, vehicle) async => const [],
          createLabel: 'Create Driver',
          createOption: (context, parent) async {
            asked++;
            return null;
          },
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp(home: AdminRecordFormScreen(config: config)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transporter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fast Movers').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create-option-driver_profile_id')));
    await tester.pumpAndSettle();
    expect(asked, 1);
    // Cancelled: no driver is picked and the other fields stay as they were.
    expect(find.text('Select the Transporter first.'), findsNothing);
    expect(find.text('No free active choice for this Transporter.'), findsOneWidget);
  });

  test('the registered vehicle form offers Create Driver on its driver picker', () {
    final field = AdminModules.byKey('vehicles').fields.firstWhere((f) => f.key == 'driver_profile_id');
    expect(field.createLabel, 'Create Driver');
    expect(field.createOption, isNotNull);
    expect(field.dependsOn, 'transporter_id');
  });
}
