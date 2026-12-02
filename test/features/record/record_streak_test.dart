import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_streak_calculator.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';

RecordedActivityModel _makeActivity(
  String id,
  DateTime startedAt, {
  int streakWeeks = 0,
}) {
  return RecordedActivityModel(
    id: id,
    sportName: 'Run',
    title: 'Run $id',
    startedAt: startedAt,
    endedAt: startedAt.add(const Duration(minutes: 25)),
    movingTime: const Duration(minutes: 25),
    elapsedTime: const Duration(minutes: 25),
    distanceKm: 4.0,
    streakWeeks: streakWeeks,
  );
}

void main() {
  group('ActivityStreakCalculator', () {
    test('returns 0 streak for empty activity history', () {
      final summary = ActivityStreakCalculator.compute(
        activities: const [],
        referenceDate: DateTime(2026, 6, 10),
      );

      expect(summary.weeklyStreak, 0);
      expect(summary.dailyStreak, 0);
      expect(summary.activeDaysThisWeek, 0);
      expect(summary.totalActivitiesThisWeek, 0);
      expect(summary.currentWeekDays, List.filled(7, false));
      expect(summary.hasStreak, isFalse);
    });

    test('computes 3-week consecutive streak and resets across gaps', () {
      final ref = DateTime(2026, 6, 17); // Wednesday
      final activities = [
        _makeActivity('w0', DateTime(2026, 6, 16, 7)), // current week
        _makeActivity('w1', DateTime(2026, 6, 9, 7)), // -1 week
        _makeActivity('w2', DateTime(2026, 6, 2, 7)), // -2 weeks
        // gap on week of May 25
        _makeActivity('w4', DateTime(2026, 5, 19, 7)), // -4 weeks
      ];

      final summary = ActivityStreakCalculator.compute(
        activities: activities,
        referenceDate: ref,
      );

      expect(summary.weeklyStreak, 3);
      expect(summary.hasStreak, isTrue);

      final broken = ActivityStreakCalculator.compute(
        activities: [_makeActivity('old', DateTime(2026, 5, 19, 7))],
        referenceDate: ref,
      );
      expect(broken.weeklyStreak, 0);
    });

    test(
      'tracks current weekday flags and carries over profileDailyStreak >= 7',
      () {
        final ref = DateTime(2026, 6, 17); // Wednesday
        final activities = [
          _makeActivity('mon', DateTime(2026, 6, 15, 7)), // Monday
          _makeActivity('wed', DateTime(2026, 6, 17, 7)), // Wednesday
        ];

        final summary = ActivityStreakCalculator.compute(
          activities: activities,
          referenceDate: ref,
          profileWeeklyStreak: 0,
          profileDailyStreak: 9,
        );

        expect(summary.currentWeekDays, [
          true,
          false,
          true,
          false,
          false,
          false,
          false,
        ]);
        expect(summary.activeDaysThisWeek, 2);
        expect(summary.totalActivitiesThisWeek, 2);
        expect(summary.dailyStreak, 9);
        expect(summary.weeklyStreak, greaterThanOrEqualTo(1));
      },
    );

    test('rolls over consecutive streak across Sunday to Monday ISO boundary', () {
      final monday = DateTime(2026, 6, 15, 8); // Monday
      final sunday = DateTime(2026, 6, 14, 18); // Previous Sunday
      final summary = ActivityStreakCalculator.compute(
        activities: [
          _makeActivity('sun', sunday),
          _makeActivity('mon', monday),
        ],
        referenceDate: monday,
      );

      expect(summary.weeklyStreak, 2);
      expect(summary.dailyStreak, 2);
      expect(summary.activeDaysThisWeek, 1);
      expect(summary.currentWeekDays.first, isTrue);
    });

    test('counts multiple activities on the same day as 1 active day', () {
      final ref = DateTime(2026, 6, 17); // Wednesday
      final summary = ActivityStreakCalculator.compute(
        activities: [
          _makeActivity('a1', DateTime(2026, 6, 17, 6)),
          _makeActivity('a2', DateTime(2026, 6, 17, 12)),
          _makeActivity('a3', DateTime(2026, 6, 17, 18)),
        ],
        referenceDate: ref,
      );

      expect(summary.weeklyStreak, 1);
      expect(summary.dailyStreak, 1);
      expect(summary.activeDaysThisWeek, 1);
      expect(summary.totalActivitiesThisWeek, 3);
    });

    test('ignores future-dated activities beyond referenceDate', () {
      final ref = DateTime(2026, 6, 17);
      final summary = ActivityStreakCalculator.compute(
        activities: [
          _makeActivity('future', DateTime(2026, 6, 20, 7)),
        ],
        referenceDate: ref,
      );

      expect(summary.weeklyStreak, 0);
      expect(summary.dailyStreak, 0);
      expect(summary.activeDaysThisWeek, 0);
      expect(summary.totalActivitiesThisWeek, 0);
    });
  });

  group('recordStreakProvider reactivity', () {
    test('updates on saveActivity and resets on deleteActivity', () async {
      final container = ProviderContainer(
        overrides: [
          recordedActivityStoreProvider.overrideWithValue(
            MemoryRecordedActivityStore(),
          ),
          gearStoreProvider.overrideWithValue(MemoryGearStore()),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(recordStreakProvider).weeklyStreak, 0);

      final persisted = await container
          .read(recordedActivitiesProvider.notifier)
          .saveActivity(_makeActivity('live-1', DateTime.now()));

      expect(persisted.streakWeeks, 1);
      expect(container.read(recordStreakProvider).weeklyStreak, 1);
      expect(container.read(recordStreakProvider).dailyStreak, 1);

      await container
          .read(recordedActivitiesProvider.notifier)
          .deleteActivity(persisted.id);

      expect(container.read(recordStreakProvider).weeklyStreak, 0);
      expect(container.read(recordStreakProvider).dailyStreak, 0);
    });
  });
}
