import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/gps_tracking_filter.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/route_camera_helper.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';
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

  test('zero-GPS draft preserves 0.0 km with empty route, segments, and best efforts (no fake loop)', () {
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

    expect(finalized.distanceKm, 0);
    expect(finalized.elevationGainM, 0);
    expect(finalized.routePoints, isEmpty);
    expect(finalized.segments, isEmpty);
    expect(finalized.bestEfforts, isEmpty);
    expect(finalized.laps, isEmpty);
  });

  test('computes real best efforts from TrackPoints and produces no fake segments', () {
    final start = DateTime(2026, 11, 27, 18, 0);
    // 1.1 km over 330s (5:00 /km -> 400m in 120s, 1K in 300s)
    final points = List<TrackPoint>.generate(12, (i) {
      final t = i / 11.0;
      return TrackPoint(
        lat: -6.2088 + t * 0.01,
        lng: 106.8456,
        elevationM: 20 + t * 5,
        timestamp: start.add(Duration(seconds: (t * 330).round())),
        distanceKm: t * 1.1,
        speedKmh: 12.0,
        paceMinPerKm: 5.0,
        powerWatts: 220,
        cadenceSpm: 170,
      );
    });

    final finalized = ActivityTelemetryBuilder.buildFinalized(
      id: 'run-real-efforts',
      sportName: 'Run',
      title: '',
      description: '',
      privateNote: '',
      startedAt: start,
      endedAt: start.add(const Duration(seconds: 330)),
      movingTime: const Duration(seconds: 330),
      elapsedTime: const Duration(seconds: 330),
      rawDistanceKm: 1.1,
      rawElevationGainM: 5,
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

    expect(finalized.segments, isEmpty);
    expect(finalized.bestEfforts.map((e) => e.distanceLabel), containsAll(['400m', '1/2 Mile', '1K']));
    final effort400 = finalized.bestEfforts.firstWhere((e) => e.distanceLabel == '400m');
    final effort1k = finalized.bestEfforts.firstWhere((e) => e.distanceLabel == '1K');
    expect(effort400.time.inSeconds, inInclusiveRange(115, 125));
    expect(effort1k.time.inSeconds, inInclusiveRange(295, 305));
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
      GpsTrackingFilter.estimateCadenceSpm(speedKmh: 0.6, sportName: 'Walk'),
      inInclusiveRange(15, 25),
    );
    expect(
      GpsTrackingFilter.estimatePowerWatts(speedKmh: 0.6, sportName: 'Walk'),
      inInclusiveRange(5.0, 18.0),
    );
    expect(
      GpsTrackingFilter.estimateCadenceSpm(speedKmh: 5.0, sportName: 'Walk'),
      inInclusiveRange(105, 125),
    );
    expect(
      GpsTrackingFilter.estimatePowerWatts(speedKmh: 5.0, sportName: 'Walk'),
      inInclusiveRange(65.0, 100.0),
    );
    expect(
      GpsTrackingFilter.estimateCadenceSpm(speedKmh: 10.0, sportName: 'Run'),
      inInclusiveRange(162, 182),
    );
    expect(
      GpsTrackingFilter.estimatePowerWatts(speedKmh: 10.0, sportName: 'Run'),
      inInclusiveRange(175.0, 220.0),
    );
  });

  test('GpsTrackingFilter rejects noisy altitude spikes on flat 20m walk and tracks real climbs', () {
    // Noisy spike with poor altitudeAccuracy (> 15 m) is ignored
    final noisy = GpsTrackingFilter.processAltitudeSample(
      rawAltitudeM: 51.0,
      altitudeAccuracyMeters: 28.0,
      deltaMeters: 5.0,
      previousSmoothedM: 20.0,
      previousAnchorM: 20.0,
    );
    expect(noisy.smoothedAltitudeM, 20.0);
    expect(noisy.addedGainM, 0.0);

    // Small flat-walk drift with good accuracy stays under 5 m deadband -> 0 m gain
    var smoothed = 20.0;
    var anchor = 20.0;
    var totalGain = 0.0;
    for (final rawAlt in [21.2, 22.0, 20.8, 21.5]) {
      final res = GpsTrackingFilter.processAltitudeSample(
        rawAltitudeM: rawAlt,
        altitudeAccuracyMeters: 6.0,
        deltaMeters: 5.0,
        previousSmoothedM: smoothed,
        previousAnchorM: anchor,
      );
      smoothed = res.smoothedAltitudeM;
      anchor = res.anchorAltitudeM;
      totalGain += res.addedGainM;
    }
    expect(totalGain, 0.0);

    // Real 30 m uphill climb over 300 m accumulates realistic gain (> 15 m)
    smoothed = 20.0;
    anchor = 20.0;
    totalGain = 0.0;
    for (var i = 1; i <= 15; i++) {
      final res = GpsTrackingFilter.processAltitudeSample(
        rawAltitudeM: 20.0 + i * 2.0,
        altitudeAccuracyMeters: 6.0,
        deltaMeters: 20.0,
        previousSmoothedM: smoothed,
        previousAnchorM: anchor,
      );
      smoothed = res.smoothedAltitudeM;
      anchor = res.anchorAltitudeM;
      totalGain += res.addedGainM;
    }
    expect(totalGain, greaterThan(15.0));
  });

  test('time-weighted RecordedActivityModel averages stay consistent on 2-min 20m walk', () {
    final start = DateTime(2026, 11, 28, 12, 0);
    final activity = RecordedActivityModel(
      id: 'walk-2min',
      sportName: 'Walk',
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 2)),
      movingTime: const Duration(minutes: 2),
      elapsedTime: const Duration(minutes: 2),
      distanceKm: 0.02,
      routePoints: [
        TrackPoint(
          lat: -6.2088,
          lng: 106.8456,
          elevationM: 20,
          timestamp: start,
          distanceKm: 0,
          speedKmh: 0.6,
          paceMinPerKm: 100,
          powerWatts: 9,
          cadenceSpm: 19,
        ),
        TrackPoint(
          lat: -6.2086,
          lng: 106.8456,
          elevationM: 20,
          timestamp: start.add(const Duration(seconds: 25)),
          distanceKm: 0.02,
          speedKmh: 0.6,
          paceMinPerKm: 100,
          powerWatts: 9,
          cadenceSpm: 19,
        ),
      ],
    );

    expect(activity.avgCadenceSpm, lessThan(20));
    expect(activity.avgPowerWatts, lessThan(10));
  });

  testWidgets('ActivityAnalysisChartsSection gates Pace/Power/Cadence under 50m', (tester) async {
    final start = DateTime(2026, 11, 28, 12, 0);
    final shortWalk = RecordedActivityModel(
      id: 'short-20m',
      sportName: 'Walk',
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 2)),
      movingTime: const Duration(minutes: 2),
      elapsedTime: const Duration(minutes: 2),
      distanceKm: 0.02,
      routePoints: [
        TrackPoint(
          lat: -6.2088,
          lng: 106.8456,
          elevationM: 20,
          timestamp: start,
          distanceKm: 0,
          speedKmh: 0.6,
          paceMinPerKm: 100,
          powerWatts: 9,
          cadenceSpm: 19,
        ),
        TrackPoint(
          lat: -6.2086,
          lng: 106.8456,
          elevationM: 20,
          timestamp: start.add(const Duration(minutes: 2)),
          distanceKm: 0.02,
          speedKmh: 0.6,
          paceMinPerKm: 100,
          powerWatts: 9,
          cadenceSpm: 19,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ActivityAnalysisChartsSection(activity: shortWalk),
          ),
        ),
      ),
    );

    expect(
      find.text('More distance needed for detailed charts'),
      findsOneWidget,
    );
    expect(find.text('Pace'), findsNothing);
    expect(find.text('Power'), findsNothing);
    expect(find.text('Cadence'), findsNothing);
    expect(find.text('Elevation'), findsOneWidget);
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
