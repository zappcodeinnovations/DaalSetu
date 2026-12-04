import 'dart:async';

/// Marks work nobody asked for (auto refresh, live events). Such work keeps what is on screen: no
/// spinner, and no error popup when it fails (see GlobalErrorHandler and AppSnackbar). The mark follows
/// every request the work makes.
class BackgroundRefresh {
  BackgroundRefresh._();

  static const Symbol _mark = #daalsetuBackgroundRefresh;

  static bool get active => Zone.current[_mark] == true;

  static Future<void> run(FutureOr<void> Function() work) =>
      runZoned(() async => await work(), zoneValues: {_mark: true});
}
