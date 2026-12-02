import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_streak_calculator.dart';

/// Displays a bottom sheet summarizing the athlete's weekly & daily streak.
Future<void> showActivityStreakSheet({
  required BuildContext context,
  required ActivityStreakSummary summary,
  int? activityStreakWeeks,
}) {
  final displayWeeks = math.max(summary.weeklyStreak, activityStreakWeeks ?? 0);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Styles.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (sheetContext) {
      return _StreakDetailSheetBody(
        summary: summary,
        displayWeeks: displayWeeks,
      );
    },
  );
}

class _StreakDetailSheetBody extends StatelessWidget {
  const _StreakDetailSheetBody({
    required this.summary,
    required this.displayWeeks,
  });

  final ActivityStreakSummary summary;
  final int displayWeeks;

  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final weekLabel = displayWeeks == 1 ? 'week' : 'weeks';
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Styles.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Styles.warning.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.local_fire_department_rounded,
                    color: Styles.warning,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$displayWeeks $weekLabel streak',
                        style: const TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Record at least one activity each week to keep your streak alive.',
                        style: TextStyle(
                          color: Styles.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: Styles.cardDecoration(radius: Radii.field),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'THIS WEEK (MON – SUN)',
                    style: TextStyle(
                      color: Styles.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (index) {
                      final active = summary.currentWeekDays[index];
                      return Column(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: active
                                  ? Styles.warning
                                  : Styles.surfaceElevated,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active ? Styles.warning : Styles.border,
                              ),
                            ),
                            child: Icon(
                              active
                                  ? Icons.check_rounded
                                  : Icons.remove_rounded,
                              size: 18,
                              color: active
                                  ? Styles.textPrimary
                                  : Styles.textMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _dayLabels[index],
                            style: TextStyle(
                              color: active
                                  ? Styles.textPrimary
                                  : Styles.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StreakMetricTile(
                    label: 'Daily streak',
                    value: '${summary.dailyStreak} d',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StreakMetricTile(
                    label: 'Active days',
                    value: '${summary.activeDaysThisWeek} / 7',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StreakMetricTile(
                    label: 'This week',
                    value: '${summary.totalActivitiesThisWeek} act',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakMetricTile extends StatelessWidget {
  const _StreakMetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: Styles.cardDecoration(radius: Radii.field),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Styles.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Styles.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
