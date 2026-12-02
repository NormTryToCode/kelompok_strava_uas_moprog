import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';

/// Displays Best Efforts, Segments, and Achievements summary plus detailed lists.
class ActivityResultsPage extends StatelessWidget {
  final RecordedActivityModel activity;

  const ActivityResultsPage({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppBar(
        backgroundColor: Styles.canvas,
        foregroundColor: Styles.textPrimary,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Results',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: activity.isStrengthActivity
          ? _buildStrengthResults(activity)
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 12,
                  ),
                  decoration: Styles.cardDecoration(
                    radius: Radii.card,
                    withGlow: true,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ResultSummaryColumn(
                          label: 'Best Efforts',
                          count: activity.bestEfforts.length,
                        ),
                      ),
                      const SizedBox(
                        height: 36,
                        child: VerticalDivider(color: Styles.divider),
                      ),
                      Expanded(
                        child: _ResultSummaryColumn(
                          label: 'Segments',
                          count: activity.segments.length,
                        ),
                      ),
                      const SizedBox(
                        height: 36,
                        child: VerticalDivider(color: Styles.divider),
                      ),
                      Expanded(
                        child: _ResultSummaryColumn(
                          label: 'Achievements',
                          count: activity.achievementsCount,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Segments (${activity.segments.length})',
                  style: const TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final segment in activity.segments) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: Styles.cardDecoration(radius: Radii.field),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.flag_rounded,
                          color: Styles.primaryLight,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                segment.name,
                                style: const TextStyle(
                                  color: Styles.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${segment.distanceKm.toStringAsFixed(2)} km',
                                style: const TextStyle(
                                  color: Styles.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (segment.badge.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Styles.surfaceHighlight,
                              borderRadius: BorderRadius.circular(Radii.chip),
                              border: Border.all(color: Styles.borderStrong),
                            ),
                            child: Text(
                              segment.badge,
                              style: const TextStyle(
                                color: Styles.secondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        Text(
                          formatDurationClock(segment.time),
                          style: const TextStyle(
                            color: Styles.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 16),
                Text(
                  'Best Efforts (${activity.bestEfforts.length})',
                  style: const TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final effort in activity.bestEfforts) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: Styles.cardDecoration(radius: Radii.field),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.emoji_events_outlined,
                          color: Styles.warning,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            effort.distanceLabel,
                            style: const TextStyle(
                              color: Styles.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (effort.achievement.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Styles.surfaceHighlight,
                              borderRadius: BorderRadius.circular(Radii.chip),
                            ),
                            child: Text(
                              effort.achievement,
                              style: const TextStyle(
                                color: Styles.primaryLight,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        Text(
                          formatDurationClock(effort.time),
                          style: const TextStyle(
                            color: Styles.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }

  Widget _buildStrengthResults(RecordedActivityModel activity) {
    final zones = HeartRateEngine.zoneBreakdown(activity.heartRateSamples);
    final totalVolumeKg = activity.strengthSets.fold<double>(
      0,
      (sum, set) => sum + (set.reps * set.weightKg),
    );

    return ListView(
      key: const Key('strength_results_view'),
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          decoration: Styles.cardDecoration(radius: Radii.card, withGlow: true),
          child: Row(
            children: [
              Expanded(
                child: _ResultSummaryColumn(
                  label: 'Muscles',
                  count: activity.trainedMuscles.length,
                ),
              ),
              const SizedBox(
                height: 36,
                child: VerticalDivider(color: Styles.divider),
              ),
              Expanded(
                child: _ResultSummaryColumn(
                  label: 'Sets',
                  count: activity.strengthSets.length,
                ),
              ),
              const SizedBox(
                height: 36,
                child: VerticalDivider(color: Styles.divider),
              ),
              Expanded(
                child: _ResultSummaryColumn(
                  label: 'Max HR',
                  count: activity.maxHeartRateBpm,
                ),
              ),
            ],
          ),
        ),
        if (activity.strengthSets.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: Styles.cardDecoration(
              radius: Radii.field,
              highlighted: true,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Volume',
                  style: TextStyle(
                    color: Styles.textSecondary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${totalVolumeKg.round()} kg',
                  style: const TextStyle(
                    color: Styles.primaryLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        const Text(
          'Heart Rate Zones',
          style: TextStyle(
            color: Styles.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        for (final stat in zones) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: Styles.cardDecoration(radius: Radii.field),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  stat.zone.label,
                  style: const TextStyle(
                    color: Styles.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${stat.percentage.round()}%',
                  style: TextStyle(
                    color: stat.zone.color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        Text(
          'Logged Sets (${activity.strengthSets.length})',
          style: const TextStyle(
            color: Styles.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (activity.strengthSets.isEmpty)
          const Text(
            'No resistance sets logged in this session.',
            style: TextStyle(color: Styles.textSecondary, fontSize: 13),
          )
        else
          for (final set in activity.strengthSets) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: Styles.cardDecoration(radius: Radii.field),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          set.exerciseName,
                          style: const TextStyle(
                            color: Styles.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          set.muscleGroup,
                          style: const TextStyle(
                            color: Styles.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${set.reps} × ${set.weightKg.toStringAsFixed(0)} kg',
                    style: const TextStyle(
                      color: Styles.primaryLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _ResultSummaryColumn extends StatelessWidget {
  final String label;
  final int count;

  const _ResultSummaryColumn({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Styles.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$count',
          style: const TextStyle(
            color: Styles.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
