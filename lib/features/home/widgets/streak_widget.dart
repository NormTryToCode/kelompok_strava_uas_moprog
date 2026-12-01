import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/home/widgets/circular_progress_icon_widget.dart';

class StreakWidget extends StatelessWidget {
  final double weeklyProgress;
  final double overallProgress;

  const StreakWidget({
    super.key,
    required this.weeklyProgress,
    required this.overallProgress,
  });

  @override
  Widget build(BuildContext context) {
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
                  progress: weeklyProgress / 7,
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
                  '$weeklyProgress / 7 Days',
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
                  progress: overallProgress / 30,
                  icon: Icons.local_fire_department_rounded,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Overall Streak',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$overallProgress / 30 Days',
                  style: const TextStyle(
                    fontSize: 13,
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

