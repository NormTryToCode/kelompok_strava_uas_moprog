import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/record_sport_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';

void main() {
  group('Strength sport & muscle models', () {
    test('RecordSportCatalog identifies Strength category sports accurately', () {
      for (final name in [
        'Weight Training',
        'Workout',
        'HIIT',
        'Crossfit',
        'Physical Therapy',
        'Hybrid Racing',
      ]) {
        expect(RecordSportCatalog.isStrengthSportName(name), isTrue);
      }

      for (final name in ['Run', 'Walk', 'Ride', 'Swim']) {
        expect(RecordSportCatalog.isStrengthSportName(name), isFalse);
      }
    });

    test('MuscleGroup.fromLabels maps guided aliases and splitPresets are valid', () {
      final parsed = MuscleGroup.fromLabels([
        'Quads',
        'Core',
        'Hip Flexors',
        'Upper Back',
      ]);

      expect(
        parsed,
        containsAll([
          MuscleGroup.quads,
          MuscleGroup.abs,
          MuscleGroup.upperBack,
        ]),
      );

      for (final entry in MuscleGroup.splitPresets.entries) {
        expect(entry.value, isNotEmpty, reason: '${entry.key} should not be empty');
      }
    });
  });

  group('HeartRateEngine & Strength telemetry builder', () {
    test('zoneForBpm classifies Zones 1-5 and nextSimulatedBpm tracks effort', () {
      expect(HeartRateEngine.zoneForBpm(95), HeartRateZone.warmup);
      expect(HeartRateEngine.zoneForBpm(120), HeartRateZone.fatBurn);
      expect(HeartRateEngine.zoneForBpm(140), HeartRateZone.aerobic);
      expect(HeartRateEngine.zoneForBpm(160), HeartRateZone.anaerobic);
      expect(HeartRateEngine.zoneForBpm(178), HeartRateZone.peak);

      var bpm = HeartRateEngine.defaultRestingBpm;
      for (var t = 1; t <= 12; t++) {
        bpm = HeartRateEngine.nextSimulatedBpm(
          currentBpm: bpm,
          effort: StrengthEffortLevel.highIntensity,
          elapsedSeconds: t,
          activeMuscleCount: 3,
        );
      }
      expect(bpm, greaterThan(105));

      var recovered = bpm;
      for (var t = 13; t <= 24; t++) {
        recovered = HeartRateEngine.nextSimulatedBpm(
          currentBpm: recovered,
          effort: StrengthEffortLevel.resting,
          elapsedSeconds: t,
          activeMuscleCount: 3,
        );
      }
      expect(recovered, lessThan(bpm));
    });

    test('zoneBreakdown sums to 100% and estimateStrengthCalories returns > 0', () {
      final now = DateTime(2026, 6, 17, 7);
      final samples = [
        HeartRateSample(timestamp: now, bpm: 100, elapsedSeconds: 0),
        HeartRateSample(timestamp: now, bpm: 122, elapsedSeconds: 10),
        HeartRateSample(timestamp: now, bpm: 142, elapsedSeconds: 20),
        HeartRateSample(timestamp: now, bpm: 162, elapsedSeconds: 30),
      ];

      final breakdown = HeartRateEngine.zoneBreakdown(samples);
      final totalPct = breakdown.fold<double>(0, (acc, z) => acc + z.percentage);
      expect(totalPct, closeTo(100.0, 0.01));

      final kcal = HeartRateEngine.estimateStrengthCalories(
        avgBpm: HeartRateEngine.averageBpm(samples),
        duration: const Duration(minutes: 30),
      );
      expect(kcal, greaterThan(120));
    });

    test('ActivityTelemetryBuilder keeps 0 distance/GPS for Strength and preserves HR + muscles', () {
      final start = DateTime(2026, 6, 17, 7);
      final samples = [
        HeartRateSample(timestamp: start, bpm: 118, elapsedSeconds: 0),
        HeartRateSample(
          timestamp: start.add(const Duration(minutes: 10)),
          bpm: 146,
          elapsedSeconds: 600,
        ),
      ];
      final sets = [
        StrengthSetLog(
          id: 's1',
          muscleGroup: 'Chest',
          exerciseName: 'Bench Press',
          reps: 10,
          weightKg: 60,
          loggedAt: start,
        ),
      ];

      final model = ActivityTelemetryBuilder.buildFinalized(
        id: 'str-1',
        sportName: 'Weight Training',
        title: 'Push Session',
        description: '',
        privateNote: '',
        startedAt: start,
        endedAt: start.add(const Duration(minutes: 25)),
        movingTime: const Duration(minutes: 25),
        elapsedTime: const Duration(minutes: 25),
        rawDistanceKm: 1.5, // should be ignored for Strength
        rawElevationGainM: 40,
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
        heartRateSamples: samples,
        trainedMuscles: const ['Chest', 'Shoulders', 'Triceps'],
        strengthSets: sets,
      );

      expect(model.isStrengthActivity, isTrue);
      expect(model.distanceKm, 0);
      expect(model.elevationGainM, 0);
      expect(model.routePoints, isEmpty);
      expect(model.segments, isEmpty);
      expect(model.bestEfforts, isEmpty);
      expect(model.avgHeartRateBpm, 132);
      expect(model.maxHeartRateBpm, 146);
      expect(model.trainedMuscles, ['Chest', 'Shoulders', 'Triceps']);
      expect(model.strengthSets.length, 1);
      expect(model.calories, greaterThan(0));
    });

    test('RecordedActivityModel JSON round-trip preserves Strength fields and handles legacy JSON', () {
      final start = DateTime(2026, 6, 17, 7);
      final original = RecordedActivityModel(
        id: 'str-rt',
        sportName: 'HIIT',
        startedAt: start,
        endedAt: start.add(const Duration(minutes: 20)),
        movingTime: const Duration(minutes: 20),
        elapsedTime: const Duration(minutes: 20),
        distanceKm: 0,
        heartRateSamples: [
          HeartRateSample(timestamp: start, bpm: 150, elapsedSeconds: 30),
        ],
        avgHeartRateBpm: 150,
        maxHeartRateBpm: 168,
        trainedMuscles: const ['Quads', 'Abs'],
        strengthSets: [
          StrengthSetLog(
            id: 'set-1',
            muscleGroup: 'Quads',
            exerciseName: 'Kettlebell Swing',
            reps: 15,
            weightKg: 24,
            loggedAt: start,
          ),
        ],
      );

      final decoded = RecordedActivityModel.fromJson(original.toJson());
      expect(decoded.avgHeartRateBpm, 150);
      expect(decoded.maxHeartRateBpm, 168);
      expect(decoded.trainedMuscles, ['Quads', 'Abs']);
      expect(decoded.heartRateSamples.length, 1);
      expect(decoded.strengthSets.single.exerciseName, 'Kettlebell Swing');

      final legacy = RecordedActivityModel.fromJson({
        'id': 'legacy-1',
        'sportName': 'Run',
        'startedAt': start.toIso8601String(),
        'endedAt': start.toIso8601String(),
      });
      expect(legacy.heartRateSamples, isEmpty);
      expect(legacy.trainedMuscles, isEmpty);
      expect(legacy.strengthSets, isEmpty);
      expect(legacy.avgHeartRateBpm, 0);
    });
  });
}
