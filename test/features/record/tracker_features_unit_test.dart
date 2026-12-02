import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_cadence_parser.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/map_layer_config.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/tracker_settings.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/live_location_beacon_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/route_navigation_service.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('MapLayerConfig', () {
    test('round-trips JSON and exposes all 5 TrackerMapType URLs', () {
      const config = MapLayerConfig(
        mapType: TrackerMapType.hybrid,
        showPersonalHeatmap: true,
        showPointsOfInterest: true,
        showTrailOverlay: true,
      );

      final decoded = MapLayerConfig.fromJson(config.toJson());
      expect(decoded.mapType, TrackerMapType.hybrid);
      expect(decoded.showPersonalHeatmap, isTrue);
      expect(decoded.showPointsOfInterest, isTrue);
      expect(decoded.showTrailOverlay, isTrue);
      expect(
        decoded.activeAttributionSummary,
        contains('Esri World Imagery & Reference Labels'),
      );
      expect(
        decoded.activeAttributionSummary,
        contains('Waymarked Trails'),
      );

      for (final type in TrackerMapType.values) {
        expect(type.urlTemplate, startsWith('https://'));
        expect(type.urlTemplate, isNot(contains('cartocdn')));
        expect(type.overlayUrlTemplate ?? '', isNot(contains('cartocdn')));
        expect(type.attribution, isNotEmpty);
      }
    });
  });

  group('TrackerSettings', () {
    test('round-trips JSON and formats summaryText', () {
      const settings = TrackerSettings(
        autoPauseEnabled: true,
        audioCuesEnabled: true,
        splitIntervalKm: 0.5,
        keepScreenOn: true,
        liveSegmentsEnabled: false,
        gpsAccuracyMode: GpsAccuracyMode.batterySaver,
      );

      final decoded = TrackerSettings.fromJson(settings.toJson());
      expect(decoded.autoPauseEnabled, isTrue);
      expect(decoded.splitIntervalKm, 0.5);
      expect(decoded.liveSegmentsEnabled, isFalse);
      expect(decoded.gpsAccuracyMode, GpsAccuracyMode.batterySaver);
      expect(decoded.summaryText, contains('Auto-pause'));
      expect(decoded.summaryText, contains('Audio 0.5 km'));
      expect(decoded.summaryText, contains('Screen on'));
    });
  });

  group('BleCadenceParser', () {
    test('parses GATT 0x2A53 Running Speed & Cadence measurement', () {
      // Speed = 768 / 256 = 3.0 m/s = 10.8 km/h; Cadence = 174 spm
      final sample = BleCadenceParser.parseRscMeasurement([0x00, 0x00, 0x03, 174]);
      expect(sample, isNotNull);
      expect(sample!.sensorType, BleSensorType.runningCadence);
      expect(sample.cadenceSpm, 174);
      expect(sample.speedKmh, closeTo(10.8, 0.01));
    });

    test('parses GATT 0x2A5B Cycling CSC measurement with 16-bit rollover', () {
      // Initial packet: wheel=100, wheelTime=65000, crank=50, crankTime=65000
      final firstPacket = [
        0x03, // wheel + crank flags
        100, 0, 0, 0, // wheel revs = 100
        0xE8, 0xFD, // wheel time = 65000
        50, 0, // crank revs = 50
        0xE8, 0xFD, // crank time = 65000
      ];
      final (firstSample, state1) = BleCadenceParser.parseCscMeasurement(firstPacket);
      expect(firstSample, isNull);

      // Next packet 1.0s (1024 ticks) later: 65000 + 1024 = 66024 -> uint16 rollover = 488 (0x01E8)
      // wheelRevs = 102 (+2 revs), crankRevs = 52 (+2 revs -> 120 rpm)
      final secondPacket = [
        0x03,
        102, 0, 0, 0,
        0xE8, 0x01,
        52, 0,
        0xE8, 0x01,
      ];
      final (secondSample, _) = BleCadenceParser.parseCscMeasurement(
        secondPacket,
        previous: state1,
      );
      expect(secondSample, isNotNull);
      expect(secondSample!.sensorType, BleSensorType.cyclingCadence);
      expect(secondSample.cadenceSpm, 120);
      expect(secondSample.speedKmh, closeTo(2 * 2.105 * 3.6, 0.1));
    });
  });

  group('RouteNavigationService', () {
    test('builds target from RecordedActivityModel and detects off-route', () {
      final start = DateTime(2026, 12, 2, 7, 0);
      final activity = RecordedActivityModel(
        id: 'nav-1',
        sportName: 'Run',
        title: 'Monas Loop',
        startedAt: start,
        endedAt: start.add(const Duration(minutes: 20)),
        movingTime: const Duration(minutes: 20),
        elapsedTime: const Duration(minutes: 20),
        distanceKm: 2.0,
        routePoints: [
          TrackPoint(
            lat: -6.1750,
            lng: 106.8270,
            elevationM: 10,
            timestamp: start,
            distanceKm: 0,
            speedKmh: 10,
            paceMinPerKm: 6,
            powerWatts: 200,
            cadenceSpm: 168,
          ),
          TrackPoint(
            lat: -6.1700,
            lng: 106.8270,
            elevationM: 10,
            timestamp: start.add(const Duration(minutes: 10)),
            distanceKm: 0.55,
            speedKmh: 10,
            paceMinPerKm: 6,
            powerWatts: 200,
            cadenceSpm: 168,
          ),
        ],
      );

      final target = RouteNavigationService.fromRecordedActivity(activity);
      expect(target, isNotNull);
      expect(target!.waypoints.length, 2);

      final onRoute = RouteNavigationService.computeProgress(
        current: const LatLng(-6.1750, 106.8270),
        target: target,
      );
      expect(onRoute.isOffRoute, isFalse);
      expect(onRoute.cardinalDirection, 'N');
      expect(onRoute.distanceRemainingKm, greaterThan(0.4));

      final offRoute = RouteNavigationService.computeProgress(
        current: const LatLng(-6.1750, 106.8350),
        target: target,
      );
      expect(offRoute.isOffRoute, isTrue);
      expect(offRoute.offRouteDistanceM, greaterThan(40));
    });

    test('parses OSRM GeoJSON route and falls back to direct bearing on error', () async {
      final okClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'routes': [
              {
                'distance': 1250.0,
                'geometry': {
                  'coordinates': [
                    [106.8270, -6.1750],
                    [106.8280, -6.1730],
                    [106.8290, -6.1710],
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final osrmTarget = await RouteNavigationService.fetchRouteToDestination(
        origin: const LatLng(-6.1750, 106.8270),
        destination: const LatLng(-6.1710, 106.8290),
        sportName: 'Run',
        client: okClient,
      );
      expect(osrmTarget.waypoints.length, 3);
      expect(osrmTarget.totalDistanceKm, closeTo(1.25, 0.01));
      expect(osrmTarget.sourceLabel, 'OSRM foot route');

      final failClient = MockClient((_) async => http.Response('error', 500));
      final fallbackTarget = await RouteNavigationService.fetchRouteToDestination(
        origin: const LatLng(-6.1750, 106.8270),
        destination: const LatLng(-6.1710, 106.8290),
        sportName: 'Ride',
        client: failClient,
      );
      expect(fallbackTarget.waypoints.length, 2);
      expect(fallbackTarget.sourceLabel, 'Direct Bearing');
    });
  });

  group('LiveLocationBeaconService', () {
    test('builds GitHub Pages live URL and handles uninitialized Firebase gracefully', () async {
      const service = LiveLocationBeaconService();
      final session = await service.startBeacon(
        sportName: 'Run',
        lat: -6.1750,
        lng: 106.8270,
      );

      expect(
        session.shareUrl,
        startsWith(
          'https://normtrytocode.github.io/kelompok_strava_uas_moprog/live.html#b=',
        ),
      );
      expect(session.isActive, isTrue);
      expect(session.syncedToCloud, isFalse);

      final updated = await service.updateBeacon(
        session,
        lat: -6.1740,
        lng: 106.8280,
        distanceKm: 0.2,
        elapsedSeconds: 45,
        speedKmh: 10.2,
      );
      expect(updated.trail.length, 2);

      final stopped = await service.stopBeacon(updated);
      expect(stopped.isActive, isFalse);
    });
  });
}
