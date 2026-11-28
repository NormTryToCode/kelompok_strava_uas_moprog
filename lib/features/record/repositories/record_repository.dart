import 'dart:convert';

import 'package:kelompok_strava_uas_moprog/core/database/database_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistence contract for recorded GPS activities.
abstract class RecordedActivityStore {
  Future<List<RecordedActivityModel>> readAll();
  Future<void> save(RecordedActivityModel activity);
  Future<void> delete(String id);
}

/// Persistence contract for athlete gear (shoes & bikes).
abstract class GearStore {
  Future<List<GearItem>> readAll();
  Future<void> save(GearItem gear);
}

class MemoryRecordedActivityStore implements RecordedActivityStore {
  final List<RecordedActivityModel> _items;

  MemoryRecordedActivityStore([List<RecordedActivityModel>? initial])
    : _items = List<RecordedActivityModel>.from(initial ?? const []);

  @override
  Future<List<RecordedActivityModel>> readAll() async =>
      List.unmodifiable(_items);

  @override
  Future<void> save(RecordedActivityModel activity) async {
    _items.removeWhere((e) => e.id == activity.id);
    _items.insert(0, activity);
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((e) => e.id == id);
  }
}

class PrefsRecordedActivityStore implements RecordedActivityStore {
  static const String _key = 'recorded_activities_v1';
  SharedPreferencesAsync? _cache;

  SharedPreferencesAsync get _prefs => _cache ??= SharedPreferencesAsync();

  @override
  Future<List<RecordedActivityModel>> readAll() async {
    final raw = await _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(RecordedActivityModel.fromJson)
        .toList();
  }

  Future<void> _writeAll(List<RecordedActivityModel> items) async {
    await _prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<void> save(RecordedActivityModel activity) async {
    final items = await readAll();
    items.removeWhere((e) => e.id == activity.id);
    items.insert(0, activity);
    await _writeAll(items);
  }

  @override
  Future<void> delete(String id) async {
    final items = await readAll();
    items.removeWhere((e) => e.id == id);
    await _writeAll(items);
  }
}

class FirestoreRecordedActivityStore implements RecordedActivityStore {
  static const String collectionName = 'recorded_activities';
  final RecordedActivityStore _fallback;

  FirestoreRecordedActivityStore({RecordedActivityStore? fallback})
    : _fallback = fallback ?? PrefsRecordedActivityStore();

  @override
  Future<List<RecordedActivityModel>> readAll() async {
    try {
      final docs = await DatabaseService.instance.getAll(collectionName);
      if (docs.isNotEmpty) {
        final items = docs.map(RecordedActivityModel.fromJson).toList();
        items.sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return items;
      }
    } catch (_) {}
    try {
      return await _fallback.readAll();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> save(RecordedActivityModel activity) async {
    try {
      await _fallback.save(activity);
    } catch (_) {}
    try {
      await DatabaseService.instance.save(
        collectionName,
        activity.id,
        activity.toJson(),
      );
    } catch (_) {}
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _fallback.delete(id);
    } catch (_) {}
    try {
      await DatabaseService.instance.remove(collectionName, id);
    } catch (_) {}
  }
}

class MemoryGearStore implements GearStore {
  final List<GearItem> _items;

  MemoryGearStore([List<GearItem>? initial])
    : _items = List<GearItem>.from(initial ?? const []);

  @override
  Future<List<GearItem>> readAll() async => List.unmodifiable(_items);

  @override
  Future<void> save(GearItem gear) async {
    _items.removeWhere((e) => e.id == gear.id);
    _items.insert(0, gear);
  }
}

class PrefsGearStore implements GearStore {
  static const String _key = 'athlete_gear_v1';
  SharedPreferencesAsync? _cache;

  SharedPreferencesAsync get _prefs => _cache ??= SharedPreferencesAsync();

  @override
  Future<List<GearItem>> readAll() async {
    final raw = await _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(GearItem.fromJson)
        .toList();
  }

  @override
  Future<void> save(GearItem gear) async {
    final items = await readAll();
    items.removeWhere((e) => e.id == gear.id);
    items.insert(0, gear);
    await _prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }
}

class FirestoreGearStore implements GearStore {
  static const String collectionName = 'athlete_gear';
  final GearStore _fallback;

  FirestoreGearStore({GearStore? fallback})
    : _fallback = fallback ?? PrefsGearStore();

  @override
  Future<List<GearItem>> readAll() async {
    try {
      final docs = await DatabaseService.instance.getAll(collectionName);
      if (docs.isNotEmpty) {
        return docs.map(GearItem.fromJson).toList();
      }
    } catch (_) {}
    try {
      return await _fallback.readAll();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> save(GearItem gear) async {
    try {
      await _fallback.save(gear);
    } catch (_) {}
    try {
      await DatabaseService.instance.save(
        collectionName,
        gear.id,
        gear.toJson(),
      );
    } catch (_) {}
  }
}
