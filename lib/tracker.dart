import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'storage.dart';

/// Drives location tracking and accumulates time spent inside the home zone.
///
/// Strategy: a continuous foreground location stream. On every update we close
/// off the interval that just ended (attributing it to the previous home-state)
/// and then re-evaluate whether we are now inside the home radius. This is the
/// worst case for battery on purpose - v1 exists to measure exactly that.
class HomeTracker extends ChangeNotifier {
  final Storage storage;
  HomeTracker(this.storage);

  StreamSubscription<Position>? _sub;

  bool _isHome = false;
  bool get isHome => _isHome;

  bool _running = false;
  bool get running => _running;

  Position? _lastPosition;
  Position? get lastPosition => _lastPosition;

  DateTime? _lastUpdate; // start of the interval not yet counted
  bool _lastIsHome = false; // home-state during that interval

  static String dayKey(DateTime t) => DateFormat('yyyy-MM-dd').format(t);

  /// Seconds at home today, including the interval currently in progress.
  int get todaySeconds {
    final today = dayKey(DateTime.now());
    var base = storage.secondsForDay(today);
    if (_running && _lastIsHome && _lastUpdate != null) {
      base += DateTime.now().difference(_lastUpdate!).inSeconds;
    }
    return base;
  }

  /// Ask for location permission. Returns true if at least "while in use".
  Future<bool> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    return perm == LocationPermission.always ||
        perm == LocationPermission.whileInUse;
  }

  /// Capture the current location as "home".
  Future<void> setCurrentAsHome({double radius = 150}) async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    _lastPosition = pos;
    await storage.setHome(pos.latitude, pos.longitude, radius);
    notifyListeners();
  }

  Future<void> start() async {
    if (_running) return;
    final home = storage.home;
    if (home == null) return;

    final settings = AndroidSettings(
      accuracy: LocationAccuracy.balanced,
      distanceFilter: 20,
      foregroundNotificationConfig: const ForegroundNotificationConfig(
        notificationTitle: 'Habit Home Tracker',
        notificationText: 'Measuring time at home (battery test)',
        enableWakeLock: true,
      ),
    );

    // Seed the interval with our current state so counting starts immediately.
    _lastIsHome = await _currentlyHome(home);
    _isHome = _lastIsHome;
    _lastUpdate = DateTime.now();
    _running = true;
    notifyListeners();

    _sub = Geolocator.getPositionStream(locationSettings: settings)
        .listen(_onPosition);
  }

  Future<bool> _currentlyHome(HomeLocation home) async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings:
          const LocationSettings(accuracy: LocationAccuracy.balanced),
    );
    _lastPosition = pos;
    return _distanceHome(pos, home) <= home.radius;
  }

  double _distanceHome(Position p, HomeLocation h) =>
      Geolocator.distanceBetween(p.latitude, p.longitude, h.lat, h.lng);

  Future<void> _onPosition(Position pos) async {
    final home = storage.home;
    if (home == null) return;
    _lastPosition = pos;

    final now = DateTime.now();
    // Close off the interval that just ended under the previous home-state.
    if (_lastUpdate != null && _lastIsHome) {
      final elapsed = now.difference(_lastUpdate!).inSeconds;
      await storage.addSeconds(dayKey(_lastUpdate!), elapsed);
    }

    final nowHome = _distanceHome(pos, home) <= home.radius;
    _lastUpdate = now;
    _lastIsHome = nowHome;
    _isHome = nowHome;
    notifyListeners();
  }

  Future<void> stop() async {
    // Flush the in-progress interval before stopping.
    if (_running && _lastIsHome && _lastUpdate != null) {
      final elapsed = DateTime.now().difference(_lastUpdate!).inSeconds;
      await storage.addSeconds(dayKey(_lastUpdate!), elapsed);
    }
    await _sub?.cancel();
    _sub = null;
    _running = false;
    _lastUpdate = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
