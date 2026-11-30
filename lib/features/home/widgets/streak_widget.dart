import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

class StreakWidget extends StatefulWidget {
  const StreakWidget({super.key});

  @override
  State<StreakWidget> createState() => _StreakWidgetState();
}

class _StreakWidgetState extends State<StreakWidget> {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Weekly Activity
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
                SizedBox(
                  width: 100,
                  height: 100,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 100,
                        height: 100,
                        child: CircularProgressIndicator(
                          value: 7 / 7,
                          strokeWidth: 9,
                          backgroundColor: Styles.border,
                          valueColor: const AlwaysStoppedAnimation(
                            Styles.primaryLight,
                          ),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 35,
                            color: Styles.primaryLight,
                          ),
                          Text("Umazing"),
                        ],
                      ),
                    ],
                  ),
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
            ],
          ),          ),
                  ),

        const SizedBox(width: 12),

        // Overall Streak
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
                const Icon(
                  Icons.local_fire_department_rounded,
                  size: 60,
                  color: Styles.primaryLight,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Overall Streak',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Styles.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '7 Day Streak',
                  style: TextStyle(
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

