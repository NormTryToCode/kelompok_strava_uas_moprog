import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';

/// Live Strength heart-rate readout with honest provenance, Measure Pulse CTA, and sparkline.
class StrengthHeartRatePanel extends StatelessWidget {
  final int currentBpm;
  final int avgBpm;
  final int maxBpm;
  final List<HeartRateSample> samples;
  final HeartRateSource source;
  final bool isRecording;
  final VoidCallback onMeasurePulse;
  final ValueChanged<int> onManualBpmAdjusted;
  final String? connectedSensorName;
  final VoidCallback? onConnectBleSensor;

  const StrengthHeartRatePanel({
    super.key,
    required this.currentBpm,
    required this.avgBpm,
    required this.maxBpm,
    required this.samples,
    required this.source,
    required this.isRecording,
    required this.onMeasurePulse,
    required this.onManualBpmAdjusted,
    this.connectedSensorName,
    this.onConnectBleSensor,
  });

  @override
  Widget build(BuildContext context) {
    final hasReading = currentBpm > 0;
    final zone = hasReading ? HeartRateEngine.zoneForBpm(currentBpm) : null;
    final badgeColor = zone?.color ?? Styles.textMuted;
    final recent = samples.length > 30
        ? samples.sublist(samples.length - 30)
        : samples;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Styles.cardDecoration(
        radius: Radii.card,
        highlighted: isRecording && hasReading,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnimatedScale(
                scale: hasReading && isRecording && currentBpm.isOdd ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 220),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.favorite_rounded,
                    color: badgeColor,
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
                          hasReading ? '$currentBpm' : '--',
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
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(Radii.chip),
                          ),
                          child: Text(
                            zone?.label ?? 'Tap Measure Pulse to read real BPM',
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Styles.surface,
                            borderRadius: BorderRadius.circular(Radii.chip),
                            border: Border.all(color: Styles.border),
                          ),
                          child: Text(
                            source.label,
                            key: const Key('hr_source_label'),
                            style: const TextStyle(
                              color: Styles.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Manual',
                    style: TextStyle(color: Styles.textMuted, fontSize: 10),
                  ),
                  const SizedBox(height: 4),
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
                label: 'Readings',
                value: '${samples.length}',
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            key: const Key('measure_pulse_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Styles.primary,
              foregroundColor: Styles.textPrimary,
              minimumSize: const Size.fromHeight(42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.button),
              ),
            ),
            onPressed: onMeasurePulse,
            icon: const Icon(Icons.favorite_border_rounded, size: 18),
            label: const Text(
              'Measure Pulse (Camera / Tap)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (onConnectBleSensor != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('connect_ble_hr_button'),
              style: OutlinedButton.styleFrom(
                foregroundColor: connectedSensorName != null
                    ? Styles.success
                    : Styles.primaryLight,
                side: BorderSide(
                  color: connectedSensorName != null
                      ? Styles.success
                      : Styles.borderStrong,
                ),
                minimumSize: const Size.fromHeight(38),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.button),
                ),
              ),
              onPressed: onConnectBleSensor,
              icon: Icon(
                connectedSensorName != null
                    ? Icons.bluetooth_connected_rounded
                    : Icons.bluetooth_searching_rounded,
                size: 16,
              ),
              label: Text(
                connectedSensorName != null
                    ? 'BLE Connected: $connectedSensorName (Disconnect)'
                    : 'Connect BLE HR Strap / Watch',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          if (recent.length >= 2) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 68,
              child: _HeartRateSparkline(samples: recent, color: badgeColor),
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
