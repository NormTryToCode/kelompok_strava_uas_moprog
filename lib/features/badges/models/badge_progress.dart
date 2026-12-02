import 'package:kelompok_strava_uas_moprog/features/badges/models/badge_definition.dart';

class BadgeProgress {
  final BadgeDefinition badge;
  final double currentValue;
  final double progress;
  final bool isUnlocked;

  const BadgeProgress({
    required this.badge,
    required this.currentValue,
    required this.progress,
    required this.isUnlocked,
  });
}

BadgeProgress evaluateBadge({
  required BadgeDefinition badge,
  required int totalActivities,
  required double totalDistanceKm,
  required int streakDays,
  int? avgPaceSecPerKm,
}) {
  final double current = switch (badge.metricType) {
    BadgeMetricType.activities => totalActivities.toDouble(),
    BadgeMetricType.distanceKm => totalDistanceKm,
    BadgeMetricType.streakDays => streakDays.toDouble(),
  };

  final double ratio = badge.targetValue <= 0
      ? 0.0
      : (current / badge.targetValue).clamp(0.0, 1.0);

  final bool meetsPrimary = current >= badge.targetValue;
  final bool meetsStreak = streakDays >= badge.minStreakDays;
  final bool meetsPace =
      badge.maxPaceSecPerKm == null ||
      (avgPaceSecPerKm != null && avgPaceSecPerKm <= badge.maxPaceSecPerKm!);

  return BadgeProgress(
    badge: badge,
    currentValue: current,
    progress: ratio,
    isUnlocked: meetsPrimary && meetsStreak && meetsPace,
  );
}
