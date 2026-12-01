import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/athlete_gear.dart';

typedef CustomBrandsMap = Map<String, List<String>>;

final athleteGearProvider =
    NotifierProvider<AthleteGearNotifier, List<AthleteGear>>(
      AthleteGearNotifier.new,
    );

final activeGearCountProvider = Provider<int>((ref) {
  final gearList = ref.watch(athleteGearProvider);
  return gearList.where((item) => !item.isRetired).length;
});

final customBrandsProvider =
    NotifierProvider<CustomBrandsNotifier, CustomBrandsMap>(
      CustomBrandsNotifier.new,
    );

class AthleteGearNotifier extends Notifier<List<AthleteGear>> {
  static const String _collection = 'athlete_gears';

  final SharedPreferencesAsync _asyncPrefs = SharedPreferencesAsync();
  StreamSubscription<QuerySnapshot>? _firestoreSub;
  bool _isDisposed = false;
  int _generation = 0;

  String _resolveUid() {
    final uid = ref.read(authStateProvider).valueOrNull?.uid.trim();
    if (uid != null && uid.isNotEmpty) return uid;
    return resolveStorageUserId();
  }

  String _storageKey(String uid) => 'athlete_gear_list_v2_$uid';

  @override
  List<AthleteGear> build() {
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

    _loadFromStorage(uid, gen);
    _listenFirestore(uid, gen);
    return const [];
  }

  Future<void> _loadFromStorage(String uid, int gen) async {
    try {
      final String? rawJson = await _asyncPrefs.getString(_storageKey(uid));
      if (rawJson == null || rawJson.isEmpty) return;

      final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;
      final List<AthleteGear> loaded =
          decoded
              .map((e) => AthleteGear.fromJson(e as Map<String, dynamic>))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (!_isDisposed && gen == _generation && state.isEmpty) {
        state = loaded;
      }
    } catch (_) {}
  }

  void _listenFirestore(String uid, int gen) {
    if (uid == defaultStorageUserId) return;
    try {
      _firestoreSub = FirebaseFirestore.instance
          .collection(_collection)
          .where('userId', isEqualTo: uid)
          .snapshots()
          .listen((snapshot) {
            if (_isDisposed || gen != _generation) return;
            final List<AthleteGear> remoteItems =
                snapshot.docs
                    .map(
                      (doc) =>
                          AthleteGear.fromJson({...doc.data(), 'id': doc.id}),
                    )
                    .toList()
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

            state = remoteItems;
            _saveToLocalCache(uid, remoteItems);
          }, onError: (_) {});
    } catch (_) {}
  }

  Future<void> _saveToLocalCache(String uid, List<AthleteGear> items) async {
    try {
      final String encoded = jsonEncode(items.map((e) => e.toJson()).toList());
      await _asyncPrefs.setString(_storageKey(uid), encoded);
    } catch (_) {}
  }

  Future<void> addGear(AthleteGear gear) async {
    final String uid = _resolveUid();
    final ownedGear = gear.copyWith(userId: uid);
    final updated = [ownedGear, ...state];
    state = updated;
    await _saveToLocalCache(uid, updated);

    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(ownedGear.id)
          .set(ownedGear.toJson())
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<void> updateGear(AthleteGear updatedGear) async {
    final String uid = _resolveUid();
    final ownedGear = updatedGear.copyWith(userId: uid);
    final updated = [
      for (final item in state)
        if (item.id == ownedGear.id) ownedGear else item,
    ];
    state = updated;
    await _saveToLocalCache(uid, updated);

    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(ownedGear.id)
          .set(ownedGear.toJson())
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<void> toggleRetireGear(String gearId) async {
    final String uid = _resolveUid();
    AthleteGear? target;
    final updated = [
      for (final item in state)
        if (item.id == gearId)
          target = item.copyWith(userId: uid, isRetired: !item.isRetired)
        else
          item,
    ];
    state = updated;
    await _saveToLocalCache(uid, updated);

    if (target != null) {
      try {
        await FirebaseFirestore.instance
            .collection(_collection)
            .doc(target.id)
            .set(target.toJson())
            .timeout(const Duration(seconds: 10));
      } catch (_) {}
    }
  }

  Future<void> addDistance(String gearId, double deltaKm) async {
    final String uid = _resolveUid();
    AthleteGear? target;
    final updated = [
      for (final item in state)
        if (item.id == gearId)
          target = item.copyWith(
            userId: uid,
            currentDistanceKm: (item.currentDistanceKm + deltaKm).clamp(
              0.0,
              99999.0,
            ),
          )
        else
          item,
    ];
    state = updated;
    await _saveToLocalCache(uid, updated);

    if (target != null) {
      try {
        await FirebaseFirestore.instance
            .collection(_collection)
            .doc(target.id)
            .set(target.toJson())
            .timeout(const Duration(seconds: 10));
      } catch (_) {}
    }
  }

  Future<void> deleteGear(String gearId) async {
    final String uid = _resolveUid();
    final updated = state.where((item) => item.id != gearId).toList();
    state = updated;
    await _saveToLocalCache(uid, updated);

    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(gearId)
          .delete();
    } catch (_) {}
  }
}

class CustomBrandsNotifier extends Notifier<CustomBrandsMap> {
  static const String _collection = 'athlete_gear_brands';

  final SharedPreferencesAsync _asyncPrefs = SharedPreferencesAsync();
  StreamSubscription<QuerySnapshot>? _firestoreSub;
  bool _isDisposed = false;
  int _generation = 0;

  String _resolveUid() {
    final uid = ref.read(authStateProvider).valueOrNull?.uid.trim();
    if (uid != null && uid.isNotEmpty) return uid;
    return resolveStorageUserId();
  }

  String _brandsKey(String uid) => 'athlete_custom_gear_brands_v2_$uid';

  @override
  CustomBrandsMap build() {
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

    _loadLocalBrands(uid, gen);
    _listenFirestore(uid, gen);
    return const {};
  }

  Future<void> _loadLocalBrands(String uid, int gen) async {
    try {
      final String? raw = await _asyncPrefs.getString(_brandsKey(uid));
      if (raw == null || raw.isEmpty) return;

      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      final CustomBrandsMap parsed = decoded.map(
        (key, value) => MapEntry(
          key,
          (value as List<dynamic>).map((e) => e.toString()).toList(),
        ),
      );
      if (!_isDisposed && gen == _generation && state.isEmpty) {
        state = parsed;
      }
    } catch (_) {}
  }

  void _listenFirestore(String uid, int gen) {
    if (uid == defaultStorageUserId) return;
    try {
      _firestoreSub = FirebaseFirestore.instance
          .collection(_collection)
          .where('userId', isEqualTo: uid)
          .snapshots()
          .listen((snapshot) {
            if (_isDisposed || gen != _generation) return;
            final CustomBrandsMap remoteMap = {};
            for (final doc in snapshot.docs) {
              final data = doc.data();
              final String categoryName = (data['category'] as String? ?? '')
                  .trim();
              final List<dynamic> rawBrands =
                  data['brands'] as List<dynamic>? ?? const [];
              if (categoryName.isNotEmpty) {
                remoteMap[categoryName] = rawBrands
                    .map((e) => e.toString())
                    .toList();
              }
            }
            state = remoteMap;
            _asyncPrefs.setString(_brandsKey(uid), jsonEncode(remoteMap));
          }, onError: (_) {});
    } catch (_) {}
  }

  Future<void> _syncCategoryBrands(
    GearCategory category,
    List<String> brands,
  ) async {
    final String uid = _resolveUid();
    final CustomBrandsMap updated = {...state, category.name: brands};
    state = updated;
    await _asyncPrefs.setString(_brandsKey(uid), jsonEncode(updated));

    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc('${uid}_${category.name}')
          .set({
            'userId': uid,
            'category': category.name,
            'brands': brands,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<void> addCustomBrand(GearCategory category, String brandName) async {
    final trimmed = brandName.trim();
    if (trimmed.isEmpty) return;

    final existing = List<String>.from(state[category.name] ?? const []);
    final alreadyExists = existing.any(
      (b) => b.toLowerCase() == trimmed.toLowerCase(),
    );
    if (alreadyExists) return;

    existing.add(trimmed);
    await _syncCategoryBrands(category, existing);
  }

  Future<void> updateCustomBrand(
    GearCategory category,
    String oldName,
    String newName,
  ) async {
    final trimmedNew = newName.trim();
    if (trimmedNew.isEmpty) return;

    final existing = List<String>.from(state[category.name] ?? const []);
    final int index = existing.indexWhere(
      (b) => b.toLowerCase() == oldName.toLowerCase(),
    );
    if (index == -1) return;

    final bool duplicateInCustom = existing.any(
      (b) =>
          b.toLowerCase() != oldName.toLowerCase() &&
          b.toLowerCase() == trimmedNew.toLowerCase(),
    );
    final bool duplicateInPreset = category.presetBrands.any(
      (b) => b.toLowerCase() == trimmedNew.toLowerCase(),
    );

    if (duplicateInCustom || duplicateInPreset) {
      existing.removeAt(index);
    } else {
      existing[index] = trimmedNew;
    }

    await _syncCategoryBrands(category, existing);
  }

  Future<void> removeCustomBrand(
    GearCategory category,
    String brandName,
  ) async {
    final existing = List<String>.from(state[category.name] ?? const []);
    existing.removeWhere((b) => b.toLowerCase() == brandName.toLowerCase());
    await _syncCategoryBrands(category, existing);
  }
}
