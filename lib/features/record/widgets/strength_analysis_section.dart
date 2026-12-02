import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_body_map.dart';

/// Displays Heart Rate curve, Zone 1–5 breakdown, active muscle map, and logged sets.
class StrengthAnalysisSection extends StatelessWidget {
  final RecordedActivityModel activity;

  const StrengthAnalysisSection({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final samples = activity.heartRateSamples;
    final muscles = MuscleGroup.fromLabels(activity.trainedMuscles);
    final avgHr = activity.avgHeartRateBpm > 0
        ? activity.avgHeartRateBpm
        : HeartRateEngine.averageBpm(samples);
    final maxHr = activity.maxHeartRateBpm > 0
        ? activity.maxHeartRateBpm
        : HeartRateEngine.maxBpm(samples);
    final minHr = HeartRateEngine.minBpm(samples);
    final zones = HeartRateEngine.zoneBreakdown(samples);

    return Column(
      key: const Key('strength_analysis_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: Styles.cardDecoration(radius: Radii.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Heart Rate Analysis',
                style: TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (samples.length >= 2) ...[
                SizedBox(
                  height: 150,
                  child: _HeartRateCurveChart(samples: samples),
                ),
                const SizedBox(height: 14),
              ] else
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Heart rate curve appears when 2 or more HR samples are recorded.',
                    style: TextStyle(
                      color: Styles.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              Row(
                children: [
                  _StatBox(
                    label: 'Avg HR',
                    value: avgHr > 0 ? '$avgHr bpm' : '-- bpm',
                  ),
                  const SizedBox(width: 8),
                  _StatBox(
                    label: 'Max HR',
                    value: maxHr > 0 ? '$maxHr bpm' : '-- bpm',
                  ),
                  const SizedBox(width: 8),
                  _StatBox(
                    label: 'Min HR',
                    value: minHr > 0 ? '$minHr bpm' : '-- bpm',
                  ),
                  const SizedBox(width: 8),
                  _StatBox(
                    label: 'Calories',
                    value: '${activity.calories} kcal',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: Styles.cardDecoration(radius: Radii.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Heart Rate Zones',
                style: TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              for (final stat in zones) ...[
                _ZoneBarRow(stat: stat),
                if (stat != zones.last) const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: Styles.cardDecoration(radius: Radii.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Trained Muscle Groups',
                style: TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              MuscleBodyMap(
                selectedMuscles: muscles,
                height: 180,
                compact: true,
              ),
              const SizedBox(height: 12),
              if (activity.trainedMuscles.isEmpty)
                const Text(
                  'No specific muscle groups tagged for this session.',
                  style: TextStyle(color: Styles.textSecondary, fontSize: 12.5),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final label in activity.trainedMuscles)
                      Chip(
                        label: Text(
                          label,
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
              if (activity.strengthSets.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Divider(color: Styles.divider),
                const SizedBox(height: 8),
                const Text(
                  'LOGGED SETS',
                  style: TextStyle(
                    color: Styles.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                for (final set in activity.strengthSets)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${set.exerciseName} (${set.muscleGroup})',
                            style: const TextStyle(
                              color: Styles.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${set.reps} reps · ${set.weightKg.toStringAsFixed(0)} kg',
                          style: const TextStyle(
                            color: Styles.primaryLight,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _HeartRateCurveChart extends StatelessWidget {
  final List<HeartRateSample> samples;

  const _HeartRateCurveChart({required this.samples});

  @override
  Widget build(BuildContext context) {
    final bpms = samples.map((s) => s.bpm.toDouble()).toList();
    final minBpm = bpms.reduce(math.min);
    final maxBpm = bpms.reduce(math.max);
    final minY = math.max(40.0, minBpm - 8.0);
    final maxY = math.max(minY + 12.0, maxBpm + 8.0);

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: Styles.divider, strokeWidth: 1),
        ),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 34),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < samples.length; i++)
                FlSpot(
                  samples[i].elapsedSeconds.toDouble(),
                  samples[i].bpm.toDouble(),
                ),
            ],
            isCurved: true,
            color: Styles.danger,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: Styles.danger.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Styles.surfaceElevated,
          borderRadius: BorderRadius.circular(Radii.field),
          border: Border.all(color: Styles.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Styles.textMuted, fontSize: 10.5),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Styles.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoneBarRow extends StatelessWidget {
  final HeartRateZoneStat stat;

  const _ZoneBarRow({required this.stat});

  @override
  Widget build(BuildContext context) {
    final pct = stat.percentage.clamp(0.0, 100.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              stat.zone.label,
              style: const TextStyle(
                color: Styles.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${pct.round()}%',
              style: TextStyle(
                color: stat.zone.color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct / 100.0,
            minHeight: 7,
            backgroundColor: Styles.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(stat.zone.color),
          ),
        ),
      ],
    );
  }
}
