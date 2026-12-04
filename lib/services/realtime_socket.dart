import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../comman/api_url.dart';
import '../utils/app_preferences.dart';
import '../utils/background_refresh.dart';
import 'auth_services.dart';

/// Live updates from the server over one WebSocket (`wss://<server>/ws/realtime/`).
///
/// The server sends a small event whenever something changes - a counter offer, a new offer or
/// requirement, a challan step, a new notification - e.g.
/// `{"event": "negotiation.updated", "event_id": "...", "entity_id": "17", "data": {...}}`.
/// Screens listen to the events they show and reload themselves (see [RealtimeRefresh]); the data is
/// always fetched through the normal API, the socket only says "this changed".
///
/// The app logs in with its access token (Authorization header). The socket reconnects by itself (with
/// growing pauses, and at once when the app comes back to the foreground), refreshes an expired token,
/// and joins its subscriptions again after a reconnect. After a reconnect it sends
/// [reconnected] so screens can catch up on what they missed while offline.
class RealtimeSocket with WidgetsBindingObserver {
  RealtimeSocket._();

  static final RealtimeSocket instance = RealtimeSocket._();

  // Event names (the contract with brokers_app/realtime/events.py on the server).
  static const negotiationUpdated = 'negotiation.updated';
  static const offerCreated = 'offer.created';
  static const offerUpdated = 'offer.updated';
  static const rfqCreated = 'rfq.created';
  static const rfqUpdated = 'rfq.updated';
  static const challanUpdated = 'challan.updated';
  static const notificationCreated = 'notification.created';
  static const dashboardUpdated = 'dashboard.updated';

  /// Sent by the app itself after the connection came back: reload, events may have been missed.
  static const reconnected = 'realtime.reconnected';

  /// Close code for "not logged in" (the server's CLOSE_UNAUTHENTICATED).
  static const _closeUnauthenticated = 4401;

  final StreamController<Map<String, dynamic>> _events = StreamController<Map<String, dynamic>>.broadcast();
  final ValueNotifier<bool> connected = ValueNotifier<bool>(false);

  WebSocket? _socket;
  bool _wanted = false;
  bool _connecting = false;
  bool _hadConnection = false;
  bool _observing = false;
  bool _triedRefresh = false;
  int _attempt = 0;
  int _generation = 0;
  Timer? _retry;
  final Map<String, int> _subscriptions = {};
  final List<String> _recentEventIds = [];

  Stream<Map<String, dynamic>> get events => _events.stream;

  static Uri get endpoint =>
      Uri.parse('${ApiUrls.baseUrl.replaceFirst(RegExp(r'^http'), 'ws')}/ws/realtime/');

  /// Open the connection (after login / on app start when signed in). Safe to call again.
  Future<void> connect() async {
    _wanted = true;
    if (!_observing) {
      _observing = true;
      WidgetsBinding.instance.addObserver(this);
    }
    if (_socket != null || _connecting) return;
    await _open();
  }

  /// Close it for good (logout). Subscriptions are forgotten.
  void disconnect() {
    _wanted = false;
    _generation++;
    _retry?.cancel();
    _retry = null;
    _subscriptions.clear();
    _hadConnection = false;
    _attempt = 0;
    final socket = _socket;
    _socket = null;
    connected.value = false;
    socket?.close(1000).catchError((_) {});
  }

  /// Join the live room of one record (kind: negotiation / offer / rfq). Counted, so two screens on the
  /// same record can both subscribe; the room is left when the last one unsubscribes.
  void subscribe(String kind, Object id) {
    final key = '$kind:$id';
    final count = (_subscriptions[key] ?? 0) + 1;
    _subscriptions[key] = count;
    if (count == 1) _send({'action': 'subscribe', 'kind': kind, 'id': id});
  }

  void unsubscribe(String kind, Object id) {
    final key = '$kind:$id';
    final count = (_subscriptions[key] ?? 0) - 1;
    if (count > 0) {
      _subscriptions[key] = count;
      return;
    }
    if (_subscriptions.remove(key) != null) _send({'action': 'unsubscribe', 'kind': kind, 'id': id});
  }

  /// Calls [onEvent] (at most once per [debounce]) for the named events, plus [reconnected]. [where]
  /// narrows it to one record, e.g. `(e) => e['entity_id'] == '17'`.
  RealtimeListener listen(
    Set<String> names,
    FutureOr<void> Function() onEvent, {
    bool Function(Map<String, dynamic> event)? where,
    Duration debounce = const Duration(milliseconds: 600),
  }) {
    final listener = RealtimeListener._(onEvent, debounce);
    listener._subscription = events.listen((event) {
      final name = event['event']?.toString() ?? '';
      if (name == reconnected || (names.contains(name) && (where == null || where(event)))) {
        listener._fire();
      }
    });
    return listener;
  }

  // ----- connection -----

  Future<void> _open() async {
    final generation = ++_generation;
    _connecting = true;
    try {
      final token = await AppPreferences.getAccessToken();
      if (token == null || token.isEmpty || !_wanted) return;
      final socket = await WebSocket.connect(
        endpoint.toString(),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));
      if (generation != _generation || !_wanted) {
        socket.close(1000).catchError((_) {});
        return;
      }
      socket.pingInterval = const Duration(seconds: 25);
      _socket = socket;
      socket.listen(
        handleMessage,
        onDone: () => _onClosed(generation, socket.closeCode),
        onError: (_) => _onClosed(generation, null),
        cancelOnError: true,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Realtime: connect failed ($e)');
      if (generation == _generation) _scheduleRetry();
    } finally {
      if (generation == _generation) _connecting = false;
    }
  }

  /// One message from the server (public for tests).
  @visibleForTesting
  void handleMessage(dynamic raw) {
    Map<String, dynamic> event;
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is! Map) return;
      event = Map<String, dynamic>.from(decoded);
    } catch (_) {
      return;
    }
    final name = event['event']?.toString() ?? '';
    if (name == 'connected') {
      connected.value = true;
      _attempt = 0;
      _triedRefresh = false;
      for (final key in _subscriptions.keys) {
        final cut = key.indexOf(':');
        _send({'action': 'subscribe', 'kind': key.substring(0, cut), 'id': key.substring(cut + 1)});
      }
      if (_hadConnection) _events.add({'event': reconnected});
      _hadConnection = true;
      return;
    }
    // The same event can come through two rooms (own channel + the record's room): pass it on once.
    final id = event['event_id']?.toString();
    if (id == null || id.isEmpty) return; // pong / subscribed / denied ...
    if (_recentEventIds.contains(id)) return;
    _recentEventIds.add(id);
    if (_recentEventIds.length > 200) _recentEventIds.removeAt(0);
    _events.add(event);
  }

  Future<void> _onClosed(int generation, int? code) async {
    if (generation != _generation) return;
    _socket = null;
    connected.value = false;
    if (!_wanted) return;
    if (code == _closeUnauthenticated) {
      // The access token expired: get a new one once, then try again; otherwise wait for the next login.
      if (_triedRefresh) {
        _wanted = false;
        return;
      }
      _triedRefresh = true;
      String? token;
      try {
        token = await AuthService.refreshAccessToken();
      } catch (_) {}
      if (token == null || token.isEmpty) {
        _wanted = false;
        return;
      }
      if (_wanted && generation == _generation) await _open();
      return;
    }
    _scheduleRetry();
  }

  void _scheduleRetry() {
    if (!_wanted) return;
    _retry?.cancel();
    final seconds = math.min(30, 1 << math.min(_attempt, 5)); // 1, 2, 4 ... 30 s
    _attempt++;
    _retry = Timer(Duration(seconds: seconds), () {
      if (_wanted && _socket == null && !_connecting) _open();
    });
  }

  void _send(Map<String, dynamic> message) {
    final socket = _socket;
    if (socket == null || !connected.value) return; // sent again on (re)connect
    try {
      socket.add(jsonEncode(message));
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back in the foreground with no connection: try now instead of waiting for the next retry.
    if (state == AppLifecycleState.resumed && _wanted && _socket == null && !_connecting) {
      _retry?.cancel();
      _attempt = 0;
      _open();
    }
  }
}

/// One screen's interest in live events; [cancel] it when the screen goes away.
class RealtimeListener {
  RealtimeListener._(this._onEvent, this._debounce);

  final FutureOr<void> Function() _onEvent;
  final Duration _debounce;
  StreamSubscription<Map<String, dynamic>>? _subscription;
  Timer? _timer;

  void _fire() {
    _timer?.cancel();
    _timer = Timer(_debounce, () async {
      try {
        await BackgroundRefresh.run(_onEvent);
      } catch (_) {}
    });
  }

  void cancel() {
    _timer?.cancel();
    _subscription?.cancel();
  }
}

/// For list / dashboard controllers: `refreshOnRealtime({RealtimeSocket.offerUpdated}, () => fetch(silent: true))`
/// in onInit. The listeners stop when the controller closes.
mixin RealtimeRefresh on GetxController {
  final List<RealtimeListener> _realtimeListeners = [];

  void refreshOnRealtime(
    Set<String> events,
    FutureOr<void> Function() reload, {
    bool Function(Map<String, dynamic> event)? where,
  }) {
    _realtimeListeners.add(RealtimeSocket.instance.listen(events, reload, where: where));
  }

  @override
  void onClose() {
    for (final listener in _realtimeListeners) {
      listener.cancel();
    }
    _realtimeListeners.clear();
    super.onClose();
  }
}
