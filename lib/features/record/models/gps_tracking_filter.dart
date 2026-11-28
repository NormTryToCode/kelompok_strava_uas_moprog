import 'dart:math' as math;

/// Pure GPS fix filtering, speed smoothing, and telemetry estimation utilities.
class GpsTrackingFilter {
  GpsTrackingFilter._();

  static const double maxAcceptableAccuracyMeters = 25.0;
  static const double minMoveNoiseMeters = 2.0;
  static const double elevationHysteresisMeters = 3.0;

  /// Accepts fixes with accuracy <= 25 m (or <= 0 when platform omits accuracy).
  static bool isAcceptableFix({required double accuracyMeters}) {
    return accuracyMeters <= 0 ||
        accuracyMeters <= maxAcceptableAccuracyMeters;
  }

  /// Rejects impossible GPS teleports based on sport-specific max speeds.
  static bool isPlausibleJump({
    required double deltaMeters,
    required double deltaSeconds,
    required String sportName,
  }) {
    if (deltaMeters <= 0) return true;
    if (deltaSeconds <= 0) return deltaMeters <= 15.0;
    final impliedSpeedKmh = (deltaMeters / deltaSeconds) * 3.6;
    final lower = sportName.toLowerCase();
    final maxKmh = switch (lower) {
      String s when s.contains('walk') || s.contains('hike') => 28.0,
      String s
          when s.contains('ride') ||
              s.contains('bike') ||
              s.contains('cycle') ||
              s.contains('velomobile') =>
        120.0,
      _ => 45.0,
    };
    return impliedSpeedKmh <= maxKmh;
  }

  /// Computes smoothed speed (km/h), falling back to distance/time when `gpsSpeedMs` is 0.
  static double computeSpeedKmh({
    required double gpsSpeedMs,
    required double deltaMeters,
    required double deltaSeconds,
    required double previousSpeedKmh,
  }) {
    final double rawSpeedKmh;
    if (gpsSpeedMs >= 0.2) {
      rawSpeedKmh = gpsSpeedMs * 3.6;
    } else if (deltaSeconds > 0 && deltaMeters >= 1.0) {
      rawSpeedKmh = (deltaMeters / deltaSeconds) * 3.6;
    } else {
      rawSpeedKmh = 0.0;
    }

    if (rawSpeedKmh <= 0) return 0.0;
    if (previousSpeedKmh <= 0) return rawSpeedKmh;
    return previousSpeedKmh * 0.55 + rawSpeedKmh * 0.45;
  }

  /// Estimates mechanical/metabolic power output (W) from speed for Walk/Run/Ride.
  static double estimatePowerWatts({
    required double speedKmh,
    required String sportName,
    double grade = 0,
  }) {
    if (speedKmh <= 0.2) return 0;
    final speedMs = speedKmh / 3.6;
    const massKg = 70.0;
    final lower = sportName.toLowerCase();
    final factor = lower.contains('walk')
        ? 0.92
        : (lower.contains('ride') || lower.contains('bike') ? 1.15 : 1.04);
    final raw = massKg * speedMs * (factor + math.max(0, grade) * 4.5);
    return raw.clamp(40.0, 650.0);
  }

  /// Estimates cadence (steps per minute) from speed for Walk/Run.
  static int estimateCadenceSpm({
    required double speedKmh,
    required String sportName,
  }) {
    if (speedKmh <= 0.2) return 0;
    final lower = sportName.toLowerCase();
    if (lower.contains('walk')) {
      return (82 + speedKmh * 7.5).clamp(85, 138).round();
    }
    return (140 + speedKmh * 2.8).clamp(148, 195).round();
  }
}
