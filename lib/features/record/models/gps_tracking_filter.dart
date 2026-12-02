import 'dart:math' as math;

/// Result of filtering and smoothing a raw GPS altitude sample.
class SmoothedElevationResult {
  final double smoothedAltitudeM;
  final double anchorAltitudeM;
  final double addedGainM;
  final double grade;

  const SmoothedElevationResult({
    required this.smoothedAltitudeM,
    required this.anchorAltitudeM,
    required this.addedGainM,
    required this.grade,
  });
}

/// Pure GPS fix filtering, altitude smoothing, speed smoothing, and telemetry utilities.
class GpsTrackingFilter {
  GpsTrackingFilter._();

  static const double maxAcceptableAccuracyMeters = 25.0;
  static const double maxAcceptableAltitudeAccuracyMeters = 15.0;
  static const double minMoveNoiseMeters = 2.0;
  static const double elevationDeadbandMeters = 5.0;
  static const double altitudeSmoothingAlpha = 0.22;
  static const double maxPlausibleGrade = 0.35;
  static const double defaultBodyMassKg = 70.0;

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

  /// Filters noisy altitude fixes, smooths with low-pass EMA, caps impossible slopes,
  /// and applies a 5 m deadband so flat walks report ~0 m gain.
  static SmoothedElevationResult processAltitudeSample({
    required double rawAltitudeM,
    required double altitudeAccuracyMeters,
    required double deltaMeters,
    required double? previousSmoothedM,
    required double? previousAnchorM,
  }) {
    final fallbackSmoothed = previousSmoothedM ?? rawAltitudeM;
    final fallbackAnchor = previousAnchorM ?? fallbackSmoothed;

    if (altitudeAccuracyMeters > maxAcceptableAltitudeAccuracyMeters) {
      return SmoothedElevationResult(
        smoothedAltitudeM: fallbackSmoothed,
        anchorAltitudeM: fallbackAnchor,
        addedGainM: 0,
        grade: 0,
      );
    }

    if (previousSmoothedM == null) {
      return SmoothedElevationResult(
        smoothedAltitudeM: rawAltitudeM,
        anchorAltitudeM: previousAnchorM ?? rawAltitudeM,
        addedGainM: 0,
        grade: 0,
      );
    }

    final maxStepVertM = math.max(0.25, deltaMeters * maxPlausibleGrade);
    final rawDelta = rawAltitudeM - previousSmoothedM;
    final clampedDelta = rawDelta.clamp(-maxStepVertM, maxStepVertM);
    final nextSmoothed =
        previousSmoothedM + clampedDelta * altitudeSmoothingAlpha;

    final grade = deltaMeters >= 2.0
        ? ((nextSmoothed - previousSmoothedM) / deltaMeters).clamp(
            -0.30,
            maxPlausibleGrade,
          )
        : 0.0;

    var anchor = previousAnchorM ?? nextSmoothed;
    var addedGain = 0.0;
    final diffFromAnchor = nextSmoothed - anchor;
    if (diffFromAnchor >= elevationDeadbandMeters) {
      addedGain = diffFromAnchor;
      anchor = nextSmoothed;
    } else if (diffFromAnchor <= -elevationDeadbandMeters) {
      anchor = nextSmoothed;
    }

    return SmoothedElevationResult(
      smoothedAltitudeM: nextSmoothed,
      anchorAltitudeM: anchor,
      addedGainM: addedGain,
      grade: grade,
    );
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

  /// Estimates mechanical/metabolic power output (W) from speed, grade, and body mass.
  static double estimatePowerWatts({
    required double speedKmh,
    required String sportName,
    double grade = 0,
    double massKg = defaultBodyMassKg,
  }) {
    if (speedKmh <= 0.15) return 0.0;
    final effectiveMass = massKg.clamp(30.0, 200.0);
    final speedMs = speedKmh / 3.6;
    final uphillGrade = math.max(0.0, grade);
    final lower = sportName.toLowerCase();

    final double raw;
    if (lower.contains('ride') ||
        lower.contains('bike') ||
        lower.contains('cycle') ||
        lower.contains('velomobile')) {
      raw =
          0.18 * math.pow(speedMs, 3) +
          effectiveMass * 9.81 * (0.005 + uphillGrade) * speedMs;
    } else if (lower.contains('walk') || lower.contains('hike')) {
      raw = effectiveMass * speedMs * (0.78 + uphillGrade * 4.5);
    } else {
      raw = effectiveMass * speedMs * (0.98 + uphillGrade * 4.5);
    }
    return raw.clamp(0.0, 650.0);
  }

  /// Physics-based cadence (steps per minute) consistent with speed and stride length.
  static int estimateCadenceSpm({
    required double speedKmh,
    required String sportName,
  }) {
    if (speedKmh <= 0.15) return 0;
    final lower = sportName.toLowerCase();
    final isWalk = lower.contains('walk') || lower.contains('hike');
    final double strideM;
    if (isWalk) {
      strideM = speedKmh <= 3.0
          ? 0.50 + (speedKmh / 3.0) * 0.12
          : (speedKmh <= 7.0
                ? 0.62 + ((speedKmh - 3.0) / 4.0) * 0.20
                : 0.82);
    } else {
      strideM = speedKmh <= 7.0
          ? 0.65 + (speedKmh / 7.0) * 0.20
          : (speedKmh <= 18.0
                ? 0.85 + ((speedKmh - 7.0) / 11.0) * 0.45
                : 1.30);
    }
    final metersPerMin = (speedKmh * 1000.0) / 60.0;
    return (metersPerMin / strideM).round().clamp(0, isWalk ? 150 : 210);
  }
}
