import 'dart:convert';
import 'dart:io';

import 'package:daalsetu/modules/analytics/view/my_analytics_screen.dart';
import 'package:daalsetu/modules/seller/notifications/model/notification_model.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/services/realtime_notification_service.dart';
import 'package:daalsetu/services/realtime_socket.dart';
import 'package:daalsetu/utils/background_refresh.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Auto refresh and its manners: live events reload the page on screen, and a reload nobody asked for never
/// interrupts with a spinner or a popup.
int _eventId = 0;
void _notificationArrives() => RealtimeSocket.instance
    .handleMessage(jsonEncode({'event': RealtimeSocket.notificationCreated, 'event_id': 'quiet-${_eventId++}'}));

Future<void> _settleEvent(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700)); // the listener's debounce
  await tester.pump();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test'});
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() {
    RealtimeSocket.instance.connected.value = false;
    Get.reset();
  });

  testWidgets('a failed background request opens no popup; one the user asked for does', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    await http.runWithClient(() async {
      Object? failure;
      await BackgroundRefresh.run(() => ApiClient.get(endpoint: '/api/anything/')).catchError((Object e) {
        failure = e;
      });
      await tester.pumpAndSettle();
      expect(failure, isA<ApiRequestException>());
      await tester.pump(const Duration(seconds: 4)); // Allow the offline check to time out.
      expect(find.text('No Internet Connection'), findsNothing);

      await ApiClient.get(endpoint: '/api/anything/').catchError((Object _) => null);
      await tester.pump(const Duration(seconds: 4)); // Allow the offline check to time out.
      await tester.pumpAndSettle();
      expect(find.text('No Internet Connection'), findsOneWidget);
    }, () => MockClient((_) async => throw const SocketException('offline')));
  });

  testWidgets('a notification reloads the page on screen, in the background; a hidden page waits', (tester) async {
    var shown = 0, hidden = 0;
    var quiet = false;
    await tester.pumpWidget(MaterialApp(
      home: Column(
        children: [
          PageAutoRefresh(
            refreshOnOpen: false,
            onRefresh: () async {
              shown++;
              quiet = BackgroundRefresh.active;
            },
            child: const Text('Shown'),
          ),
          TickerMode(
            enabled: false,
            child: PageAutoRefresh(onRefresh: () async => hidden++, child: const Text('Hidden')),
          ),
        ],
      ),
    ));
    await tester.pump();
    expect(shown, 0, reason: 'a page that loads itself is not asked again on opening');

    _notificationArrives();
    await _settleEvent(tester);
    expect((shown, hidden, quiet), (1, 0, true));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('while the live connection is up the timer runs a third as often', (tester) async {
    var calls = 0;
    RealtimeSocket.instance.connected.value = true;
    await tester.pumpWidget(MaterialApp(
      home: PageAutoRefresh(refreshOnOpen: false, onRefresh: () async => calls++, child: const Text('Page')),
    ));
    await tester.pump(const Duration(seconds: 25));
    expect(calls, 0);
    await tester.pump(const Duration(seconds: 6));
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('popups: only notifications with something to read, at most three', () {
    final newest = [
      AppNotificationModel(id: 9, title: '', message: ' '),
      for (var i = 8; i > 0; i--) AppNotificationModel(id: i, title: 'Offer $i'),
    ];
    expect(RealtimeNotificationService.popupsFor(newest).map((n) => n.id), [8, 7, 6]);
  });

  testWidgets('My Analytics filters: a sheet, applied ones as chips; closing it changes nothing', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final asked = <Uri>[];
    final client = MockClient((request) async {
      if (request.url.queryParameters['view'] == 'options') {
        return http.Response(
          jsonEncode({
            'data': {
              'statuses': [
                {'value': 'active', 'label': 'Active'},
                {'value': 'completed', 'label': 'Completed'},
              ],
              'brands': [
                {'id': 4, 'name': 'Rajdhani'},
              ],
            },
          }),
          200,
        );
      }
      asked.add(request.url);
      return http.Response('{"kpis": [], "results": []}', 200);
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(const GetMaterialApp(home: MyAnalyticsScreen()));
      await tester.pumpAndSettle();
      final open = find.byKey(const Key('analytics-filters'));

      // Picked, then closed without applying: no request, nothing kept.
      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('status-completed')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(asked, hasLength(1));
      expect(find.byKey(const Key('applied-status')), findsNothing);

      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(find.byKey(const Key('status-completed'))).selected, isFalse);
      await tester.tap(find.byKey(const Key('status-active')));
      await tester.pumpAndSettle();
      final apply = find.byKey(const Key('filters-apply'));
      expect(tester.getTopLeft(apply).dx, lessThan(tester.getTopLeft(find.byKey(const Key('filters-reset'))).dx));
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(asked.last.queryParameters['status'], 'active');
      expect(find.descendant(of: find.byKey(const Key('applied-status')), matching: find.text('Active')), findsOneWidget);
      expect(find.descendant(of: find.byType(Badge), matching: find.text('1')), findsOneWidget);

      await tester.tap(find.byTooltip('Remove'));
      await tester.pumpAndSettle();
      expect(asked.last.queryParameters.containsKey('status'), isFalse);
      expect(find.byKey(const Key('applied-status')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => client);
  });

  testWidgets('My Analytics refreshes quietly, with the applied filters only', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final asked = <Uri>[];
    var value = '100';
    final client = MockClient((request) async {
      if (request.url.queryParameters['view'] == 'options') return http.Response('{"data": {}}', 200);
      asked.add(request.url);
      return http.Response(
        jsonEncode({
          'kpis': [
            {'label': 'Total Trade Value', 'value': value},
            {'label': 'Total Contracts', 'value': 1},
          ],
          'brand_wise': [
            {'name': 'Rajdhani', 'trade_value': 3, 'contracts': 1},
          ],
          'category_wise': [
            {'name': 'Toor Dal', 'trade_value': 3, 'contracts': 2},
          ],
          'results': [],
        }),
        200,
      );
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(const GetMaterialApp(home: MyAnalyticsScreen()));
      await tester.pumpAndSettle();
      expect(asked, hasLength(1), reason: 'opening asks for the list once');
      expect(find.text('Business performance & trade insights'), findsNothing);

      // One trade list at a time.
      expect(find.text('Rajdhani'), findsOneWidget);
      expect(find.text('Toor Dal'), findsNothing);
      await tester.tap(find.text('Category'));
      await tester.pumpAndSettle();
      expect(find.text('100% of value, 2 contracts'), findsOneWidget);

      // Typed but not applied.
      await tester.enterText(find.byType(TextField).first, 'half typed');
      value = '250';
      _notificationArrives();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();
      expect(asked, hasLength(2));
      expect(asked.last.queryParameters.containsKey('search'), isFalse);
      expect(find.text('250'), findsOneWidget);
      expect(find.text('half typed'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => client);
  });
}
