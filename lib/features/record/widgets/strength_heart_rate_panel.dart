import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';

/// Live Strength heart-rate readout, zone indicator, effort toggles, and sparkline.
class StrengthHeartRatePanel extends StatelessWidget {
  final int currentBpm;
  final int avgBpm;
  final int maxBpm;
  final List<HeartRateSample> samples;
  final StrengthEffortLevel effortLevel;
  final bool isRecording;
  final ValueChanged<StrengthEffortLevel> onEffortChanged;
  final ValueChanged<int> onManualBpmAdjusted;

  const StrengthHeartRatePanel({
    super.key,
    required this.currentBpm,
    required this.avgBpm,
    required this.maxBpm,
    required this.samples,
    required this.effortLevel,
    required this.isRecording,
    required this.onEffortChanged,
    required this.onManualBpmAdjusted,
  });

  @override
  Widget build(BuildContext context) {
    final zone = HeartRateEngine.zoneForBpm(currentBpm);
    final recent = samples.length > 30
        ? samples.sublist(samples.length - 30)
        : samples;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Styles.cardDecoration(
        radius: Radii.card,
        highlighted: isRecording,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnimatedScale(
                scale: isRecording && currentBpm.isOdd ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 220),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: zone.color.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.favorite_rounded,
                    color: zone.color,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$currentBpm',
                          key: const Key('strength_current_bpm_text'),
                          style: const TextStyle(
                            color: Styles.textPrimary,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'BPM',
                          style: TextStyle(
                            color: Styles.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: zone.color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(Radii.chip),
                      ),
                      child: Text(
                        zone.label,
                        style: TextStyle(
                          color: zone.color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BpmAdjustButton(
                    key: const Key('hr_bpm_minus'),
                    label: '-5',
                    onTap: () => onManualBpmAdjusted(-5),
                  ),
                  const SizedBox(width: 6),
                  _BpmAdjustButton(
                    key: const Key('hr_bpm_plus'),
                    label: '+5',
                    onTap: () => onManualBpmAdjusted(5),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _MiniHrStat(
                label: 'Avg HR',
                value: avgBpm > 0 ? '$avgBpm bpm' : '-- bpm',
              ),
              const SizedBox(width: 10),
              _MiniHrStat(
                label: 'Max HR',
                value: maxBpm > 0 ? '$maxBpm bpm' : '-- bpm',
              ),
              const SizedBox(width: 10),
              _MiniHrStat(
                label: 'Samples',
                value: '${samples.length}',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final level in StrengthEffortLevel.values) ...[
                Expanded(
                  child: InkWell(
                    key: Key('hr_effort_${level.name}'),
                    borderRadius: BorderRadius.circular(Radii.chip),
                    onTap: () => onEffortChanged(level),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: effortLevel == level
                            ? Styles.primary.withValues(alpha: 0.24)
                            : Styles.surface,
                        borderRadius: BorderRadius.circular(Radii.chip),
                        border: Border.all(
                          color: effortLevel == level
                              ? Styles.primaryLight
                              : Styles.border,
                        ),
                      ),
                      child: Text(
                        level.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: effortLevel == level
                              ? Styles.textPrimary
                              : Styles.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                if (level != StrengthEffortLevel.values.last)
                  const SizedBox(width: 8),
              ],
            ],
          ),
          if (recent.length >= 2) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 68,
              child: _HeartRateSparkline(samples: recent, color: zone.color),
            ),
          ],
        ],
      ),
    );
  }
}

class _BpmAdjustButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _BpmAdjustButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.chip),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Styles.surface,
          borderRadius: BorderRadius.circular(Radii.chip),
          border: Border.all(color: Styles.borderStrong),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Styles.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MiniHrStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniHrStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Styles.surface,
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
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeartRateSparkline extends StatelessWidget {
  final List<HeartRateSample> samples;
  final Color color;

  const _HeartRateSparkline({required this.samples, required this.color});

  @override
  Widget build(BuildContext context) {
    final bpms = samples.map((s) => s.bpm.toDouble()).toList();
    final minBpm = bpms.reduce(math.min);
    final maxBpm = bpms.reduce(math.max);
    final minY = math.max(40.0, minBpm - 6.0);
    final maxY = math.max(minY + 12.0, maxBpm + 6.0);

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < samples.length; i++)
                FlSpot(i.toDouble(), samples[i].bpm.toDouble()),
            ],
            isCurved: true,
            color: color,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );
  }
}
