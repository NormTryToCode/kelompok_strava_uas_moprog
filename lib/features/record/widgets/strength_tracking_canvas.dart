import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/record_sport_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_body_map.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/strength_heart_rate_panel.dart';

/// Main Strength & Heart Rate tracking canvas replacing GPS maps in RecordTrackPage.
class StrengthTrackingCanvas extends StatelessWidget {
  final RecordSportItem sport;
  final int currentBpm;
  final int avgBpm;
  final int maxBpm;
  final List<HeartRateSample> samples;
  final HeartRateSource heartRateSource;
  final bool isRecording;
  final Set<MuscleGroup> selectedMuscles;
  final List<StrengthSetLog> loggedSets;
  final double bottomReservedHeight;
  final VoidCallback onMeasurePulse;
  final ValueChanged<int> onManualBpmAdjusted;
  final ValueChanged<MuscleGroup> onToggleMuscle;
  final VoidCallback onOpenMuscleSelector;
  final String? connectedSensorName;
  final VoidCallback? onConnectBleSensor;

  const StrengthTrackingCanvas({
    super.key,
    required this.sport,
    required this.currentBpm,
    required this.avgBpm,
    required this.maxBpm,
    required this.samples,
    required this.heartRateSource,
    required this.isRecording,
    required this.selectedMuscles,
    required this.loggedSets,
    required this.bottomReservedHeight,
    required this.onMeasurePulse,
    required this.onManualBpmAdjusted,
    required this.onToggleMuscle,
    required this.onOpenMuscleSelector,
    this.connectedSensorName,
    this.onConnectBleSensor,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: BoxDecoration(
        gradient: Styles.surfaceGradient(
          start: Styles.canvas,
          end: Styles.surfaceElevated,
          begin: Alignment.topCenter,
          endAlignment: Alignment.bottomCenter,
        ),
      ),
      child: ListView(
        key: const Key('strength_tracking_canvas'),
        padding: EdgeInsets.fromLTRB(
          16,
          topInset + 64,
          16,
          bottomReservedHeight + 20,
        ),
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Styles.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(Radii.chip),
                  border: Border.all(color: Styles.borderStrong),
                ),
                child: Icon(sport.icon, color: Styles.primaryLight, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sport.name,
                      style: const TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'Strength & Heart Rate Mode',
                      style: TextStyle(
                        color: Styles.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          StrengthHeartRatePanel(
            currentBpm: currentBpm,
            avgBpm: avgBpm,
            maxBpm: maxBpm,
            samples: samples,
            source: heartRateSource,
            isRecording: isRecording,
            onMeasurePulse: onMeasurePulse,
            onManualBpmAdjusted: onManualBpmAdjusted,
            connectedSensorName: connectedSensorName,
            onConnectBleSensor: onConnectBleSensor,
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Active Muscle Groups',
                style: TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextButton.icon(
                key: const Key('open_muscle_selector_button'),
                onPressed: onOpenMuscleSelector,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: Styles.primaryLight,
                ),
                label: const Text(
                  'Edit / Log Set',
                  style: TextStyle(
                    color: Styles.primaryLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          MuscleBodyMap(
            selectedMuscles: selectedMuscles,
            onToggleMuscle: onToggleMuscle,
            height: 210,
          ),
          const SizedBox(height: 10),
          if (selectedMuscles.isEmpty)
            const Text(
              'Tap body regions or Muscles to select trained areas.',
              style: TextStyle(color: Styles.textSecondary, fontSize: 12.5),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final muscle in selectedMuscles)
                  Chip(
                    label: Text(
                      muscle.label,
                      style: const TextStyle(
                        color: Styles.secondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: Styles.surfaceHighlight,
                    side: const BorderSide(color: Styles.borderStrong),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          if (loggedSets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: Styles.cardDecoration(radius: Radii.field),
              child: Text(
                '${loggedSets.length} set${loggedSets.length == 1 ? '' : 's'} logged · Last: ${loggedSets.last.exerciseName} ${loggedSets.last.reps}×${loggedSets.last.weightKg.toStringAsFixed(0)}kg',
                style: const TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
