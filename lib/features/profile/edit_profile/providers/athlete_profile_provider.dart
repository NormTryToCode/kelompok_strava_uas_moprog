import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/athlete_profile_data.dart';

final athleteProfileProvider =
    NotifierProvider<AthleteProfileNotifier, AthleteProfileData>(
  AthleteProfileNotifier.new,
);

class AthleteProfileNotifier extends Notifier<AthleteProfileData> {
  static const String _collection = 'athlete_profiles';

  final SharedPreferencesAsync _asyncPrefs = SharedPreferencesAsync();
  StreamSubscription<DocumentSnapshot>? _firestoreSub;
  bool _isDisposed = false;
  int _generation = 0;

  AthleteProfileData _seedFromAuth(User? user) {
    final String rawDisplay = user?.displayName?.trim() ?? '';
    final String email = user?.email?.trim() ?? '';
    String first = 'Stride Athlete';
    String last = '';

    if (rawDisplay.isNotEmpty) {
      final parts = rawDisplay.split(RegExp(r'\s+'));
      first = parts.first;
      if (parts.length > 1) {
        last = parts.sublist(1).join(' ');
      }
    } else if (email.contains('@')) {
      first = email.split('@').first;
    }

    return AthleteProfileData(
      firstName: first,
      lastName: last,
      city: 'Jakarta',
      country: 'INDONESIA',
      primarySport: 'Running',
      bio: '',
      birthDate: '30/08/2007',
      gender: 'Male',
      weightKg: '70.0',
      avatarPath: user?.photoURL?.trim() ?? '',
    );
  }

  String _resolveUid() {
    final uid = ref.read(authStateProvider).valueOrNull?.uid.trim();
    if (uid != null && uid.isNotEmpty) return uid;
    return resolveStorageUserId();
  }

  String _scopedKey(String uid, String key) => 'profile_${uid}_$key';

  @override
  AthleteProfileData build() {
    _isDisposed = false;
    _firestoreSub?.cancel();
    _firestoreSub = null;

    ref.onDispose(() {
      _isDisposed = true;
      _firestoreSub?.cancel();
    });

    final User? authUser = ref.watch(authStateProvider).valueOrNull;
    final String uid = (authUser?.uid.trim().isNotEmpty ?? false)
      ? authUser!.uid.trim()
      : resolveStorageUserId();
    final AthleteProfileData initial = _seedFromAuth(authUser);
    final int gen = ++_generation;

    _loadLocalCache(uid, initial, gen);
    _listenFirestore(uid, gen);
    return initial;
  }

  Future<void> _loadLocalCache(
    String uid,
    AthleteProfileData fallback,
    int gen,
  ) async {
    try {
      final String firstName =
        await _asyncPrefs.getString(_scopedKey(uid, 'first_name')) ??
          fallback.firstName;
      final String lastName =
        await _asyncPrefs.getString(_scopedKey(uid, 'last_name')) ??
          fallback.lastName;
      final String city =
        await _asyncPrefs.getString(_scopedKey(uid, 'city')) ?? fallback.city;
      final String country =
        await _asyncPrefs.getString(_scopedKey(uid, 'country')) ??
          fallback.country;
      final String sport = normalizeAthleteSport(
        await _asyncPrefs.getString(_scopedKey(uid, 'sport')) ??
          fallback.primarySport,
      );
      final String savedBio =
        await _asyncPrefs.getString(_scopedKey(uid, 'bio')) ?? fallback.bio;
      final String birthDate =
        await _asyncPrefs.getString(_scopedKey(uid, 'birth_date')) ??
          fallback.birthDate;
      final String gender = normalizeAthleteGender(
        await _asyncPrefs.getString(_scopedKey(uid, 'gender')) ??
          fallback.gender,
      );
      final String weight =
        await _asyncPrefs.getString(_scopedKey(uid, 'weight_kg')) ??
          fallback.weightKg;
      final String avatarPath =
        await _asyncPrefs.getString(_scopedKey(uid, 'avatar_path')) ??
          fallback.avatarPath;

      if (_isDisposed || gen != _generation) return;
      state = AthleteProfileData(
        firstName: firstName,
        lastName: lastName,
        city: city,
        country: country,
        primarySport: sport,
        bio: savedBio,
        birthDate: birthDate,
        gender: gender,
        weightKg: weight,
        avatarPath: avatarPath,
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
        .listen(
      (snapshot) {
        if (_isDisposed || gen != _generation) return;
        final Map<String, dynamic>? remote = snapshot.data();
        if (remote == null) return;

        final AthleteProfileData merged = AthleteProfileData.fromMap(
          remote,
          fallback: state,
        );
        state = merged;
        _writeLocalCache(uid, merged);
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  Future<void> _writeLocalCache(String uid, AthleteProfileData data) async {
    try {
      await _asyncPrefs.setString(_scopedKey(uid, 'first_name'), data.firstName);
      await _asyncPrefs.setString(_scopedKey(uid, 'last_name'), data.lastName);
      await _asyncPrefs.setString(_scopedKey(uid, 'city'), data.city);
      await _asyncPrefs.setString(_scopedKey(uid, 'country'), data.country);
      await _asyncPrefs.setString(_scopedKey(uid, 'sport'), data.primarySport);
      await _asyncPrefs.setString(_scopedKey(uid, 'bio'), data.bio);
      await _asyncPrefs.setString(_scopedKey(uid, 'birth_date'), data.birthDate);
      await _asyncPrefs.setString(_scopedKey(uid, 'gender'), data.gender);
      await _asyncPrefs.setString(_scopedKey(uid, 'weight_kg'), data.weightKg);
      await _asyncPrefs.setString(
        _scopedKey(uid, 'avatar_path'),
        data.avatarPath,
      );
    } catch (_) {}
  }

  Future<bool> saveProfile(AthleteProfileData updatedData) async {
    final String uid = _resolveUid();
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final normalized = updatedData.copyWith(
      primarySport: normalizeAthleteSport(updatedData.primarySport),
      gender: normalizeAthleteGender(updatedData.gender),
    );
    state = normalized;

    await _writeLocalCache(uid, normalized);

    try {
      await FirebaseFirestore.instance
        .collection(_collection)
        .doc(uid)
        .set(
          normalized.toFirestoreMergeMap(email: currentUser?.email),
          SetOptions(merge: true),
        )
        .timeout(const Duration(seconds: 10));

      if (currentUser != null && normalized.fullName.isNotEmpty) {
        try {
          await currentUser.updateDisplayName(normalized.fullName);
        } catch (_) {}
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}