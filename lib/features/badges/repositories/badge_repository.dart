import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/data/badge_firestore_seeder.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/data/badge_seed_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/models/badge_definition.dart';

class BadgeRepository {
  BadgeRepository._();

  static final BadgeRepository instance = BadgeRepository._();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  List<BadgeDefinition> _mapAndSort(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    if (snapshot.docs.isEmpty) {
      return List<BadgeDefinition>.from(defaultBadgeCatalog);
    }

    final List<BadgeDefinition> items = snapshot.docs
        .map((doc) {
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] ??= doc.id;
          return BadgeDefinition.fromJson(data);
        })
        .where((badge) => badge.isActive)
        .toList();

    if (items.isEmpty) {
      return List<BadgeDefinition>.from(defaultBadgeCatalog);
    }

    items.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return items;
  }

  Stream<List<BadgeDefinition>> watchCatalog() {
    return _firestore
        .collection(BadgeFirestoreSeeder.collectionName)
        .snapshots()
        .map(_mapAndSort)
        .handleError((_, _) => List<BadgeDefinition>.from(defaultBadgeCatalog));
  }

  Future<List<BadgeDefinition>> fetchCatalog() async {
    try {
      final snapshot = await _firestore
          .collection(BadgeFirestoreSeeder.collectionName)
          .get()
          .timeout(const Duration(seconds: 10));
      return _mapAndSort(snapshot);
    } catch (_) {
      return List<BadgeDefinition>.from(defaultBadgeCatalog);
    }
  }
}
