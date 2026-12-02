import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:latlong2/latlong.dart';

/// Target route polyline & metadata for in-tracker navigation.
class NavigationTarget {
  final String id;
  final String name;
  final List<LatLng> waypoints;
  final double totalDistanceKm;
  final String sourceLabel;

  const NavigationTarget({
    required this.id,
    required this.name,
    required this.waypoints,
    required this.totalDistanceKm,
    required this.sourceLabel,
  });
}

/// Real-time navigation guidance state relative to a [NavigationTarget].
class NavigationProgress {
  final double distanceRemainingKm;
  final double offRouteDistanceM;
  final bool isOffRoute;
  final double bearingDegrees;
  final String cardinalDirection;
  final double progressFraction;

  const NavigationProgress({
    required this.distanceRemainingKm,
    required this.offRouteDistanceM,
    required this.isOffRoute,
    required this.bearingDegrees,
    required this.cardinalDirection,
    required this.progressFraction,
  });
}

/// Builds saved or OSRM-routed navigation targets and computes live guidance.
class RouteNavigationService {
  RouteNavigationService._();

  static const Distance _distance = Distance();

  static NavigationTarget? fromRecordedActivity(
    RecordedActivityModel activity,
  ) {
    if (activity.routePoints.length < 2) return null;
    final waypoints = [
      for (final p in activity.routePoints) LatLng(p.lat, p.lng),
    ];
    final totalKm = _polylineDistanceKm(waypoints);
    return NavigationTarget(
      id: activity.id,
      name: activity.effectiveTitle,
      waypoints: waypoints,
      totalDistanceKm: totalKm,
      sourceLabel: 'Saved ${activity.sportName}',
    );
  }

  static Future<NavigationTarget> fetchRouteToDestination({
    required LatLng origin,
    required LatLng destination,
    required String sportName,
    String? destinationLabel,
    http.Client? client,
  }) async {
    final lower = sportName.toLowerCase();
    final profile = (lower.contains('ride') || lower.contains('cycl'))
        ? 'bike'
        : 'foot';
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/$profile/'
      '${origin.longitude},${origin.latitude};'
      '${destination.longitude},${destination.latitude}'
      '?overview=full&geometries=geojson',
    );

    final httpClient = client ?? http.Client();
    final shouldClose = client == null;

    try {
      final response = await httpClient
          .get(url)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final routes = decoded['routes'] as List?;
          if (routes != null && routes.isNotEmpty) {
            final first = routes.first as Map<String, dynamic>;
            final geometry = first['geometry'] as Map<String, dynamic>?;
            final coords = geometry?['coordinates'] as List?;
            if (coords != null && coords.length >= 2) {
              final waypoints = <LatLng>[];
              for (final item in coords) {
                if (item is List && item.length >= 2) {
                  final lng = (item[0] as num?)?.toDouble();
                  final lat = (item[1] as num?)?.toDouble();
                  if (lat != null && lng != null) {
                    waypoints.add(LatLng(lat, lng));
                  }
                }
              }
              if (waypoints.length >= 2) {
                final distMeters = (first['distance'] as num?)?.toDouble();
                final totalKm = distMeters != null
                    ? distMeters / 1000.0
                    : _polylineDistanceKm(waypoints);
                return NavigationTarget(
                  id: 'dest_${DateTime.now().millisecondsSinceEpoch}',
                  name: destinationLabel ?? 'Pinned Destination',
                  waypoints: waypoints,
                  totalDistanceKm: totalKm,
                  sourceLabel: 'OSRM $profile route',
                );
              }
            }
          }
        }
      }
    } catch (_) {
      // Fallback to direct bearing below.
    } finally {
      if (shouldClose) {
        httpClient.close();
      }
    }

    final direct = [origin, destination];
    return NavigationTarget(
      id: 'direct_${DateTime.now().millisecondsSinceEpoch}',
      name: destinationLabel ?? 'Pinned Destination',
      waypoints: direct,
      totalDistanceKm: _polylineDistanceKm(direct),
      sourceLabel: 'Direct Bearing',
    );
  }

  static NavigationProgress computeProgress({
    required LatLng current,
    required NavigationTarget target,
  }) {
    final pts = target.waypoints;
    if (pts.isEmpty) {
      return const NavigationProgress(
        distanceRemainingKm: 0,
        offRouteDistanceM: 0,
        isOffRoute: false,
        bearingDegrees: 0,
        cardinalDirection: 'N',
        progressFraction: 0,
      );
    }
    if (pts.length == 1) {
      final meters = _distance.as(LengthUnit.Meter, current, pts.first);
      final bearing = _bearingDegrees(current, pts.first);
      return NavigationProgress(
        distanceRemainingKm: meters / 1000.0,
        offRouteDistanceM: meters,
        isOffRoute: meters > 40.0,
        bearingDegrees: bearing,
        cardinalDirection: _cardinalFromBearing(bearing),
        progressFraction: 0,
      );
    }

    var nearestIndex = 0;
    var minMeters = double.infinity;
    for (var i = 0; i < pts.length; i++) {
      final d = _distance.as(LengthUnit.Meter, current, pts[i]);
      if (d < minMeters) {
        minMeters = d;
        nearestIndex = i;
      }
    }

    var remainingM = minMeters;
    for (var i = nearestIndex; i < pts.length - 1; i++) {
      remainingM += _distance.as(LengthUnit.Meter, pts[i], pts[i + 1]);
    }

    final lookAheadIndex = math.min(nearestIndex + 1, pts.length - 1);
    final bearing = _bearingDegrees(current, pts[lookAheadIndex]);
    final totalKm = target.totalDistanceKm > 0
        ? target.totalDistanceKm
        : _polylineDistanceKm(pts);
    final remainingKm = remainingM / 1000.0;
    final fraction = totalKm > 0
        ? (1.0 - (remainingKm / totalKm)).clamp(0.0, 1.0)
        : 0.0;

    return NavigationProgress(
      distanceRemainingKm: remainingKm,
      offRouteDistanceM: minMeters,
      isOffRoute: minMeters > 40.0,
      bearingDegrees: bearing,
      cardinalDirection: _cardinalFromBearing(bearing),
      progressFraction: fraction,
    );
  }

  static double _polylineDistanceKm(List<LatLng> pts) {
    if (pts.length < 2) return 0;
    var meters = 0.0;
    for (var i = 0; i < pts.length - 1; i++) {
      meters += _distance.as(LengthUnit.Meter, pts[i], pts[i + 1]);
    }
    return meters / 1000.0;
  }

  static double _bearingDegrees(LatLng from, LatLng to) {
    final lat1 = from.latitudeInRad;
    final lat2 = to.latitudeInRad;
    final dLng = to.longitudeInRad - from.longitudeInRad;
    final y = math.sin(dLng) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    final deg = math.atan2(y, x) * 180.0 / math.pi;
    return (deg + 360.0) % 360.0;
  }

  static String _cardinalFromBearing(double bearing) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final index = ((bearing + 22.5) % 360.0) ~/ 45.0;
    return dirs[index.clamp(0, 7)];
  }
}
