import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/models/manual_activity.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/data/badge_seed_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/models/athlete_badges_state.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/models/badge_definition.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/models/badge_progress.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/repositories/badge_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

final badgeCatalogProvider = StreamProvider<List<BadgeDefinition>>((ref) {
  return BadgeRepository.instance.watchCatalog();
});

final athleteBadgesProvider =
    NotifierProvider<AthleteBadgesNotifier, AthleteBadgesState>(
      AthleteBadgesNotifier.new,
    );

final badgeProgressProvider = Provider<List<BadgeProgress>>((ref) {
  final catalog =
      ref.watch(badgeCatalogProvider).valueOrNull ?? defaultBadgeCatalog;
  final activityState = ref.watch(activityProvider);

  final int totalActivities = activityState.count;
  final double totalDistanceKm = activityState.totalDistanceKm;
  final int streakDays = _computeStreakDays(activityState.items);
  final int? avgPaceSecPerKm = _computeAvgPaceSecPerKm(activityState.items);

  return [
    for (final badge in catalog)
      evaluateBadge(
        badge: badge,
        totalActivities: totalActivities,
        totalDistanceKm: totalDistanceKm,
        streakDays: streakDays,
        avgPaceSecPerKm: avgPaceSecPerKm,
      ),
  ];
});

final homeBadgesProvider = Provider<List<BadgeProgress>>((ref) {
  return ref
      .watch(badgeProgressProvider)
      .where((entry) => entry.badge.category == 'runner')
      .toList();
});

final milestoneBadgesProvider = Provider<List<BadgeProgress>>((ref) {
  return ref
      .watch(badgeProgressProvider)
      .where((entry) => entry.badge.category == 'milestone')
      .toList();
});

int _computeStreakDays(List<ManualActivity> items) {
  if (items.isEmpty) return 0;
  final Set<DateTime> activeDays = {
    for (final item in items)
      DateTime(item.date.year, item.date.month, item.date.day),
  };

  final DateTime now = DateTime.now();
  DateTime cursor = DateTime(now.year, now.month, now.day);
  if (!activeDays.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
    if (!activeDays.contains(cursor)) return 0;
  }

  int streak = 0;
  while (activeDays.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

int? _computeAvgPaceSecPerKm(List<ManualActivity> items) {
  double totalKm = 0;
  int totalSeconds = 0;
  for (final item in items) {
    if (item.distanceKm > 0 && item.duration.inSeconds > 0) {
      totalKm += item.distanceKm;
      totalSeconds += item.duration.inSeconds;
    }
  }
  if (totalKm <= 0 || totalSeconds <= 0) return null;
  return (totalSeconds / totalKm).round();
}

class AthleteBadgesNotifier extends Notifier<AthleteBadgesState> {
  static const String _collection = 'athlete_badges';

  final SharedPreferencesAsync _asyncPrefs = SharedPreferencesAsync();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _firestoreSub;
  bool _isDisposed = false;
  int _generation = 0;

  String _resolveUid() {
    final uid = ref.read(authStateProvider).valueOrNull?.uid.trim();
    if (uid != null && uid.isNotEmpty) return uid;
    return resolveStorageUserId();
  }

  String _prefsKey(String uid) => 'athlete_badges_$uid';

  @override
  AthleteBadgesState build() {
    _isDisposed = false;
    _firestoreSub?.cancel();
    _firestoreSub = null;

    ref.onDispose(() {
      _isDisposed = true;
      _firestoreSub?.cancel();
    });

    final authUser = ref.watch(authStateProvider).valueOrNull;
    final String uid = (authUser?.uid.trim().isNotEmpty ?? false)
        ? authUser!.uid.trim()
        : resolveStorageUserId();
    final int gen = ++_generation;

    _loadLocalCache(uid, gen);
    _listenFirestore(uid, gen);

    ref.listen<List<BadgeProgress>>(badgeProgressProvider, (_, next) {
      final newlyUnlocked = next
          .where(
            (entry) => entry.isUnlocked && !state.isUnlocked(entry.badge.id),
          )
          .map((entry) => entry.badge.id)
          .toList();
      if (newlyUnlocked.isNotEmpty) {
        unawaited(recordUnlocks(newlyUnlocked));
      }
    });

    return const AthleteBadgesState();
  }

  Future<void> _loadLocalCache(String uid, int gen) async {
    try {
      final String? raw = await _asyncPrefs.getString(_prefsKey(uid));
      if (_isDisposed || gen != _generation || raw == null || raw.isEmpty) {
        return;
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = _parseUnlockedMap(decoded);
      if (_isDisposed || gen != _generation) return;
      state = state.copyWith(unlocked: parsed, isLoaded: true);
    } catch (_) {}
  }

  void _listenFirestore(String uid, int gen) {
    if (uid == defaultStorageUserId) return;
    try {
      _firestoreSub = FirebaseFirestore.instance
          .collection(_collection)
          .doc(uid)
          .snapshots()
          .listen((snapshot) {
            if (_isDisposed || gen != _generation) return;
            final data = snapshot.data();
            if (data == null) {
              state = state.copyWith(isLoaded: true);
              return;
            }
            final rawUnlocked =
                data['unlocked'] as Map<String, dynamic>? ?? const {};
            final parsed = _parseUnlockedMap(rawUnlocked);
            state = state.copyWith(unlocked: parsed, isLoaded: true);
            unawaited(_saveLocalCache(uid, parsed));
          }, onError: (_) {});
    } catch (_) {}
  }

  Map<String, UnlockedBadgeRecord> _parseUnlockedMap(Map<String, dynamic> raw) {
    final Map<String, UnlockedBadgeRecord> result = {};
    for (final entry in raw.entries) {
      if (entry.value is Map<String, dynamic>) {
        result[entry.key] = UnlockedBadgeRecord.fromJson(
          entry.value as Map<String, dynamic>,
        );
      } else if (entry.value is Map) {
        result[entry.key] = UnlockedBadgeRecord.fromJson(
          Map<String, dynamic>.from(entry.value as Map),
        );
      }
    }
    return result;
  }

  Future<void> _saveLocalCache(
    String uid,
    Map<String, UnlockedBadgeRecord> unlocked,
  ) async {
    final serialized = {
      for (final entry in unlocked.entries) entry.key: entry.value.toJson(),
    };
    await _asyncPrefs.setString(_prefsKey(uid), jsonEncode(serialized));
  }

  Future<void> _persistFirestore(
    String uid,
    Map<String, UnlockedBadgeRecord> unlocked,
  ) async {
    if (uid == defaultStorageUserId) return;
    try {
      final serialized = {
        for (final entry in unlocked.entries) entry.key: entry.value.toJson(),
      };
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(uid)
          .set({
            'userId': uid,
            'unlocked': serialized,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<void> recordUnlocks(Iterable<String> badgeIds) async {
    final String uid = _resolveUid();
    final Map<String, UnlockedBadgeRecord> updated = Map.of(state.unlocked);
    bool changed = false;
    final DateTime now = DateTime.now();

    for (final id in badgeIds) {
      if (!updated.containsKey(id)) {
        updated[id] = UnlockedBadgeRecord(unlockedAt: now);
        changed = true;
      }
    }
    if (!changed) return;

    state = state.copyWith(unlocked: updated, isLoaded: true);
    await _saveLocalCache(uid, updated);
    await _persistFirestore(uid, updated);
  }

  Future<void> toggleClaim(String badgeId) async {
    final String uid = _resolveUid();
    final Map<String, UnlockedBadgeRecord> updated = Map.of(state.unlocked);
    final existing = updated[badgeId];
    if (existing != null) {
      updated[badgeId] = existing.copyWith(claimed: !existing.claimed);
    } else {
      updated[badgeId] = UnlockedBadgeRecord(
        unlockedAt: DateTime.now(),
        claimed: true,
      );
    }

    state = state.copyWith(unlocked: updated, isLoaded: true);
    await _saveLocalCache(uid, updated);
    await _persistFirestore(uid, updated);
  }
}
