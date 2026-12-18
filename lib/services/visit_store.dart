import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/visit.dart';

/// Persists visits on-device so they survive app restarts and offline periods.
class VisitStore {
  VisitStore({SharedPreferences? prefs}) : _prefsOverride = prefs;

  static const _storageKey = 'field_visits_v1';

  final SharedPreferences? _prefsOverride;
  SharedPreferences? _prefs;

  // Writes run one at a time. Without this, logging a visit while a sync is
  // saving a status change could interleave two load-modify-save cycles and
  // silently drop one of them.
  Future<void> _writeQueue = Future<void>.value();

  Future<T> _serialized<T>(Future<T> Function() op) {
    final result = _writeQueue.then((_) => op());
    _writeQueue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<SharedPreferences> get _preferences async {
    return _prefs ??= _prefsOverride ?? await SharedPreferences.getInstance();
  }

  Future<List<Visit>> loadAll() async {
    final prefs = await _preferences;
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Visit.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList()
      ..sort((a, b) => b.visitedAt.compareTo(a.visitedAt));
  }

  Future<void> saveAll(List<Visit> visits) =>
      _serialized(() => _saveAllUnlocked(visits));

  Future<void> _saveAllUnlocked(List<Visit> visits) async {
    final prefs = await _preferences;
    final encoded = jsonEncode(visits.map((v) => v.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<void> upsert(Visit visit) => _serialized(() async {
        final visits = await loadAll();
        final index = visits.indexWhere((v) => v.id == visit.id);
        if (index >= 0) {
          visits[index] = visit;
        } else {
          visits.insert(0, visit);
        }
        await _saveAllUnlocked(visits);
      });

  Future<void> clear() async {
    final prefs = await _preferences;
    await prefs.remove(_storageKey);
  }
}
