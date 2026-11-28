import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/gps_tracking_filter.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/route_camera_helper.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('real short walk (< 100m) preserves actual distance instead of 1.42 km fallback', () {
    final start = DateTime(2026, 11, 27, 18, 0);
    final points = [
      TrackPoint(
        lat: -6.2088,
        lng: 106.8456,
        elevationM: 20,
        timestamp: start,
        distanceKm: 0,
        speedKmh: 0,
        paceMinPerKm: 0,
        powerWatts: 0,
        cadenceSpm: 0,
      ),
      TrackPoint(
        lat: -6.2086,
        lng: 106.8456,
        elevationM: 21,
        timestamp: start.add(const Duration(seconds: 15)),
        distanceKm: 0.022,
        speedKmh: 5.2,
        paceMinPerKm: 11.5,
        powerWatts: 95,
        cadenceSpm: 112,
      ),
      TrackPoint(
        lat: -6.2085,
        lng: 106.8456,
        elevationM: 21,
        timestamp: start.add(const Duration(seconds: 28)),
        distanceKm: 0.035,
        speedKmh: 4.8,
        paceMinPerKm: 12.5,
        powerWatts: 90,
        cadenceSpm: 110,
      ),
    ];

    final finalized = ActivityTelemetryBuilder.buildFinalized(
      id: 'walk-1',
      sportName: 'Walk',
      title: '',
      description: '',
      privateNote: '',
      startedAt: start,
      endedAt: start.add(const Duration(seconds: 28)),
      movingTime: const Duration(seconds: 28),
      elapsedTime: const Duration(seconds: 28),
      rawDistanceKm: 0.035,
      rawElevationGainM: 0,
      rawRoutePoints: points,
      mediaPaths: const [],
      activityTags: const [],
      perceivedExertion: null,
      gear: null,
      visibility: ActivityVisibility.everyone,
      hideStartTime: false,
      hidePace: false,
      hideCalories: false,
      muteFromFeeds: false,
    );

    expect(finalized.distanceKm, 0.035);
    expect(finalized.movingTime, const Duration(seconds: 28));
    expect(finalized.routePoints.length, 3);
  });

  test('stationary GPS lock preserves 0.0 km without replacing with sample loop', () {
    final start = DateTime(2026, 11, 27, 18, 0);
    final finalized = ActivityTelemetryBuilder.buildFinalized(
      id: 'walk-stationary',
      sportName: 'Walk',
      title: '',
      description: '',
      privateNote: '',
      startedAt: start,
      endedAt: start.add(const Duration(seconds: 20)),
      movingTime: const Duration(seconds: 20),
      elapsedTime: const Duration(seconds: 20),
      rawDistanceKm: 0,
      rawElevationGainM: 0,
      rawRoutePoints: [
        TrackPoint(
          lat: -6.2088,
          lng: 106.8456,
          elevationM: 20,
          timestamp: start,
          distanceKm: 0,
          speedKmh: 0,
          paceMinPerKm: 0,
          powerWatts: 0,
          cadenceSpm: 0,
        ),
      ],
      mediaPaths: const [],
      activityTags: const [],
      perceivedExertion: null,
      gear: null,
      visibility: ActivityVisibility.everyone,
      hideStartTime: false,
      hidePace: false,
      hideCalories: false,
      muteFromFeeds: false,
    );

    expect(finalized.distanceKm, 0);
    expect(finalized.laps, isEmpty);
  });

  test('zero-GPS draft still generates indoor preview loop', () {
    final start = DateTime(2026, 11, 27, 18, 0);
    final finalized = ActivityTelemetryBuilder.buildFinalized(
      id: 'walk-indoor',
      sportName: 'Walk',
      title: '',
      description: '',
      privateNote: '',
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 10)),
      movingTime: const Duration(minutes: 10),
      elapsedTime: const Duration(minutes: 10),
      rawDistanceKm: 0,
      rawElevationGainM: 0,
      rawRoutePoints: const [],
      mediaPaths: const [],
      activityTags: const [],
      perceivedExertion: null,
      gear: null,
      visibility: ActivityVisibility.everyone,
      hideStartTime: false,
      hidePace: false,
      hideCalories: false,
      muteFromFeeds: false,
    );

    expect(finalized.distanceKm, 1.42);
    expect(finalized.routePoints, isNotEmpty);
  });

  test('GpsTrackingFilter filters noisy fixes, teleports, and computes fallback speed', () {
    expect(GpsTrackingFilter.isAcceptableFix(accuracyMeters: 12), isTrue);
    expect(GpsTrackingFilter.isAcceptableFix(accuracyMeters: 42), isFalse);

    expect(
      GpsTrackingFilter.isPlausibleJump(
        deltaMeters: 10,
        deltaSeconds: 5,
        sportName: 'Walk',
      ),
      isTrue,
    );
    expect(
      GpsTrackingFilter.isPlausibleJump(
        deltaMeters: 150,
        deltaSeconds: 2,
        sportName: 'Walk',
      ),
      isFalse,
    );

    final fallbackSpeed = GpsTrackingFilter.computeSpeedKmh(
      gpsSpeedMs: 0,
      deltaMeters: 15,
      deltaSeconds: 10,
      previousSpeedKmh: 0,
    );
    expect(fallbackSpeed, closeTo(5.4, 0.01));

    expect(
      GpsTrackingFilter.estimateCadenceSpm(speedKmh: 5.0, sportName: 'Walk'),
      inInclusiveRange(100, 130),
    );
    expect(
      GpsTrackingFilter.estimateCadenceSpm(speedKmh: 10.0, sportName: 'Run'),
      inInclusiveRange(155, 185),
    );
  });

  test('RouteCameraHelper expands single-point and tiny walk bounds cleanly', () {
    final bounds = RouteCameraHelper.computeSafeBounds(const [
      LatLng(-6.2088, 106.8456),
    ]);
    expect(bounds.north, greaterThan(bounds.south));
    expect(bounds.east, greaterThan(bounds.west));
    expect(bounds.north - bounds.south, closeTo(0.00036, 1e-6));

    final large = RouteCameraHelper.computeSafeBounds(const [
      LatLng(-6.2100, 106.8440),
      LatLng(-6.2050, 106.8490),
    ]);
    expect(large.south, closeTo(-6.2100, 1e-6));
    expect(large.north, closeTo(-6.2050, 1e-6));
    expect(large.west, closeTo(106.8440, 1e-6));
    expect(large.east, closeTo(106.8490, 1e-6));
  });

  test('RouteCameraHelper computes safe sheet padding and CameraFit', () {
    final padding = RouteCameraHelper.computeVisiblePadding(
      screenHeight: 800,
      topInset: 24,
      bottomCoveredFraction: 0.60,
    );
    expect(padding.top, 92);
    expect(padding.bottom, 496);

    final compactPadding = RouteCameraHelper.computeVisiblePadding(
      screenHeight: 200,
      topInset: 24,
      bottomCoveredFraction: 0.70,
    );
    expect(compactPadding.top + compactPadding.bottom, lessThan(200));

    final fit = RouteCameraHelper.buildCameraFit(
      points: const [LatLng(-6.2088, 106.8456), LatLng(-6.2085, 106.8459)],
      padding: padding,
    );
    expect(fit, isA<CameraFit>());
  });
}
