import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';

/// Displays Best Efforts, Segments, and Achievements summary plus detailed lists.
class ActivityResultsPage extends StatelessWidget {
  final RecordedActivityModel activity;

  const ActivityResultsPage({
    super.key,
    required this.activity,
  });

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
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            decoration: Styles.cardDecoration(radius: Radii.card, withGlow: true),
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
}

class _ResultSummaryColumn extends StatelessWidget {
  final String label;
  final int count;

  const _ResultSummaryColumn({
    required this.label,
    required this.count,
  });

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
