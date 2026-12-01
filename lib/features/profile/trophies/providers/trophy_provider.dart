import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/trophy_badge.dart';
import '../services/trophy_api_service.dart';

final trophyListProvider = FutureProvider<List<TrophyBadge>>((ref) async {
  return fetchTrophyBadgeData();
});

final claimedTrophiesProvider =
    NotifierProvider<ClaimedTrophiesNotifier, Set<String>>(
      ClaimedTrophiesNotifier.new,
    );

class ClaimedTrophiesNotifier extends Notifier<Set<String>> {
  static const String _collection = 'athlete_trophies';

  final SharedPreferencesAsync _asyncPrefs = SharedPreferencesAsync();
  StreamSubscription<DocumentSnapshot>? _firestoreSub;
  bool _isDisposed = false;
  int _generation = 0;

  String _resolveUid() {
    final uid = ref.read(authStateProvider).valueOrNull?.uid.trim();
    if (uid != null && uid.isNotEmpty) return uid;
    return resolveStorageUserId();
  }

  String _prefsKey(String uid) => 'claimed_trophies_$uid';

  @override
  Set<String> build() {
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
    return const <String>{};
  }

  Future<void> _loadLocalCache(String uid, int gen) async {
    try {
      final List<String> saved =
          await _asyncPrefs.getStringList(_prefsKey(uid)) ?? const [];
      if (_isDisposed || gen != _generation) return;
      state = saved.toSet();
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

            final List<dynamic> rawIds =
                data['claimedIds'] as List<dynamic>? ?? const [];
            final Set<String> remoteSet = rawIds
                .map((e) => e.toString())
                .toSet();
            state = remoteSet;
            _asyncPrefs.setStringList(_prefsKey(uid), remoteSet.toList());
          }, onError: (_) {});
    } catch (_) {}
  }

  Future<void> toggleClaim(String badgeId) async {
    final String uid = _resolveUid();
    final Set<String> updated = {...state};
    if (updated.contains(badgeId)) {
      updated.remove(badgeId);
    } else {
      updated.add(badgeId);
    }
    state = updated;

    await _asyncPrefs.setStringList(_prefsKey(uid), updated.toList());

    if (uid == defaultStorageUserId) return;
    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(uid)
          .set({
            'userId': uid,
            'claimedIds': updated.toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }
}
