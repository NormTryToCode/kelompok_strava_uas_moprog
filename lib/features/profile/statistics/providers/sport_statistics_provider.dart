import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

@immutable
class SportSessionsState {
  final int rideSessions;
  final int runSessions;
  final int swimSessions;

  const SportSessionsState({
    this.rideSessions = 0,
    this.runSessions = 0,
    this.swimSessions = 0,
  });

  int get totalQuickSessions => rideSessions + runSessions + swimSessions;

  int sessionsForSport(int sportIndex) {
    if (sportIndex == 0) return rideSessions;
    if (sportIndex == 1) return runSessions;
    return swimSessions;
  }

  SportSessionsState copyWith({
    int? rideSessions,
    int? runSessions,
    int? swimSessions,
  }) {
    return SportSessionsState(
      rideSessions: rideSessions ?? this.rideSessions,
      runSessions: runSessions ?? this.runSessions,
      swimSessions: swimSessions ?? this.swimSessions,
    );
  }

  Map<String, dynamic> toMap(String uid) {
    return {
      'userId': uid,
      'rideSessions': rideSessions,
      'runSessions': runSessions,
      'swimSessions': swimSessions,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory SportSessionsState.fromMap(Map<String, dynamic> map) {
    return SportSessionsState(
      rideSessions: (map['rideSessions'] as num?)?.toInt() ?? 0,
      runSessions: (map['runSessions'] as num?)?.toInt() ?? 0,
      swimSessions: (map['swimSessions'] as num?)?.toInt() ?? 0,
    );
  }
}

final sportStatisticsProvider =
    NotifierProvider<SportStatisticsNotifier, SportSessionsState>(
      SportStatisticsNotifier.new,
    );

class SportStatisticsNotifier extends Notifier<SportSessionsState> {
  static const String _collection = 'athlete_stats';

  final SharedPreferencesAsync _asyncPrefs = SharedPreferencesAsync();
  StreamSubscription<DocumentSnapshot>? _firestoreSub;
  bool _isDisposed = false;
  int _generation = 0;

  String _resolveUid() {
    final uid = ref.read(authStateProvider).valueOrNull?.uid.trim();
    if (uid != null && uid.isNotEmpty) return uid;
    return resolveStorageUserId();
  }

  String _key(String uid, String name) => 'stats_${uid}_$name';

  @override
  SportSessionsState build() {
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
    return const SportSessionsState();
  }

  Future<void> _loadLocalCache(String uid, int gen) async {
    try {
      final int ride = await _asyncPrefs.getInt(_key(uid, 'ride')) ?? 0;
      final int run = await _asyncPrefs.getInt(_key(uid, 'run')) ?? 0;
      final int swim = await _asyncPrefs.getInt(_key(uid, 'swim')) ?? 0;

      if (_isDisposed || gen != _generation) return;
      state = SportSessionsState(
        rideSessions: ride,
        runSessions: run,
        swimSessions: swim,
      );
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
            if (data == null) return;

            final next = SportSessionsState.fromMap(data);
            state = next;
            _writeLocalCache(uid, next);
          }, onError: (_) {});
    } catch (_) {}
  }

  Future<void> _writeLocalCache(String uid, SportSessionsState next) async {
    try {
      await _asyncPrefs.setInt(_key(uid, 'ride'), next.rideSessions);
      await _asyncPrefs.setInt(_key(uid, 'run'), next.runSessions);
      await _asyncPrefs.setInt(_key(uid, 'swim'), next.swimSessions);
    } catch (_) {}
  }

  Future<void> _persist(SportSessionsState nextState) async {
    final String uid = _resolveUid();
    state = nextState;
    await _writeLocalCache(uid, nextState);

    if (uid == defaultStorageUserId) return;

    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(uid)
          .set(nextState.toMap(uid), SetOptions(merge: true))
          .timeout(const Duration(seconds: 10));

      final double quickDistanceMeters =
          (nextState.rideSessions * 15000) +
          (nextState.runSessions * 3000) +
          (nextState.swimSessions * 400.0);

      await FirebaseFirestore.instance
          .collection('athlete_profiles')
          .doc(uid)
          .set({
            'totalActivitiesCount': nextState.totalQuickSessions,
            'totalDistanceMeters': quickDistanceMeters,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<void> setSportSessions(int sportIndex, int newCount) async {
    final int clamped = newCount < 0 ? 0 : newCount;
    if (sportIndex == 0) {
      await _persist(state.copyWith(rideSessions: clamped));
    } else if (sportIndex == 1) {
      await _persist(state.copyWith(runSessions: clamped));
    } else {
      await _persist(state.copyWith(swimSessions: clamped));
    }
  }

  Future<void> incrementRun({int? maxLimit}) async {
    if (maxLimit != null && state.runSessions >= maxLimit) return;
    await setSportSessions(1, state.runSessions + 1);
  }

  Future<void> decrementRun() async {
    if (state.runSessions <= 0) return;
    await setSportSessions(1, state.runSessions - 1);
  }

  Future<void> resetRun() async {
    await setSportSessions(1, 0);
  }
}
