import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

/// Active or ended live-location beacon session.
class LiveBeaconSession {
  final String token;
  final String shareUrl;
  final DateTime startedAt;
  final bool isActive;
  final double? lastLat;
  final double? lastLng;
  final double distanceKm;
  final int elapsedSeconds;
  final double speedKmh;
  final String sportName;
  final bool syncedToCloud;
  final List<List<double>> trail;

  const LiveBeaconSession({
    required this.token,
    required this.shareUrl,
    required this.startedAt,
    required this.isActive,
    this.lastLat,
    this.lastLng,
    required this.distanceKm,
    required this.elapsedSeconds,
    required this.speedKmh,
    required this.sportName,
    required this.syncedToCloud,
    this.trail = const [],
  });

  LiveBeaconSession copyWith({
    String? shareUrl,
    bool? isActive,
    double? lastLat,
    double? lastLng,
    double? distanceKm,
    int? elapsedSeconds,
    double? speedKmh,
    bool? syncedToCloud,
    List<List<double>>? trail,
  }) {
    return LiveBeaconSession(
      token: token,
      shareUrl: shareUrl ?? this.shareUrl,
      startedAt: startedAt,
      isActive: isActive ?? this.isActive,
      lastLat: lastLat ?? this.lastLat,
      lastLng: lastLng ?? this.lastLng,
      distanceKm: distanceKm ?? this.distanceKm,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      speedKmh: speedKmh ?? this.speedKmh,
      sportName: sportName,
      syncedToCloud: syncedToCloud ?? this.syncedToCloud,
      trail: trail ?? this.trail,
    );
  }
}

/// Streams real-time GPS beacon coordinates to Firestore & GitHub Pages `live.html`.
class LiveLocationBeaconService {
  static const String defaultLiveBaseUrl =
      'https://normtrytocode.github.io/kelompok_strava_uas_moprog/live.html';

  final String baseUrl;
  final FirebaseFirestore? firestore;

  const LiveLocationBeaconService({
    this.baseUrl = defaultLiveBaseUrl,
    this.firestore,
  });

  static String buildLiveUrl({
    String baseUrl = defaultLiveBaseUrl,
    required String token,
    double? lat,
    double? lng,
    required String sportName,
    double distanceKm = 0,
    int elapsedSeconds = 0,
    double speedKmh = 0,
  }) {
    final buffer = StringBuffer('$baseUrl#b=${Uri.encodeComponent(token)}');
    buffer.write('&s=${Uri.encodeComponent(sportName)}');
    if (lat != null && lng != null) {
      buffer.write('&lat=${lat.toStringAsFixed(5)}');
      buffer.write('&lng=${lng.toStringAsFixed(5)}');
    }
    buffer.write('&d=${distanceKm.toStringAsFixed(2)}');
    buffer.write('&t=$elapsedSeconds');
    buffer.write('&v=${speedKmh.toStringAsFixed(1)}');
    return buffer.toString();
  }

  Future<LiveBeaconSession> startBeacon({
    required String sportName,
    double? lat,
    double? lng,
    double distanceKm = 0,
    int elapsedSeconds = 0,
    double speedKmh = 0,
  }) async {
    final now = DateTime.now();
    final suffix = math.Random().nextInt(999999).toString().padLeft(6, '0');
    final token = 'b_${now.millisecondsSinceEpoch}_$suffix';
    final trail = (lat != null && lng != null)
        ? <List<double>>[
            [lat, lng],
          ]
        : const <List<double>>[];

    final shareUrl = buildLiveUrl(
      baseUrl: baseUrl,
      token: token,
      lat: lat,
      lng: lng,
      sportName: sportName,
      distanceKm: distanceKm,
      elapsedSeconds: elapsedSeconds,
      speedKmh: speedKmh,
    );

    var synced = false;
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      await db.collection('live_beacons').doc(token).set({
        'active': true,
        'sportName': sportName,
        'lat': lat,
        'lng': lng,
        'distanceKm': distanceKm,
        'elapsedSeconds': elapsedSeconds,
        'speedKmh': speedKmh,
        'startedAt': now.toUtc().toIso8601String(),
        'updatedAt': now.toUtc().toIso8601String(),
        'trail': [
          for (final p in trail) {'lat': p[0], 'lng': p[1]},
        ],
      });
      synced = true;
    } catch (_) {
      synced = false;
    }

    return LiveBeaconSession(
      token: token,
      shareUrl: shareUrl,
      startedAt: now,
      isActive: true,
      lastLat: lat,
      lastLng: lng,
      distanceKm: distanceKm,
      elapsedSeconds: elapsedSeconds,
      speedKmh: speedKmh,
      sportName: sportName,
      syncedToCloud: synced,
      trail: trail,
    );
  }

  Future<LiveBeaconSession> updateBeacon(
    LiveBeaconSession session, {
    double? lat,
    double? lng,
    required double distanceKm,
    required int elapsedSeconds,
    required double speedKmh,
  }) async {
    if (!session.isActive) return session;
    final effectiveLat = lat ?? session.lastLat;
    final effectiveLng = lng ?? session.lastLng;
    final nextTrail = <List<double>>[...session.trail];
    if (effectiveLat != null && effectiveLng != null) {
      final isDuplicate =
          nextTrail.isNotEmpty &&
          (nextTrail.last[0] - effectiveLat).abs() < 1e-6 &&
          (nextTrail.last[1] - effectiveLng).abs() < 1e-6;
      if (!isDuplicate) {
        nextTrail.add([effectiveLat, effectiveLng]);
      }
    }
    final cappedTrail = nextTrail.length > 40
        ? nextTrail.sublist(nextTrail.length - 40)
        : nextTrail;

    final updatedUrl = buildLiveUrl(
      baseUrl: baseUrl,
      token: session.token,
      lat: effectiveLat,
      lng: effectiveLng,
      sportName: session.sportName,
      distanceKm: distanceKm,
      elapsedSeconds: elapsedSeconds,
      speedKmh: speedKmh,
    );

    var synced = session.syncedToCloud;
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      await db.collection('live_beacons').doc(session.token).set({
        'active': true,
        'sportName': session.sportName,
        'lat': effectiveLat,
        'lng': effectiveLng,
        'distanceKm': distanceKm,
        'elapsedSeconds': elapsedSeconds,
        'speedKmh': speedKmh,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
        'trail': [
          for (final p in cappedTrail) {'lat': p[0], 'lng': p[1]},
        ],
      }, SetOptions(merge: true));
      synced = true;
    } catch (_) {}

    return session.copyWith(
      shareUrl: updatedUrl,
      lastLat: effectiveLat,
      lastLng: effectiveLng,
      distanceKm: distanceKm,
      elapsedSeconds: elapsedSeconds,
      speedKmh: speedKmh,
      syncedToCloud: synced,
      trail: cappedTrail,
    );
  }

  Future<LiveBeaconSession> stopBeacon(LiveBeaconSession session) async {
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      await db.collection('live_beacons').doc(session.token).set({
        'active': false,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (_) {}
    return session.copyWith(isActive: false);
  }
}
