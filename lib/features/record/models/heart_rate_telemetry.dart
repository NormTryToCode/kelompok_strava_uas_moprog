import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

/// Heart-rate intensity zones mapped to semantic design tokens.
enum HeartRateZone {
  warmup(1, 'Zone 1 · Warm-up', 'Z1'),
  fatBurn(2, 'Zone 2 · Fat Burn', 'Z2'),
  aerobic(3, 'Zone 3 · Aerobic', 'Z3'),
  anaerobic(4, 'Zone 4 · Anaerobic', 'Z4'),
  peak(5, 'Zone 5 · Peak', 'Z5');

  const HeartRateZone(this.zoneNumber, this.label, this.shortLabel);

  final int zoneNumber;
  final String label;
  final String shortLabel;

  Color get color => switch (this) {
    HeartRateZone.warmup => Styles.textSecondary,
    HeartRateZone.fatBurn => Styles.success,
    HeartRateZone.aerobic => Styles.primaryLight,
    HeartRateZone.anaerobic => Styles.warning,
    HeartRateZone.peak => Styles.danger,
  };
}

/// Athlete-selected effort state driving realistic Strength BPM progression.
enum StrengthEffortLevel {
  resting('Rest'),
  activeSet('Active Set'),
  highIntensity('Max Effort');

  const StrengthEffortLevel(this.label);
  final String label;
}

/// Single timestamped heart-rate sample recorded during an activity.
class HeartRateSample {
  final DateTime timestamp;
  final int bpm;
  final int elapsedSeconds;

  const HeartRateSample({
    required this.timestamp,
    required this.bpm,
    required this.elapsedSeconds,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'bpm': bpm,
    'elapsedSeconds': elapsedSeconds,
  };

  factory HeartRateSample.fromJson(Map<String, dynamic> json) {
    return HeartRateSample(
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      bpm: (json['bpm'] as num?)?.toInt() ?? 0,
      elapsedSeconds: (json['elapsedSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Distribution summary of time spent in a single [HeartRateZone].
class HeartRateZoneStat {
  final HeartRateZone zone;
  final int sampleCount;
  final double percentage;

  const HeartRateZoneStat({
    required this.zone,
    required this.sampleCount,
    required this.percentage,
  });
}

/// Heart-rate zone classification, live BPM simulation, and calorie math.
class HeartRateEngine {
  const HeartRateEngine._();

  static const int defaultRestingBpm = 68;
  static const int defaultMaxBpm = 190;

  static HeartRateZone zoneForBpm(int bpm, {int maxHr = defaultMaxBpm}) {
    final safeMax = math.max(120, maxHr);
    final ratio = bpm / safeMax;
    if (ratio < 0.60) return HeartRateZone.warmup;
    if (ratio < 0.70) return HeartRateZone.fatBurn;
    if (ratio < 0.80) return HeartRateZone.aerobic;
    if (ratio < 0.90) return HeartRateZone.anaerobic;
    return HeartRateZone.peak;
  }

  static int nextSimulatedBpm({
    required int currentBpm,
    required StrengthEffortLevel effort,
    required int elapsedSeconds,
    required int activeMuscleCount,
    int maxHr = defaultMaxBpm,
  }) {
    final target = switch (effort) {
      StrengthEffortLevel.resting => 74,
      StrengthEffortLevel.activeSet => 126 + math.min(activeMuscleCount, 5) * 4,
      StrengthEffortLevel.highIntensity =>
        152 + math.min(activeMuscleCount, 4) * 4,
    };

    final delta = target - currentBpm;
    final step = delta.abs() <= 2
        ? delta
        : (delta > 0 ? math.min(delta, 4) : math.max(delta, -3));
    final oscillation = (math.sin(elapsedSeconds * 0.7) * 2).round();
    return (currentBpm + step + oscillation).clamp(55, maxHr);
  }

  static int averageBpm(List<HeartRateSample> samples) {
    if (samples.isEmpty) return 0;
    final sum = samples.fold<int>(0, (acc, s) => acc + s.bpm);
    return (sum / samples.length).round();
  }

  static int maxBpm(List<HeartRateSample> samples) {
    if (samples.isEmpty) return 0;
    return samples.map((s) => s.bpm).reduce(math.max);
  }

  static int minBpm(List<HeartRateSample> samples) {
    if (samples.isEmpty) return 0;
    return samples.map((s) => s.bpm).reduce(math.min);
  }

  static List<HeartRateZoneStat> zoneBreakdown(
    List<HeartRateSample> samples, {
    int maxHr = defaultMaxBpm,
  }) {
    final counts = <HeartRateZone, int>{
      for (final z in HeartRateZone.values) z: 0,
    };
    for (final sample in samples) {
      final zone = zoneForBpm(sample.bpm, maxHr: maxHr);
      counts[zone] = (counts[zone] ?? 0) + 1;
    }

    final total = samples.length;
    return [
      for (final zone in HeartRateZone.values)
        HeartRateZoneStat(
          zone: zone,
          sampleCount: counts[zone] ?? 0,
          percentage: total == 0 ? 0.0 : ((counts[zone] ?? 0) / total) * 100.0,
        ),
    ];
  }

  static int estimateStrengthCalories({
    required int avgBpm,
    required Duration duration,
    double weightKg = 70.0,
  }) {
    if (duration.inSeconds <= 0 || avgBpm <= 0) return 0;
    final mins = duration.inSeconds / 60.0;
    final kcalPerMin =
        ((-55.0969 + (0.6309 * avgBpm) + (0.1988 * weightKg) + (0.2017 * 28)) /
                4.184)
            .clamp(2.0, 18.0);
    return math.max(1, (kcalPerMin * mins).round());
  }
}
