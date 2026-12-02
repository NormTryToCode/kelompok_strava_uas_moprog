import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_list_page.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/utils/activity_format.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/record_sport_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';

/// Displays recent recorded GPS & Strength activities on the Record tab.
class RecordedHistorySection extends ConsumerStatefulWidget {
  const RecordedHistorySection({super.key});

  @override
  ConsumerState<RecordedHistorySection> createState() =>
      _RecordedHistorySectionState();
}

class _RecordedHistorySectionState
    extends ConsumerState<RecordedHistorySection> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      if (ref.read(recordedActivitiesProvider).isEmpty) {
        ref.read(recordedActivitiesProvider.notifier).load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activities = ref.watch(recordedActivitiesProvider);
    if (activities.isEmpty) {
      return const SizedBox.shrink();
    }

    final recent = activities.take(3).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'RECENT RECORDED',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: Styles.primaryLight,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ActivityListPage(),
                ),
              ),
              child: const Text(
                'View All >',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Styles.primaryLight,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final activity in recent) ...[
          _RecordedHistoryCard(
            activity: activity,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ActivityReviewPage(
                  activityId: activity.id,
                  initialActivity: activity,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _RecordedHistoryCard extends StatelessWidget {
  final RecordedActivityModel activity;
  final VoidCallback onTap;

  const _RecordedHistoryCard({
    required this.activity,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sport = RecordSportCatalog.byName(activity.sportName);

    return Material(
      key: Key('recorded_history_card_${activity.id}'),
      color: Styles.surface,
      borderRadius: BorderRadius.circular(Radii.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Styles.borderStrong),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Styles.surfaceHighlight,
                  borderRadius: BorderRadius.circular(Radii.chip),
                ),
                child: Icon(
                  sport.icon,
                  color: Styles.primaryLight,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.effectiveTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${activity.sportName} • ${formatDate(activity.startedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Styles.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: activity.isStrengthActivity
                          ? [
                              _MetricChip(
                                label:
                                    '${activity.trainedMuscles.length} muscles',
                              ),
                              _MetricChip(
                                label: formatDuration(activity.movingTime),
                              ),
                              if (activity.avgHeartRateBpm > 0)
                                _MetricChip(
                                  label: '${activity.avgHeartRateBpm} bpm',
                                ),
                            ]
                          : [
                              _MetricChip(
                                label:
                                    '${activity.distanceKm.toStringAsFixed(2)} km',
                              ),
                              _MetricChip(
                                label: formatDuration(activity.movingTime),
                              ),
                              if (activity.avgHeartRateBpm > 0)
                                _MetricChip(
                                  label: '${activity.avgHeartRateBpm} bpm',
                                ),
                            ],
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
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;

  const _MetricChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Styles.fieldFill,
        borderRadius: BorderRadius.circular(Radii.chip),
        border: Border.all(color: Styles.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Styles.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
