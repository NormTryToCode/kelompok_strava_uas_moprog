import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/streak_detail_sheet.dart';

/// Compact streak status banner shown on the Record tab.
class RecordStreakBanner extends ConsumerWidget {
  const RecordStreakBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(recordStreakProvider);
    final weekLabel = summary.weeklyStreak == 1 ? 'week' : 'weeks';
    final title = summary.hasStreak
        ? '${summary.weeklyStreak} $weekLabel streak'
        : 'Start your weekly streak';
    final subtitle = summary.hasStreak
        ? '${summary.activeDaysThisWeek}/7 active days this week'
        : 'Record an activity this week to light the flame';

    return Container(
      decoration: Styles.cardDecoration(
        radius: Radii.field,
        highlighted: summary.hasStreak,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('record_streak_banner'),
          borderRadius: BorderRadius.circular(Radii.field),
          onTap: () =>
              showActivityStreakSheet(context: context, summary: summary),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color:
                        (summary.hasStreak
                                ? Styles.warning
                                : Styles.surfaceElevated)
                            .withValues(alpha: summary.hasStreak ? 0.16 : 1.0),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    color: summary.hasStreak
                        ? Styles.warning
                        : Styles.textMuted,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Styles.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Styles.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
