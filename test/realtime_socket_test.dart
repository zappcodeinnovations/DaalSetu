import 'dart:convert';

import 'package:daalsetu/services/realtime_socket.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final socket = RealtimeSocket.instance;

  String event(String name, String id, {String entity = '17'}) =>
      jsonEncode({'event': name, 'event_id': id, 'entity_id': entity, 'data': {}});

  test('the endpoint is the wss address of the API server', () {
    expect(RealtimeSocket.endpoint.scheme, 'wss');
    expect(RealtimeSocket.endpoint.path, '/ws/realtime/');
  });

  testWidgets('a screen reloads once per burst, only for its record, and catches up after a reconnect',
      (tester) async {
    var reloads = 0;
    final listener = socket.listen(
      {RealtimeSocket.negotiationUpdated},
      () => reloads++,
      where: (e) => e['entity_id'] == '17',
      debounce: const Duration(milliseconds: 100),
    );

    socket.handleMessage(jsonEncode({'event': 'connected', 'user_id': '5'}));
    expect(socket.connected.value, isTrue);

    // The same event through two rooms, plus a second change right after: one reload.
    socket.handleMessage(event(RealtimeSocket.negotiationUpdated, 'a'));
    socket.handleMessage(event(RealtimeSocket.negotiationUpdated, 'a'));
    socket.handleMessage(event(RealtimeSocket.negotiationUpdated, 'b'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(reloads, 1);

    // Another negotiation, another kind of event, or a pong: nothing.
    socket.handleMessage(event(RealtimeSocket.negotiationUpdated, 'c', entity: '99'));
    socket.handleMessage(event(RealtimeSocket.offerUpdated, 'd'));
    socket.handleMessage(jsonEncode({'event': 'pong'}));
    socket.handleMessage('not json');
    await tester.pump(const Duration(milliseconds: 150));
    expect(reloads, 1);

    // Connected again after a drop: reload, changes may have been missed meanwhile.
    socket.handleMessage(jsonEncode({'event': 'connected', 'user_id': '5'}));
    await tester.pump(const Duration(milliseconds: 150));
    expect(reloads, 2);

    listener.cancel();
    socket.handleMessage(event(RealtimeSocket.negotiationUpdated, 'e'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(reloads, 2);
    socket.disconnect();
    expect(socket.connected.value, isFalse);
  });
}
