import 'dart:async';

import 'package:flutter/material.dart';

import '../services/realtime_socket.dart';
import '../utils/background_refresh.dart';

final pageRefreshRouteObserver = RouteObserver<ModalRoute<dynamic>>();

/// Keeps the page on screen current without replacing its content or scroll state.
///
/// It reloads when a live event arrives, when the page comes back (tab, route, app resume) and every
/// [interval]; while the live connection is up the timer is only a safety net and runs a third as often.
/// Hidden pages do nothing. Reloads run as a [BackgroundRefresh]: no popups when they fail.
class PageAutoRefresh extends StatefulWidget {
  const PageAutoRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.interval = const Duration(seconds: 10),
    this.tabIndex,
    this.refreshOnOpen = true,
    this.events = const {RealtimeSocket.notificationCreated},
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final Duration interval;
  final int? tabIndex;

  /// False for a page that loads itself when it is created, so opening it asks the server only once.
  final bool refreshOnOpen;

  /// Live events that reload the page at once (a lost connection that came back always does). Empty
  /// when the page's controller already listens itself.
  final Set<String> events;

  @override
  State<PageAutoRefresh> createState() => _PageAutoRefreshState();
}

class _PageAutoRefreshState extends State<PageAutoRefresh>
    with WidgetsBindingObserver, RouteAware {
  Timer? _timer;
  RealtimeListener? _live;
  ModalRoute<dynamic>? _route;
  TabController? _tabs;
  bool _refreshing = false;
  bool _again = false;
  bool _visible = false;
  bool _checked = false;
  bool _foreground = true;
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _timer = Timer.periodic(widget.interval, (_) {
      _ticks++;
      if (RealtimeSocket.instance.connected.value && _ticks % 3 != 0) return;
      _refresh();
    });
    if (widget.events.isNotEmpty) {
      _live = RealtimeSocket.instance.listen(widget.events, () => _refresh(live: true));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_route != route) {
      pageRefreshRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) pageRefreshRouteObserver.subscribe(this, route);
    }
    final tabs = widget.tabIndex == null
        ? null
        : DefaultTabController.maybeOf(context);
    if (_tabs != tabs) {
      _tabs?.removeListener(_visibilityChanged);
      _tabs = tabs;
      _tabs?.addListener(_visibilityChanged);
    }
    _visibilityChanged();
  }

  void _visibilityChanged() {
    final visible =
        TickerMode.valuesOf(context).enabled &&
        (widget.tabIndex == null || _tabs?.index == widget.tabIndex);
    final becameVisible = visible && !_visible;
    final justOpened = !_checked;
    _checked = true;
    _visible = visible;
    if (becameVisible && (widget.refreshOnOpen || !justOpened)) {
      // Run after build; GetX controllers may already be doing their first load.
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
  }

  Future<void> _refresh({bool live = false}) async {
    if (!mounted ||
        !_foreground ||
        !_visible ||
        (_route != null && !_route!.isCurrent)) {
      return;
    }
    if (_refreshing) {
      // Something changed while a reload was already on its way: read once more after it.
      if (live) _again = true;
      return;
    }
    _refreshing = true;
    try {
      await BackgroundRefresh.run(widget.onRefresh);
    } catch (error) {
      // Keep the last successful data; manual refresh retains its error UI.
      debugPrint('Page auto-refresh failed: $error');
    } finally {
      _refreshing = false;
    }
    if (_again) {
      _again = false;
      await _refresh();
    }
  }

  @override
  void didPopNext() => _refresh();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _live?.cancel();
    _tabs?.removeListener(_visibilityChanged);
    pageRefreshRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
