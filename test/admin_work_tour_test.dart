import 'dart:convert';

import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/modules/admin_guide/admin_task_guide.dart';
import 'package:daalsetu/modules/admin_notifications/controller/admin_notification_controller.dart';
import 'package:daalsetu/modules/contracts/view/contract_view.dart';
import 'package:daalsetu/modules/dashboard/controller/dashboard_controller.dart';
import 'package:daalsetu/modules/dashboard/model/dashboard_model.dart';
import 'package:daalsetu/modules/dashboard/view/dashboard_page.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/routes/app_pages.dart';
import 'package:daalsetu/widgets/app_tour_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The whole work, offer to delivery, through the app's own routes: a guide on a screen its route does not open
/// is not found by a test that brings its own routes.
const _phone = Size(360, 640);
final _requests = <http.Request>[];
bool _hasRecords = true;

class _Dashboard extends DashboardController {
  @override
  Future<void> fetchDashboard({bool silent = false}) async {}
}

class _Profile extends ProfileController {
  @override
  Future<void> fetchProfile({bool showError = false, bool silent = false}) async {}
}

class _Notifications extends AdminNotificationController {
  @override
  Future<void> fetchNotifications({bool isRefresh = false}) async {}
  @override
  Future<void> fetchUnreadCount() async {}
}

http.Response _answer(http.Request request) {
  _requests.add(request);
  final path = request.url.path;
  final Object? record = !_hasRecords
      ? null
      : path.contains('challan')
          ? {'id': 5, 'challan_number': 'DC-5', 'status': 'draft', 'truck_number': 'MH12'}
          : path.contains('contract')
              ? {'id': 7, 'contract_id': 'C-7', 'status': 'active', 'deal_quantity': '10', 'deal_amount': '100'}
              : path.contains('products')
                  ? {
                      'id': 3, 'title': 'Toor', 'amount': '120', 'status': 'available', 'stock_status': 'available',
                      'is_active': true, 'available_quantity': '100', 'packing_weight_kg': '50',
                    }
                  : null;
  final list = [?record];
  final body = path.contains('users')
      ? <Object>[]
      : {'success': true, 'results': list, 'data': list, 'challans': list, 'contracts': <Object>[]};
  return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
}

/// Two rows of the offer and challan cards are too wide only in the test font, whose every letter is a full square.
void _ignoreTestFontRows() {
  final report = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    final known = text.contains('admin_offers_list_screen.dart:') || text.contains('admin_challan_card.dart:');
    if (!(known && details.exceptionAsString().contains('overflowed'))) report?.call(details);
  };
  addTearDown(() => FlutterError.onError = report);
}

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _app(WidgetTester tester, Widget home, Future<void> Function() body, {String code = 'en'}) =>
    http.runWithClient(() async {
      _ignoreTestFontRows();
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(GetMaterialApp(
        translations: AppTranslations(),
        locale: AppTranslations.supportedLanguages.firstWhere((l) => l.code == code).locale,
        fallbackLocale: AppTranslations.fallbackLocale,
        home: home,
        getPages: AppPages.routes,
      ));
      await _wait(tester);
      await body();
      AppTourController.dismiss();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
      Get.deleteAll(force: true);
    }, () => MockClient((request) async => _answer(request)));

const _card = Scaffold(body: SingleChildScrollView(child: LearnTasksCard()));

String _counter(int step, int total) => 'Step @current of @total'.trParams({
      'current': AppTranslations.localizeDigits('$step'),
      'total': AppTranslations.localizeDigits('$total'),
    });

/// Goes through every step of [task]'s screen; each card is whole on the phone, in the chosen language.
Future<void> _walk(WidgetTester tester, AdminTask task, List<String> titles, String last, String code) async {
  expect(Get.currentRoute, task.route);
  for (var i = 0; i < titles.length; i++) {
    final reason = '$code ${task.id} step ${i + 1}';
    expect(find.text(_counter(i + 1, titles.length)), findsOneWidget, reason: reason);
    expect(find.text(titles[i].tr), findsWidgets, reason: reason);
    final step = AdminTaskGuide.steps(task, (_) => GlobalKey(), nothingToWorkOn: titles.length == 1)
        .firstWhere((s) => s.titleKey == titles[i] && find.text(s.descriptionKey.tr).evaluate().isNotEmpty);
    final text = step.descriptionKey.tr;
    if (code != 'en') expect(RegExp('[A-Za-z]').hasMatch(text), isFalse, reason: text);
    final button = find.text((i == titles.length - 1 ? last : 'Next').tr);
    for (final part in [find.text(text), button]) {
      final box = tester.getRect(part);
      expect((Offset.zero & _phone).contains(box.topLeft) && (Offset.zero & _phone).contains(box.bottomRight - const Offset(1, 1)),
          isTrue, reason: '$reason: $box is off the screen');
    }
    expect(find.text({'en': 'Close', 'hi': 'बंद करें', 'mr': 'बंद करा', 'gu': 'બંધ કરો'}[code]!), findsOneWidget, reason: reason);
    expect(tester.takeException(), isNull, reason: reason);
    await tester.tap(button);
    await _wait(tester);
  }
}

const _titles = {
  AdminTask.createOffer: [
    'Which goods, and whose', 'Who will see this offer', 'How much goods, at what price', 'When, and from where',
    'Now create the offer',
  ],
  AdminTask.approveDeal: ['How many buyers want it', 'See the bids and approve the deal'],
  AdminTask.acceptBid: ['This is the contract', "Accept a transporter's bid"],
  AdminTask.createChallan: [
    'Start from the accepted bid', 'Seller and buyer', 'Check the goods', 'Vehicle and driver', 'Now save the challan',
  ],
  AdminTask.dispatchGoods: ['Where the goods are', 'When the goods leave', 'When the goods reach'],
};

const _emptyTitles = {
  AdminTask.approveDeal: ['No offer yet'],
  AdminTask.acceptBid: ['No contract yet'],
  AdminTask.dispatchGoods: ['No challan yet'],
};

Iterable<http.Request> get _writes => _requests.where((r) => r.method != 'GET');

void main() {
  setUp(() {
    Get.testMode = true;
    _requests.clear();
    _hasRecords = true;
    AdminTaskGuide.requested = null;
    SharedPreferences.setMockInitialValues({'access_token': 'dummy_token'});
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  for (final code in ['en', 'hi', 'mr', 'gu']) {
    testWidgets('one press shows the whole work, screen after screen, and sends nothing ($code)', (tester) async {
      await _app(tester, _card, code: code, () async {
        await tester.tap(find.byKey(const Key('learn-all')));
        await _wait(tester);
        for (final task in AdminTask.values) {
          await _walk(tester, task, _titles[task]!, task == AdminTask.values.last ? 'Finish' : 'Next work', code);
          expect(await AdminTaskGuide.isDone(task), isTrue);
        }
        expect(_writes, isEmpty);
        // Back leads to where it began, not through every screen again.
        Get.back<void>();
        await _wait(tester);
        expect(find.byKey(const Key('learn-all')), findsOneWidget);
        expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(AdminTask.values.length));
      });
    });

    testWidgets('with nothing in the lists yet it says what comes first, and still goes on ($code)', (tester) async {
      _hasRecords = false;
      await _app(tester, _card, code: code, () async {
        await tester.tap(find.byKey(const Key('learn-all')));
        await _wait(tester);
        for (final task in AdminTask.values) {
          await _walk(tester, task, _emptyTitles[task] ?? _titles[task]!,
              task == AdminTask.values.last ? 'Finish' : 'Next work', code);
          expect(await AdminTaskGuide.isDone(task), !_emptyTitles.containsKey(task));
        }
      });
    });
  }

  for (final task in AdminTask.values) {
    testWidgets('the card opens ${task.id} on the screen its route really shows', (tester) async {
      await _app(tester, _card, () async {
        await tester.tap(find.byKey(Key('learn-${task.id}')));
        await _wait(tester);
        await _walk(tester, task, _titles[task]!, 'Finish', 'en');
        expect(Get.currentRoute, task.route, reason: 'only this work was asked for');
      });
    });
  }

  testWidgets('Close on any screen ends the whole tour', (tester) async {
    await _app(tester, _card, () async {
      await tester.tap(find.byKey(const Key('learn-all')));
      await _wait(tester);
      await tester.tap(find.text('Close'));
      await _wait(tester);
      expect(Get.currentRoute, AdminTask.createOffer.route);
      expect(find.textContaining('Step 1 of'), findsNothing);
      expect(await AdminTaskGuide.isDone(AdminTask.createOffer), isFalse);
    });
  });

  testWidgets('a Super Admin is shown the bids button on the contract itself', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': 'super_admin'});
    await _app(tester, _card, () async {
      await tester.tap(find.byKey(const Key('learn-accept_bid')));
      await _wait(tester);
      await tester.tap(find.text('Next'));
      await _wait(tester);
      expect(find.text(_counter(2, 2)), findsOneWidget);
      expect(find.textContaining('Press this button to see what each transporter asks'), findsOneWidget);
    });
  });

  testWidgets('a Super Admin goes on from the contracts to the challan', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': 'super_admin'});
    await _app(tester, _card, () async {
      AdminTaskGuide.open(AdminTask.acceptBid, then: [AdminTask.createChallan]);
      await _wait(tester);
      await tester.tap(find.text('Next'));
      await _wait(tester);
      await tester.tap(find.text('Next work'));
      await _wait(tester);
      expect(Get.currentRoute, AdminTask.createChallan.route);
      expect(find.text('Start from the accepted bid'), findsOneWidget);
    });
  });

  for (final role in ['admin', 'buyer']) {
    testWidgets('Contracts opened by a $role never starts the guide by itself', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': role});
      await _app(tester, const ContractsScreen(), () async {
        expect(find.textContaining('Step 1 of'), findsNothing);
        expect(find.text('Not now'), findsNothing);
        expect(find.byKey(const Key('admin-task-help')), role == 'admin' ? findsOneWidget : findsNothing);
      });
    });
  }

  for (final hidden in [false, true]) {
    testWidgets('the dashboard tour ${hidden ? 'ends there when the work card is hidden' : 'goes on to the first work screen'}',
        (tester) async {
      if (hidden) await AdminTaskGuide.hideCard();
      Get.put<DashboardController>(_Dashboard())
        ..isLoading.value = false
        ..dashboardData.value = DashboardModel.fromJson({'header': <String, dynamic>{}, 'kpis': <String, dynamic>{}});
      Get.put<ProfileController>(_Profile());
      Get.put<AdminNotificationController>(_Notifications());
      AdminDashboardScreen.resetTourSession();
      await _app(tester, AdminDashboardScreen(), () async {
        expect(find.text('Close'), findsOneWidget);
        await tester.tap(find.text('Take a Tour'));
        await _wait(tester);
        for (var i = 0; i < 10 && find.text('Next').evaluate().isNotEmpty; i++) {
          await tester.tap(find.text('Next'));
          await _wait(tester);
        }
        await tester.tap(find.text(hidden ? 'Finish' : 'Show the work'));
        await _wait(tester);
        await _wait(tester);
        expect(find.text('Which goods, and whose'), hidden ? findsNothing : findsOneWidget);
        if (!hidden) expect(Get.currentRoute, AdminTask.createOffer.route);
      });
    });
  }
}
