import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_list_page.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/manual_activity_page.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/models/manual_activity.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/utils/activity_format.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_provider.dart';

class AktivitasTab extends ConsumerStatefulWidget {
  final int activityCount;
  final VoidCallback onAddFirstActivity;

  const AktivitasTab({
    super.key,
    required this.activityCount,
    required this.onAddFirstActivity,
  });

  @override
  ConsumerState<AktivitasTab> createState() => _AktivitasTabState();
}

class _AktivitasTabState extends ConsumerState<AktivitasTab> {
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

  IconData _iconForType(ActivityType type) {
    switch (type) {
      case ActivityType.run:
        return Icons.directions_run_rounded;
      case ActivityType.ride:
        return Icons.directions_bike_rounded;
      case ActivityType.walk:
        return Icons.directions_walk_rounded;
      case ActivityType.swim:
        return Icons.pool_rounded;
      case ActivityType.hike:
        return Icons.terrain_rounded;
      case ActivityType.workout:
        return Icons.fitness_center_rounded;
    }
  }

  ManualActivity _toTimelineItem(RecordedActivityModel r) {
    final type = ActivityType.values.firstWhere(
      (t) => t.label.toLowerCase() == r.sportName.toLowerCase(),
      orElse: () => ActivityType.workout,
    );
    return ManualActivity(
      id: r.id,
      title: r.effectiveTitle,
      type: type,
      date: r.startedAt,
      duration: r.movingTime,
      distanceKm: r.distanceKm,
      notes: r.description,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<ManualActivity> manualItems = ref.watch(activityProvider).items;
    final List<RecordedActivityModel> recordedItems = ref.watch(
      recordedActivitiesProvider,
    );
    final recordedById = {for (final r in recordedItems) r.id: r};
    final existingIds = {for (final m in manualItems) m.id};
    final List<ManualActivity> loggedActivities = [
      ...manualItems,
      for (final r in recordedItems)
        if (!existingIds.contains(r.id)) _toTimelineItem(r),
    ]..sort((a, b) => b.date.compareTo(a.date));

    final int activityCount = widget.activityCount;
    final int totalKm = activityCount * 3;
    final int totalMins = activityCount * 20;
    final int estCalories = activityCount * 215;
    final unit = ref.watch(settingsProvider).unit;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: Styles.cardDecoration(
              radius: Radii.card,
              highlighted: true,
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        gradient: Styles.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: Styles.glow(intensity: 0.28, blur: 12),
                      ),
                      child: const Icon(
                        Icons.add_task_rounded,
                        color: Styles.canvas,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Log a Training Session',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Styles.textPrimary,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Sync workouts to Firestore and unlock Trophy Vault crests.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: Styles.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Styles.primary,
                          foregroundColor: Styles.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.chip),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ManualActivityPage(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_calendar_rounded, size: 17),
                        label: const Text(
                          'Log Activity',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Styles.canvas.withValues(alpha: 0.5),
                        foregroundColor: Styles.primaryLight,
                        side: const BorderSide(color: Styles.primary),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.chip),
                        ),
                      ),
                      onPressed: widget.onAddFirstActivity,
                      icon: const Icon(Icons.bolt_rounded, size: 17),
                      label: const Text(
                        '+ Quick',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'RECENT TIMELINE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: Styles.primaryLight,
                ),
              ),
              if (loggedActivities.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ActivityListPage(),
                      ),
                    );
                  },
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
          if (loggedActivities.isEmpty && activityCount == 0)
            Container(
              width: double.infinity,
              decoration: Styles.cardDecoration(radius: Radii.card),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: const Column(
                children: [
                  Icon(
                    Icons.directions_run_rounded,
                    size: 38,
                    color: Styles.textSecondary,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No sessions logged yet',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: Styles.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tap "Log Activity" or "+ Quick" above to start building your training streak.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Styles.textSecondary),
                  ),
                ],
              ),
            )
          else ...[
            ...loggedActivities.take(5).map((activity) {
              final pace = activity.pacePerKm;
              final recorded = recordedById[activity.id];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: Styles.surface,
                  borderRadius: BorderRadius.circular(Radii.card),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Radii.card),
                    onTap: () {
                      if (recorded != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ActivityReviewPage(
                              activityId: recorded.id,
                              initialActivity: recorded,
                            ),
                          ),
                        );
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ManualActivityPage(existing: activity),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Radii.card),
                        border: Border.all(color: Styles.borderStrong),
                      ),
                      padding: const EdgeInsets.all(15.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Styles.surfaceHighlight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _iconForType(activity.type),
                                  color: Styles.primaryLight,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            activity.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                              color: Styles.textPrimary,
                                            ),
                                          ),
                                        ),
                                        if (recorded != null) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Styles.primary.withValues(
                                                alpha: 0.18,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    Radii.chip,
                                                  ),
                                            ),
                                            child: const Text(
                                              'Recorded',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: Styles.primaryLight,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${activity.type.label}  •  ${formatDate(activity.date)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Styles.textSecondary,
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
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 9,
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Styles.canvas.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(Radii.field),
                              border: Border.all(color: Styles.border),
                            ),
                            child: Row(
                              children: [
                                _SessionStat(
                                  label: 'Distance',
                                  value: formatDistanceWithUnit(
                                    activity.distanceKm,
                                    unit,
                                  ),
                                ),
                                _SessionStat(
                                  label: 'Duration',
                                  value: formatDuration(activity.duration),
                                ),
                                if (pace != null)
                                  _SessionStat(
                                    label: 'Avg Pace',
                                    value: formatPace(pace),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            if (activityCount > 0)
              Container(
                decoration: Styles.cardDecoration(
                  radius: Radii.card,
                  withGlow: true,
                ),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Styles.success.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.directions_run_rounded,
                            color: Styles.success,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Quick Tempo Runs',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Styles.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$activityCount completed ${activityCount == 1 ? 'session' : 'sessions'}  •  Synced',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Styles.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.verified_rounded,
                          color: Styles.success,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Styles.canvas.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(Radii.field),
                        border: Border.all(color: Styles.border),
                      ),
                      child: Row(
                        children: [
                          _SessionStat(
                            label: 'Distance',
                            value: formatDistanceWithUnit(
                              totalKm.toDouble(),
                              unit,
                            ),
                          ),
                          _SessionStat(
                            label: 'Duration',
                            value: '${totalMins}m',
                          ),
                          _SessionStat(
                            label: 'Est. Burn',
                            value: '$estCalories kcal',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _SessionStat extends StatelessWidget {
  final String label;
  final String value;

  const _SessionStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: Styles.textSecondary),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Styles.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
