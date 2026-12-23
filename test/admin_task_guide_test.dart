import 'dart:convert';

import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/modules/admin_dc/view/admin_create_dc_view.dart';
import 'package:daalsetu/modules/admin_guide/admin_task_guide.dart';
import 'package:daalsetu/modules/products/view/add_product.dart';
import 'package:daalsetu/routes/app_pages.dart';
import 'package:daalsetu/widgets/app_tour_overlay.dart';
import 'package:flutter/material.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The guide on the real Create Offer and Create Challan screens, on a small phone, in all four languages.
const _phone = Size(360, 640);

/// Everything the screens asked the server; the guide must never add anything but reads.
final _requests = <http.Request>[];
bool _hasContract = true;
List<String> _permissions = const [];

http.Response _answer(http.Request request) {
  _requests.add(request);
  final path = request.url.path;
  Object body = {'success': true, 'data': []};
  if (path.contains('categor')) {
    body = {
      'data': [
        {'id': 1, 'category_name': 'Toor'},
      ],
    };
  } else if (path.endsWith('/user/')) {
    body = {'data': {'id': 9, 'role': 'sub_admin', 'permission_codes': _permissions}};
  } else if (path.contains('users')) {
    body = [
      {'id': 2, 'role': 'seller', 'is_active': true, 'first_name': 'Ram', 'last_name': '', 'mobile': '98'},
    ];
  } else if (path.contains('transport-bids')) {
    body = {
      'contracts': [
        if (_hasContract) {'id': 7},
      ],
    };
  } else if (path.contains('contract')) {
    body = {
      'results': [
        {'id': 7, 'contract_id': 'C-7', 'status': 'active', 'deal_quantity': '10', 'deal_amount': '100'},
      ],
    };
  }
  return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
}

Future<void> _run(WidgetTester tester, Future<void> Function() body) =>
    http.runWithClient(body, () => MockClient((request) async => _answer(request)));

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _show(WidgetTester tester, Widget home, {String code = 'en'}) async {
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
}

/// Ends the page, so nothing of it runs into the next test.
Future<void> _close(WidgetTester tester) async {
  AppTourController.dismiss();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
  Get.deleteAll(force: true);
}

String _counter(int step, int total) => 'Step @current of @total'.trParams({
      'current': AppTranslations.localizeDigits('$step'),
      'total': AppTranslations.localizeDigits('$total'),
    });

/// Goes through every step; each card must be whole on the screen with its button in reach, and the part it
/// talks about must be on the screen too.
Future<void> _walk(WidgetTester tester, AdminTask task, int total, {required String code}) async {
  final screen = Offset.zero & _phone;
  // The challan screen opened from a contract has its own steps.
  final titles = task == AdminTask.createChallan
      ? AdminTaskGuide.contractChallanSteps((_) => GlobalKey(), nothingToWorkOn: total == 1)
      : AdminTaskGuide.steps(task, (_) => GlobalKey());
  expect(titles, hasLength(total));
  for (var i = 0; i < total; i++) {
    expect(find.text(_counter(i + 1, total)), findsOneWidget, reason: '$code step ${i + 1}');
    expect(find.text(titles[i].titleKey.tr), findsWidgets);
    final text = find.text(titles[i].descriptionKey.tr);
    expect(text, findsOneWidget);
    if (code != 'en') {
      expect(RegExp('[A-Za-z]').hasMatch(tester.widget<Text>(text).data!), isFalse, reason: titles[i].descriptionKey);
    }
    final next = find.text((i == total - 1 ? 'Finish' : 'Next').tr);
    for (final part in [find.text(_counter(i + 1, total)), text, next]) {
      final box = tester.getRect(part);
      expect(screen.contains(box.topLeft) && screen.contains(box.bottomRight - const Offset(1, 1)), isTrue,
          reason: '$code step ${i + 1}: $box is off the screen');
    }
    expect(tester.takeException(), isNull);
    await tester.tap(next);
    await _wait(tester);
  }
  expect(find.text(_counter(total, total)), findsNothing);
}

Iterable<http.Request> get _writes => _requests.where((r) => r.method != 'GET');

void main() {
  setUp(() {
    Get.testMode = true;
    _requests.clear();
    _hasContract = true;
    _permissions = const [];
    AdminTaskGuide.requested = null;
    SharedPreferences.setMockInitialValues({'access_token': 'dummy_token'});
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  for (final code in ['en', 'hi', 'mr', 'gu']) {
    testWidgets('create offer: asked once, every step fits the phone, nothing is sent ($code)', (tester) async {
      await _run(tester, () async {
        await _show(tester, const AddProductScreen(), code: code);
        expect(find.text('Do you want to learn to create an offer?'.tr), findsOneWidget);
        expect(find.text('हिन्दी'), findsOneWidget, reason: 'the language can be chosen in the question');
        await tester.tap(find.text('Yes, show me'.tr));
        await _wait(tester);
        await _walk(tester, AdminTask.createOffer, 5, code: code);
        expect(await AdminTaskGuide.isDone(AdminTask.createOffer), isTrue);
        expect(_writes, isEmpty);
        // Back at the start of the form.
        expect(tester.getRect(find.text('Offer information'.tr)).top, inInclusiveRange(0, 200));

        await _close(tester);
        await _show(tester, const AddProductScreen(), code: code);
        expect(find.text('Do you want to learn to create an offer?'.tr), findsNothing);
        await tester.tap(find.byKey(const Key('admin-task-help')));
        await _wait(tester);
        expect(find.text(_counter(1, 5)), findsOneWidget);
        await _close(tester);
      });
    });

    testWidgets('create challan: every step fits the phone, nothing is sent ($code)', (tester) async {
      await _run(tester, () async {
        await _show(tester, const AdminCreateChallanView(), code: code);
        await tester.tap(find.text('Yes, show me'.tr));
        await _wait(tester);
        await _walk(tester, AdminTask.createChallan, 4, code: code);
        expect(await AdminTaskGuide.isDone(AdminTask.createChallan), isTrue);
        expect(_writes, isEmpty);
        await _close(tester);
      });
    });

    testWidgets('create challan without a contract: says what comes first and is not done ($code)', (tester) async {
      _hasContract = false;
      await _run(tester, () async {
        await _show(tester, const AdminCreateChallanView(), code: code);
        await tester.tap(find.text('Yes, show me'.tr));
        await _wait(tester);
        await _walk(tester, AdminTask.createChallan, 1, code: code);
        expect(await AdminTaskGuide.isDone(AdminTask.createChallan), isFalse);
        await _close(tester);

        // Once there is a contract the real guide is offered.
        _hasContract = true;
        await _show(tester, const AdminCreateChallanView(), code: code);
        await tester.tap(find.text('Yes, show me'.tr));
        await _wait(tester);
        expect(find.text(_counter(1, 4)), findsOneWidget);
        await _close(tester);
      });
    });
  }

  testWidgets('"Not now" is not learned, and it does not ask again', (tester) async {
    await _run(tester, () async {
      await _show(tester, const AddProductScreen());
      await tester.tap(find.text('Not now'));
      await _wait(tester);
      expect(await AdminTaskGuide.isDone(AdminTask.createOffer), isFalse);
      await _close(tester);
      await _show(tester, const AddProductScreen());
      expect(find.text('Not now'), findsNothing);
      await _close(tester);
    });
  });

  testWidgets('Close in the middle is not learned', (tester) async {
    await _run(tester, () async {
      await _show(tester, const AddProductScreen());
      await tester.tap(find.text('Yes, show me'));
      await _wait(tester);
      await tester.tap(find.text('Next'));
      await _wait(tester);
      await tester.tap(find.text('Close'));
      await _wait(tester);
      expect(find.text(_counter(2, 5)), findsNothing);
      expect(await AdminTaskGuide.isDone(AdminTask.createOffer), isFalse);
      await _close(tester);
    });
  });

  testWidgets('taps during the tour do not reach the form behind it', (tester) async {
    await _run(tester, () async {
      await _show(tester, const AdminCreateChallanView());
      await tester.tap(find.text('Yes, show me'));
      await _wait(tester);
      await tester.tap(find.text('Tap to Select Contract / Accepted Bid'), warnIfMissed: false);
      await _wait(tester);
      expect(find.text('Select Confirmed Contract / Bid'), findsNothing);
      await _close(tester);
    });
  });

  testWidgets('the tour closes when another page opens, and does not count as done', (tester) async {
    var finished = 0;
    final ends = <TourEnd>[];
    final target = GlobalKey();
    await _show(tester, Scaffold(body: Center(child: SizedBox(key: target, width: 50, height: 50))));
    final step = AppTourStep(targetKey: target, titleKey: 'Learn the work', descriptionKey: 'Not now');
    void start(List<AppTourStep> steps) => AppTourController.start(
          context: target.currentContext!,
          steps: steps,
          onFinish: () async => finished++,
          onEnd: ends.add,
        );
    start([step]);
    await _wait(tester);
    expect(find.text('Learn the work'), findsOneWidget);
    Get.to(() => const Scaffold(body: Text('Other page')));
    await _wait(tester);
    expect(find.text('Other page'), findsOneWidget);
    expect(find.text('Learn the work'), findsNothing);
    Get.back<void>();
    await _wait(tester);

    // No step on the screen: nothing was shown, so nothing is done.
    start([AppTourStep(targetKey: GlobalKey(), titleKey: 'Learn the work', descriptionKey: 'Not now')]);
    expect(ends, [TourEnd.interrupted, TourEnd.interrupted]);
    expect(finished, 0);
    await _close(tester);
  });

  group('the card on the dashboard', () {
    Future<void> card(WidgetTester tester) =>
        _show(tester, const Scaffold(body: SingleChildScrollView(child: LearnTasksCard())));

    testWidgets('opens the task without asking again, then shows it learned', (tester) async {
      await _run(tester, () async {
        await card(tester);
        expect(find.byKey(const Key('learn-create_challan')), findsOneWidget);
        await tester.tap(find.byKey(const Key('learn-create_offer')));
        await _wait(tester);
        await _wait(tester);
        expect(find.text('Yes, show me'), findsNothing);
        await _walk(tester, AdminTask.createOffer, 5, code: 'en');
        Get.back<void>();
        await _wait(tester);
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
        await _close(tester);
      });
    });

    testWidgets('can be hidden and brought back', (tester) async {
      await _run(tester, () async {
        await card(tester);
        await tester.tap(find.byKey(const Key('learn-card-hide')));
        await _wait(tester);
        expect(find.text('Learn the work'), findsNothing);
        await AdminTaskGuide.showCard();
        await _wait(tester);
        expect(find.text('Learn the work'), findsOneWidget);
        await _close(tester);
      });
    });

    testWidgets('a Sub Admin sees only the work it is allowed', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': 'sub_admin'});
      _permissions = const ['create_challans'];
      await _run(tester, () async {
        await card(tester);
        expect(find.byKey(const Key('learn-create_challan')), findsOneWidget);
        expect(find.byKey(const Key('learn-create_offer')), findsNothing);
        await _close(tester);
        _permissions = const [];
        await card(tester);
        expect(find.text('Learn the work'), findsNothing);
        await _close(tester);
      });
    });

    testWidgets('a buyer never sees it', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': 'buyer'});
      await card(tester);
      expect(find.text('Learn the work'), findsNothing);
      await _close(tester);
    });
  });
}
