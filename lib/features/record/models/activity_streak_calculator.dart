import 'dart:math' as math;

import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';

/// Aggregated streak metrics derived from recorded activities and profile state.
class ActivityStreakSummary {
  const ActivityStreakSummary({
    required this.weeklyStreak,
    required this.dailyStreak,
    required this.activeDaysThisWeek,
    required this.totalActivitiesThisWeek,
    required this.currentWeekDays,
    required this.weekStart,
  });

  final int weeklyStreak;
  final int dailyStreak;
  final int activeDaysThisWeek;
  final int totalActivitiesThisWeek;

  /// Seven booleans representing Monday through Sunday of the current week.
  final List<bool> currentWeekDays;

  /// Midnight local date of Monday for the reference week.
  final DateTime weekStart;

  bool get hasStreak => weeklyStreak > 0;
}

/// Computes consecutive weekly and daily streaks from recorded activities.
class ActivityStreakCalculator {
  const ActivityStreakCalculator._();

  static DateTime normalizeDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime mondayOfWeek(DateTime date) {
    final day = normalizeDay(date);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  static ActivityStreakSummary compute({
    required List<RecordedActivityModel> activities,
    DateTime? referenceDate,
    int profileWeeklyStreak = 0,
    int profileDailyStreak = 0,
  }) {
    final today = normalizeDay(referenceDate ?? DateTime.now());
    final weekStart = mondayOfWeek(today);
    final weekEnd = weekStart.add(const Duration(days: 6));

    final activeDays = <DateTime>{};
    final activeWeeks = <DateTime>{};
    var totalActivitiesThisWeek = 0;

    for (final activity in activities) {
      final day = normalizeDay(activity.startedAt);
      if (day.isAfter(today)) continue;

      activeDays.add(day);
      activeWeeks.add(mondayOfWeek(day));

      if (!day.isBefore(weekStart) && !day.isAfter(weekEnd)) {
        totalActivitiesThisWeek += 1;
      }
    }

    final currentWeekDays = List<bool>.generate(
      7,
      (index) => activeDays.contains(weekStart.add(Duration(days: index))),
      growable: false,
    );
    final activeDaysThisWeek =
        currentWeekDays.where((active) => active).length;

    final computedWeeklyStreak = _countConsecutiveWeeks(
      activeWeeks: activeWeeks,
      currentWeekStart: weekStart,
    );
    final computedDailyStreak = _countConsecutiveDays(
      activeDays: activeDays,
      today: today,
    );

    final dailyStreak = math.max(computedDailyStreak, profileDailyStreak);
    final weeklyStreak = math.max(
      computedWeeklyStreak,
      math.max(profileWeeklyStreak, profileDailyStreak ~/ 7),
    );

    return ActivityStreakSummary(
      weeklyStreak: weeklyStreak,
      dailyStreak: dailyStreak,
      activeDaysThisWeek: activeDaysThisWeek,
      totalActivitiesThisWeek: totalActivitiesThisWeek,
      currentWeekDays: currentWeekDays,
      weekStart: weekStart,
    );
  }

  static int _countConsecutiveWeeks({
    required Set<DateTime> activeWeeks,
    required DateTime currentWeekStart,
  }) {
    final lastWeekStart = currentWeekStart.subtract(const Duration(days: 7));
    DateTime? cursor;
    if (activeWeeks.contains(currentWeekStart)) {
      cursor = currentWeekStart;
    } else if (activeWeeks.contains(lastWeekStart)) {
      cursor = lastWeekStart;
    }
    if (cursor == null) return 0;

    var count = 0;
    while (activeWeeks.contains(cursor)) {
      count += 1;
      cursor = cursor!.subtract(const Duration(days: 7));
    }
    return count;
  }

  static int _countConsecutiveDays({
    required Set<DateTime> activeDays,
    required DateTime today,
  }) {
    final yesterday = today.subtract(const Duration(days: 1));
    DateTime? cursor;
    if (activeDays.contains(today)) {
      cursor = today;
    } else if (activeDays.contains(yesterday)) {
      cursor = yesterday;
    }
    if (cursor == null) return 0;

    var count = 0;
    while (activeDays.contains(cursor)) {
      count += 1;
      cursor = cursor!.subtract(const Duration(days: 1));
    }
    return count;
  }
}
