import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/data/badge_seed_catalog.dart';

/// Seeds the global Firestore `badges` catalog once when empty.
class BadgeFirestoreSeeder {
  BadgeFirestoreSeeder._();

  static const String collectionName = 'badges';

  static FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  static Future<void>? _inFlight;
  static bool _seededInSession = false;

  /// Ensures the `badges` collection has the default catalog if currently empty.
  static Future<void> ensureSeeded() {
    if (_seededInSession) return Future.value();
    return _inFlight ??= _runSeed()
        .timeout(const Duration(seconds: 10))
        .then((_) {
          _seededInSession = true;
        })
        .catchError((Object e, StackTrace st) {
          debugPrint('[BadgeSeeder] timeout/error: $e');
        })
        .whenComplete(() {
          _inFlight = null;
        });
  }

  static Future<void> _runSeed() async {
    final existing = await _firestore
        .collection(collectionName)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) return;

    final batch = _firestore.batch();
    for (final badge in defaultBadgeCatalog) {
      batch.set(
        _firestore.collection(collectionName).doc(badge.id),
        badge.toJson(),
      );
    }
    await batch.commit();
  }
}
