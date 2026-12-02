import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'models/user_model.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<List<Map<String, dynamic>>> getAll(String collection) async {
    final snap = await _db.collection(collection).get();

    return snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
  }

  Future<List<Map<String, dynamic>>> getWhere(
    String collection,
    String field,
    Object value,
  ) async {
    final snap = await _db
        .collection(collection)
        .where(field, isEqualTo: value)
        .get();

    return snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
  }

  Future<void> save(
    String collection,
    String id,
    Map<String, dynamic> data, {
    bool merge = false,
  }) async {
    debugPrint('Firestore save -> $collection/$id');

    try {
      await _db
          .collection(collection)
          .doc(id)
          .set(data, SetOptions(merge: merge))
          .timeout(const Duration(seconds: 10));

      debugPrint('Firestore save OK');
    } catch (e) {
      debugPrint('Firestore save FAILED: $e');
      rethrow;
    }
  }

  Future<void> remove(String collection, String id) async {
    await _db.collection(collection).doc(id).delete();
  }

  Stream<List<Map<String, dynamic>>> watch(String collection) {
    return _db
        .collection(collection)
        .snapshots()
        .map((s) => s.docs.map((d) => {...d.data(), 'id': d.id}).toList());
  }

  Stream<List<Map<String, dynamic>>> watchWhereArrayContains(
    String collection,
    String field,
    Object value,
  ) {
    return _db
        .collection(collection)
        .where(field, arrayContains: value)
        .snapshots()
        .map((s) => s.docs.map((d) => {...d.data(), 'id': d.id}).toList());
  }

  CollectionReference<UserModel> get users => UserModel.collection(_db);

  DocumentReference<UserModel> userDoc(String uid) => users.doc(uid);

  Future<void> syncUserOnAuth({
    required User firebaseUser,
    required String authProvider,
    String? username,
  }) async {
    final rawDoc = _db.collection('athlete_profiles').doc(firebaseUser.uid);

    debugPrint(
      'Firestore syncUserOnAuth -> athlete_profiles/${firebaseUser.uid}',
    );

    try {
      await _db
          .runTransaction((tx) async {
            final snap = await tx.get(rawDoc);

            if (!snap.exists) {
              final displayName = firebaseUser.displayName?.trim();
              final rawFullName =
                  (username != null && username.trim().isNotEmpty)
                  ? username.trim()
                  : (displayName != null && displayName.isNotEmpty
                        ? displayName
                        : null);
              final nameParts = rawFullName == null
                  ? const <String>[]
                  : rawFullName
                        .split(RegExp(r'\s+'))
                        .where((p) => p.isNotEmpty)
                        .toList();
              final fallbackFirstName = nameParts.isNotEmpty
                  ? nameParts.first
                  : (firebaseUser.email?.split('@').first ?? 'Athlete');
              final fallbackLastName = nameParts.length > 1
                  ? nameParts.sublist(1).join(' ')
                  : null;

              tx.set(rawDoc, {
                'email': firebaseUser.email ?? '',
                'firstName': fallbackFirstName,
                'lastName': fallbackLastName,
                'photoUrl': firebaseUser.photoURL,
                'city': null,
                'country': null,
                'primarySport': null,
                'bio': null,
                'birthDate': null,
                'gender': null,
                'weightKg': null,
                'authProvider': authProvider,
                'role': 'user',
                'totalDistanceMeters': 0.0,
                'totalActivitiesCount': 0,
                'followersCount': 0,
                'followingCount': 0,
                'donator': false,
                'streak': 0,
                'weeklyStreak': 0,
                'lastStreakDate': null,
                'createdAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
                'deletedAt': null,
              });
            } else {
              final existing = snap.data();

              tx.set(rawDoc, {
                'email': firebaseUser.email ?? existing?['email'] ?? '',
                if (firebaseUser.photoURL != null &&
                    existing?['photoUrl'] == null)
                  'photoUrl': firebaseUser.photoURL,
                if (existing == null || !existing.containsKey('donator'))
                  'donator': false,
                if (existing == null || !existing.containsKey('streak'))
                  'streak': 0,
                if (existing == null || !existing.containsKey('weeklyStreak'))
                  'weeklyStreak': 0,
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
            }
          })
          .timeout(const Duration(seconds: 10));

      debugPrint('Firestore syncUserOnAuth OK');
    } catch (e) {
      debugPrint('Firestore syncUserOnAuth FAILED: $e');
      rethrow;
    }
  }

  Future<UserModel?> getUser(String uid) async {
    final snap = await userDoc(uid).get();
    return snap.data();
  }

  Stream<UserModel?> watchUser(String uid) {
    return userDoc(uid).snapshots().map((snap) => snap.data());
  }

  Future<void> updateProfileFields({
    required String uid,
    String? firstName,
    String? lastName,
    String? photoUrl,
    String? city,
    String? country,
    String? primarySport,
    String? bio,
    DateTime? birthDate,
    bool clearBirthDate = false,
    String? gender,
    double? weightKg,
  }) async {
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (firstName != null && firstName.trim().isNotEmpty) {
      updates['firstName'] = firstName.trim();
    }

    if (lastName != null) {
      updates['lastName'] = lastName.trim().isEmpty ? null : lastName.trim();
    }

    if (photoUrl != null) {
      updates['photoUrl'] = photoUrl.trim().isEmpty ? null : photoUrl.trim();
    }

    if (city != null) {
      updates['city'] = city.trim().isEmpty ? null : city.trim();
    }

    if (country != null) {
      updates['country'] = country.trim().isEmpty ? null : country.trim();
    }

    if (primarySport != null) {
      updates['primarySport'] = primarySport.trim().isEmpty
          ? null
          : primarySport.trim();
    }

    if (bio != null) {
      updates['bio'] = bio.trim().isEmpty ? null : bio.trim();
    }

    if (clearBirthDate) {
      updates['birthDate'] = null;
    } else if (birthDate != null) {
      updates['birthDate'] = Timestamp.fromDate(birthDate);
    }

    if (gender != null) {
      updates['gender'] = gender.trim().isEmpty ? null : gender.trim();
    }

    if (weightKg != null) {
      updates['weightKg'] = weightKg;
    }

    debugPrint('Firestore updateProfileFields -> athlete_profiles/$uid');

    try {
      await _db
          .collection('athlete_profiles')
          .doc(uid)
          .update(updates)
          .timeout(const Duration(seconds: 10));

      debugPrint('Firestore updateProfileFields OK');
    } catch (e) {
      debugPrint('Firestore updateProfileFields FAILED: $e');
      rethrow;
    }
  }

  /// Sets the `donator` flag on `athlete_profiles/{uid}`.
  Future<void> setDonatorStatus({
    required String uid,
    bool donator = true,
  }) async {
    await save('athlete_profiles', uid, {
      'donator': donator,
      'updatedAt': FieldValue.serverTimestamp(),
    }, merge: true);
  }

  /// Persists streak counters and last active date on `athlete_profiles/{uid}`.
  Future<void> updateAthleteStreak({
    required String uid,
    required int streak,
    required int weeklyStreak,
    String? lastStreakDate,
  }) async {
    await save('athlete_profiles', uid, {
      'streak': streak < 0 ? 0 : streak,
      'weeklyStreak': weeklyStreak.clamp(0, 7),
      if (lastStreakDate != null) 'lastStreakDate': lastStreakDate,
      'updatedAt': FieldValue.serverTimestamp(),
    }, merge: true);
  }
}
