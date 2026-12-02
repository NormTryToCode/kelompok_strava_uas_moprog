import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/home/widgets/circular_progress_icon_widget.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/edit_profile/providers/athlete_profile_provider.dart';

class StreakWidget extends ConsumerWidget {
  final num? weeklyProgress;
  final num? overallProgress;

  const StreakWidget({super.key, this.weeklyProgress, this.overallProgress});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(athleteProfileProvider);

    final int resolvedWeekly =
        (weeklyProgress?.round() ?? profile.effectiveWeeklyStreak()).clamp(
          0,
          7,
        );

    final int resolvedOverall = math.max(
      0,
      overallProgress?.round() ?? profile.effectiveStreak(),
    );

    String tier;
    int nextMilestone;

    if (resolvedOverall <= 30) {
      tier = 'BEGINNER';
      nextMilestone = 30;
    } else if (resolvedOverall <= 60) {
      tier = 'DEDICATED';
      nextMilestone = 60;
    } else if (resolvedOverall <= 100) {
      tier = 'ELITE';
      nextMilestone = 100;
    } else if (resolvedOverall <= 180) {
      tier = 'CHAMPION';
      nextMilestone = 180;
    } else {
      tier = 'LEGENDARY';
      nextMilestone = 180;
    }

    final bool isLegendary = resolvedOverall > 180;

    final double overallRingProgress = isLegendary
        ? 1.0
        : (resolvedOverall / nextMilestone).clamp(0.0, 1.0);

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 200,
            decoration: Styles.cardDecoration(
              withGlow: true,
              borderColor: Styles.borderStrong,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIconWidget(
                  progress: (resolvedWeekly / 7).clamp(0.0, 1.0),
                  icon: Icons.local_fire_department_rounded,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Weekly Streak',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$resolvedWeekly / 7 Days',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Styles.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 200,
            decoration: Styles.cardDecoration(
              withGlow: true,
              borderColor: Styles.borderStrong,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIconWidget(
                  progress: overallRingProgress,
                  icon: Icons.local_fire_department_rounded,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Overall Streak',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  tier,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: Styles.warning,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isLegendary
                      ? '$resolvedOverall Days • MAX TIER'
                      : '$resolvedOverall / $nextMilestone Days',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Styles.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
