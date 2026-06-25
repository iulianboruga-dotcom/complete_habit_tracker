import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Tiny persistence layer backed by shared_preferences.
///
/// Stores the home location and per-day accumulated "time at home" in seconds,
/// keyed by yyyy-MM-dd.
class Storage {
  static const _homeKey = 'home_location'; // "lat,lng,radius"
  static const _totalsKey = 'daily_home_seconds'; // JSON: { "2026-06-25": 1234 }

  final SharedPreferences _prefs;
  Storage(this._prefs);

  static Future<Storage> open() async {
    final prefs = await SharedPreferences.getInstance();
    return Storage(prefs);
  }

  // --- Home location ---

  HomeLocation? get home {
    final raw = _prefs.getString(_homeKey);
    if (raw == null) return null;
    final parts = raw.split(',');
    if (parts.length != 3) return null;
    return HomeLocation(
      double.parse(parts[0]),
      double.parse(parts[1]),
      double.parse(parts[2]),
    );
  }

  Future<void> setHome(double lat, double lng, double radius) async {
    await _prefs.setString(_homeKey, '$lat,$lng,$radius');
  }

  // --- Daily totals ---

  Map<String, int> get _totals {
    final raw = _prefs.getString(_totalsKey);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  int secondsForDay(String day) => _totals[day] ?? 0;

  Future<void> addSeconds(String day, int seconds) async {
    if (seconds <= 0) return;
    final totals = _totals;
    totals[day] = (totals[day] ?? 0) + seconds;
    await _prefs.setString(_totalsKey, jsonEncode(totals));
  }

  /// Recent days, newest first, as (day, seconds).
  List<MapEntry<String, int>> recent({int limit = 7}) {
    final entries = _totals.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    return entries.take(limit).toList();
  }
}

class HomeLocation {
  final double lat;
  final double lng;
  final double radius; // metres
  const HomeLocation(this.lat, this.lng, this.radius);
}
