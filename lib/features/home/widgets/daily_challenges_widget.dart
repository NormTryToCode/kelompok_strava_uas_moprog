import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/home/daily_challenge_page.dart';
import 'package:kelompok_strava_uas_moprog/features/home/data/daily_challenge_target_data.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

class DailyChallengeWidget extends ConsumerWidget {
  const DailyChallengeWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenge = getTodayDailyChallenge();
    final recorded = ref.watch(recordedActivitiesProvider);
    final rawProgressKm = challenge.computeTodayProgressKm(recorded);
    final currentKm = rawProgressKm.clamp(0.0, challenge.targetDistanceKm);
    final progress = (currentKm / challenge.targetDistanceKm).clamp(0.0, 1.0);
    final isCompleted = rawProgressKm >= challenge.targetDistanceKm;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Styles.cardDecoration(withGlow: true),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: isCompleted
                ? Styles.success.withValues(alpha: 0.18)
                : Styles.primaryDark,
            child: PhosphorIcon(
              isCompleted
                  ? PhosphorIconsRegular.trophy
                  : PhosphorIconsRegular.sneakerMove,
              size: 28,
              color: isCompleted ? Styles.success : Colors.white,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'DAILY CHALLENGE',
                  style: TextStyle(
                    color: isCompleted ? Styles.success : Styles.primaryLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  challenge.title,
                  style: const TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${currentKm.toStringAsFixed(1)} / ${challenge.targetDistanceKm.toStringAsFixed(1)} km',
                  style: const TextStyle(
                    color: Styles.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: Styles.surfaceHighlight,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isCompleted ? Styles.success : Styles.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DailyChallengePage(challenge: challenge),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isCompleted ? Styles.success : Styles.primary,
              foregroundColor: Styles.textPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            ),
            child: Text(
              isCompleted ? 'Done' : 'Start',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
