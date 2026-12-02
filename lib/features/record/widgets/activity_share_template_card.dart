import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_body_map.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/share_route_mini_painter.dart';

/// Exportable visual activity share template wrapped in a [RepaintBoundary].
class ActivityShareTemplateCard extends StatelessWidget {
  final RecordedActivityModel activity;
  final ActivityShareTemplateType templateType;
  final ActivityShareOptions options;
  final GlobalKey? repaintBoundaryKey;

  const ActivityShareTemplateCard({
    super.key,
    required this.activity,
    required this.templateType,
    this.options = const ActivityShareOptions(),
    this.repaintBoundaryKey,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = switch (templateType) {
      ActivityShareTemplateType.neonGlow => Styles.surfaceGradient(
        start: Styles.surface,
        end: Styles.surfaceHighlight,
      ),
      ActivityShareTemplateType.stickerMinimal => Styles.linearGradient(
        colors: const [Styles.fieldFill, Styles.surfaceElevated],
      ),
      ActivityShareTemplateType.featuredBanner => Styles.linearGradient(
        colors: const [Styles.primaryDark, Styles.surface],
      ),
      ActivityShareTemplateType.obsidianCard => Styles.surfaceGradient(
        start: Styles.canvas,
        end: Styles.surfaceElevated,
      ),
    };

    final variantName = templateType.labelFor(activity.isStrengthActivity);

    return RepaintBoundary(
      key: repaintBoundaryKey,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(
            color: templateType == ActivityShareTemplateType.neonGlow
                ? Styles.borderGlow
                : Styles.borderStrong,
          ),
          boxShadow: Styles.ambientGlow(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'STRIDE',
                  style: TextStyle(
                    color: Styles.primaryLight,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Styles.canvas.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(Radii.chip),
                      border: Border.all(color: Styles.borderStrong),
                    ),
                    child: Text(
                      variantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Styles.secondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (options.showVisual) ...[
              const SizedBox(height: 10),
              Expanded(
                child: activity.isStrengthActivity
                    ? MuscleBodyMap(
                        selectedMuscles: MuscleGroup.fromLabels(
                          activity.trainedMuscles,
                        ),
                        height: double.infinity,
                        compact: true,
                      )
                    : ShareRouteMiniMap(
                        routePoints: activity.routePoints,
                        height: double.infinity,
                      ),
              ),
              const SizedBox(height: 10),
            ] else
              const Spacer(),
            Text(
              activity.sportName.toUpperCase(),
              style: const TextStyle(
                color: Styles.primaryLight,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              activity.effectiveTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Styles.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (activity.isStrengthActivity) ...[
              Row(
                children: [
                  Expanded(
                    child: _TemplateStat(
                      label: 'Avg HR',
                      value: activity.avgHeartRateBpm > 0
                          ? '${activity.avgHeartRateBpm} bpm'
                          : '-- bpm',
                    ),
                  ),
                  Expanded(
                    child: _TemplateStat(
                      label: 'Max HR',
                      value: activity.maxHeartRateBpm > 0
                          ? '${activity.maxHeartRateBpm} bpm'
                          : '-- bpm',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _TemplateStat(
                      label: 'Calories',
                      value: '${activity.calories} kcal',
                    ),
                  ),
                  Expanded(
                    child: _TemplateStat(
                      label: 'Time',
                      value: formatDurationClock(activity.movingTime),
                    ),
                  ),
                ],
              ),
              if (activity.trainedMuscles.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final muscle in activity.trainedMuscles.take(4))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Styles.surfaceHighlight,
                          borderRadius: BorderRadius.circular(Radii.chip),
                          border: Border.all(color: Styles.borderStrong),
                        ),
                        child: Text(
                          muscle,
                          style: const TextStyle(
                            color: Styles.secondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (activity.trainedMuscles.length > 4)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Styles.surfaceElevated,
                          borderRadius: BorderRadius.circular(Radii.chip),
                          border: Border.all(color: Styles.border),
                        ),
                        child: Text(
                          '+${activity.trainedMuscles.length - 4}',
                          style: const TextStyle(
                            color: Styles.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: _TemplateStat(
                      label: 'Distance',
                      value: '${activity.distanceKm.toStringAsFixed(2)} km',
                    ),
                  ),
                  Expanded(
                    child: _TemplateStat(
                      label: 'Time moved',
                      value: '${activity.movingTime.inSeconds} s',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _TemplateStat(
                      label: 'Elv gain',
                      value: '${activity.elevationGainM.round()} m',
                    ),
                  ),
                  Expanded(
                    child: _TemplateStat(
                      label: 'Time',
                      value: formatDurationClock(activity.elapsedTime),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TemplateStat extends StatelessWidget {
  final String label;
  final String value;

  const _TemplateStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Styles.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: Styles.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
