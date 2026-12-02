import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/map/models/place_spot.dart';
import 'package:kelompok_strava_uas_moprog/features/map/utils/spot_ranking.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/map_layer_toggles.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/spot_filter_bar.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('PlaceSpot & spot_ranking', () {
    test('PlaceSpot.fromOverpass parses run and bike spots and skips invalid ones', () {
      final park = PlaceSpot.fromOverpass({
        'type': 'way',
        'id': 101,
        'center': {'lat': -6.2, 'lon': 106.8},
        'tags': {'name': 'Taman Menteng', 'leisure': 'park'},
      });
      expect(park, isNotNull);
      expect(park!.id, 'way_101');
      expect(park.type, SpotType.run);

      final bikeWay = PlaceSpot.fromOverpass({
        'type': 'way',
        'id': 202,
        'lat': -6.21,
        'lon': 106.82,
        'tags': {'name': 'Jalur Sepeda Sudirman', 'highway': 'cycleway'},
      });
      expect(bikeWay, isNotNull);
      expect(bikeWay!.type, SpotType.bike);

      final unnamed = PlaceSpot.fromOverpass({
        'type': 'node',
        'id': 303,
        'lat': -6.22,
        'lon': 106.83,
        'tags': {'leisure': 'park'},
      });
      expect(unnamed, isNull);
    });

    test('PlaceSpot round-trips JSON and mergeSpots deduplicates by id', () {
      const a1 = PlaceSpot(
        id: '1',
        name: 'Spot A (Fresh)',
        type: SpotType.run,
        position: LatLng(-6.2, 106.8),
      );
      const a2 = PlaceSpot(
        id: '1',
        name: 'Spot A (Old)',
        type: SpotType.run,
        position: LatLng(-6.2, 106.8),
      );
      const b = PlaceSpot(
        id: '2',
        name: 'Spot B',
        type: SpotType.bike,
        position: LatLng(-6.21, 106.81),
      );

      final restored = PlaceSpot.fromJson(a1.toJson());
      expect(restored.id, a1.id);
      expect(restored.name, a1.name);
      expect(restored.type, a1.type);

      final merged = mergeSpots([a1], [a2, b]);
      expect(merged.map((s) => s.name), ['Spot A (Fresh)', 'Spot B']);
    });

    test('pickVisibleSpots filters by type and sorts nearest first', () {
      const user = LatLng(-6.2000, 106.8000);
      const nearRun = PlaceSpot(
        id: 'r1',
        name: 'Near Park',
        type: SpotType.run,
        position: LatLng(-6.2010, 106.8000),
      );
      const farRun = PlaceSpot(
        id: 'r2',
        name: 'Far Park',
        type: SpotType.run,
        position: LatLng(-6.2500, 106.8000),
      );
      const bikeSpot = PlaceSpot(
        id: 'b1',
        name: 'Bike Lane',
        type: SpotType.bike,
        position: LatLng(-6.2050, 106.8000),
      );

      final all = [farRun, bikeSpot, nearRun];
      final runOnly = pickVisibleSpots(all, filter: SpotType.run, user: user);
      expect(runOnly.map((s) => s.id), ['r1', 'r2']);

      final mixed = pickVisibleSpots(all, user: user);
      expect(mixed.map((s) => s.id), ['r1', 'b1', 'r2']);
    });
  });

  group('Map filter & toggle widgets', () {
    testWidgets('SpotFilterBar renders options and triggers onChanged', (tester) async {
      SpotType? selected;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SpotFilterBar(
              selected: null,
              onChanged: (value) => selected = value,
            ),
          ),
        ),
      );

      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Lari'), findsOneWidget);
      expect(find.text('Sepeda'), findsOneWidget);

      await tester.tap(find.text('Sepeda'));
      expect(selected, SpotType.bike);
    });

    testWidgets('MapLayerToggles toggles Club and Event layers', (tester) async {
      var showClubs = true;
      var showEvents = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MapLayerToggles(
              showClubs: showClubs,
              showEvents: showEvents,
              onClubsChanged: (v) => showClubs = v,
              onEventsChanged: (v) => showEvents = v,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Club'));
      await tester.tap(find.text('Event'));

      expect(showClubs, isFalse);
      expect(showEvents, isTrue);
    });
  });
}
