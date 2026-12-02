import 'dart:math' as math;

/// Signal quality state during optical camera PPG pulse measurement.
enum PpgSignalQuality {
  waitingForFinger,
  calibrating,
  good,
}

/// Snapshot emitted by [PpgHeartRateProcessor] for each processed camera frame.
class PpgReading {
  final PpgSignalQuality quality;
  final int? bpm;
  final double progress;
  final String statusMessage;

  const PpgReading({
    required this.quality,
    required this.bpm,
    required this.progress,
    required this.statusMessage,
  });
}

class _PpgSample {
  final int timestampMs;
  final double redMean;

  const _PpgSample(this.timestampMs, this.redMean);
}

/// Extracts real pulse BPM from rear-camera + torch optical PPG red-channel samples.
class PpgHeartRateProcessor {
  static const int _windowMs = 8000;
  static const int _minSpanMs = 2500;
  static const int _minSamples = 25;
  static const int _minPeakDistanceMs = 300; // <= 200 BPM
  static const int _maxIbiMs = 1500; // >= 40 BPM

  final List<_PpgSample> _samples = [];

  static ({double redMean, bool fingerDetected}) analyzeRgbMeans({
    required double redMean,
    required double greenMean,
    required double blueMean,
  }) {
    final fingerDetected =
        redMean >= 120.0 &&
        redMean > greenMean * 1.25 &&
        redMean > blueMean * 1.25;
    return (redMean: redMean, fingerDetected: fingerDetected);
  }

  static ({double redMean, bool fingerDetected}) analyzeYuvCenterMeans({
    required double yMean,
    required double uMean,
    required double vMean,
  }) {
    final r = (yMean + 1.402 * (vMean - 128.0)).clamp(0.0, 255.0);
    final g =
        (yMean - 0.344136 * (uMean - 128.0) - 0.714136 * (vMean - 128.0))
            .clamp(0.0, 255.0);
    final fingerDetected = yMean >= 40.0 && vMean >= 142.0 && r > g * 1.2;
    return (redMean: r, fingerDetected: fingerDetected);
  }

  PpgReading addSample({
    required int timestampMs,
    required double redMean,
    required bool fingerDetected,
  }) {
    if (!fingerDetected) {
      reset();
      return const PpgReading(
        quality: PpgSignalQuality.waitingForFinger,
        bpm: null,
        progress: 0.0,
        statusMessage: 'Place fingertip gently over rear camera & flash',
      );
    }

    _samples.add(_PpgSample(timestampMs, redMean));
    _samples.removeWhere((s) => timestampMs - s.timestampMs > _windowMs);

    final spanMs = _samples.length >= 2
        ? _samples.last.timestampMs - _samples.first.timestampMs
        : 0;
    final progress = (spanMs / 5000.0).clamp(0.0, 1.0);

    if (_samples.length < _minSamples || spanMs < _minSpanMs) {
      return PpgReading(
        quality: PpgSignalQuality.calibrating,
        bpm: null,
        progress: progress,
        statusMessage: 'Hold steady — calibrating optical signal...',
      );
    }

    final bpm = _estimateBpm();
    if (bpm == null) {
      return PpgReading(
        quality: PpgSignalQuality.calibrating,
        bpm: null,
        progress: progress,
        statusMessage: 'Hold steady — detecting pulse...',
      );
    }

    return PpgReading(
      quality: PpgSignalQuality.good,
      bpm: bpm,
      progress: 1.0,
      statusMessage: 'Pulse locked at $bpm BPM',
    );
  }

  int? _estimateBpm() {
    final n = _samples.length;
    if (n < _minSamples) return null;

    // 1. Moving-average detrending (window ~15 samples) to remove DC drift.
    final detrended = List<double>.filled(n, 0.0);
    const halfWin = 7;
    for (var i = 0; i < n; i++) {
      final start = math.max(0, i - halfWin);
      final end = math.min(n - 1, i + halfWin);
      var sum = 0.0;
      for (var j = start; j <= end; j++) {
        sum += _samples[j].redMean;
      }
      final baseline = sum / (end - start + 1);
      detrended[i] = _samples[i].redMean - baseline;
    }

    // 2. 3-sample smoothing to suppress high-frequency sensor jitter.
    final smoothed = List<double>.filled(n, 0.0);
    for (var i = 0; i < n; i++) {
      final prev = detrended[math.max(0, i - 1)];
      final curr = detrended[i];
      final next = detrended[math.min(n - 1, i + 1)];
      smoothed[i] = (prev + curr + next) / 3.0;
    }

    // 3. Standard deviation guard against flat/static noise.
    final mean = smoothed.reduce((a, b) => a + b) / n;
    var variance = 0.0;
    for (final v in smoothed) {
      final d = v - mean;
      variance += d * d;
    }
    final stdDev = math.sqrt(variance / n);
    if (stdDev <= 0.05) return null;

    final threshold = 0.25 * stdDev;

    // 4. Local peak detection with refractory period (_minPeakDistanceMs).
    final peakTimes = <int>[];
    for (var i = 1; i < n - 1; i++) {
      if (smoothed[i] > threshold &&
          smoothed[i] >= smoothed[i - 1] &&
          smoothed[i] > smoothed[i + 1]) {
        final t = _samples[i].timestampMs;
        if (peakTimes.isEmpty || t - peakTimes.last >= _minPeakDistanceMs) {
          peakTimes.add(t);
        } else if (peakTimes.isNotEmpty) {
          // Keep the stronger peak inside the refractory window.
          final lastTime = peakTimes.last;
          final lastIdx = _samples.indexWhere((s) => s.timestampMs == lastTime);
          if (lastIdx >= 0 && smoothed[i] > smoothed[lastIdx]) {
            peakTimes[peakTimes.length - 1] = t;
          }
        }
      }
    }

    if (peakTimes.length < 4) return null;

    // 5. Inter-beat intervals filtered around median to reject outlier glitches.
    final ibis = <int>[];
    for (var i = 1; i < peakTimes.length; i++) {
      final dt = peakTimes[i] - peakTimes[i - 1];
      if (dt >= _minPeakDistanceMs && dt <= _maxIbiMs) {
        ibis.add(dt);
      }
    }
    if (ibis.length < 3) return null;

    final sorted = List<int>.from(ibis)..sort();
    final median = sorted[sorted.length ~/ 2].toDouble();
    final validIbis = ibis
        .where((dt) => (dt - median).abs() <= median * 0.28)
        .toList();
    if (validIbis.length < 3) return null;

    final avgValidIbi =
        validIbis.reduce((a, b) => a + b) / validIbis.length.toDouble();
    if (avgValidIbi <= 0) return null;

    return (60000.0 / avgValidIbi).round().clamp(40, 200);
  }

  void reset() => _samples.clear();
}

/// Calculates real pulse BPM from rhythmic user taps against their wrist/neck pulse.
class TapPulseCalculator {
  static const int _maxTaps = 9;
  static const int _resetGapMs = 3000;

  final List<int> _tapMs = [];

  int get beatCount => _tapMs.length;

  ({int? bpm, int beats}) recordTap(int timestampMs) {
    if (_tapMs.isNotEmpty && timestampMs - _tapMs.last > _resetGapMs) {
      _tapMs.clear();
    }
    _tapMs.add(timestampMs);
    if (_tapMs.length > _maxTaps) {
      _tapMs.removeAt(0);
    }
    if (_tapMs.length < 3) {
      return (bpm: null, beats: _tapMs.length);
    }

    final intervals = <int>[];
    for (var i = 1; i < _tapMs.length; i++) {
      final dt = _tapMs[i] - _tapMs[i - 1];
      if (dt >= 270 && dt <= 1600) {
        intervals.add(dt);
      }
    }
    if (intervals.length < 2) {
      return (bpm: null, beats: _tapMs.length);
    }

    final sorted = List<int>.from(intervals)..sort();
    final median = sorted[sorted.length ~/ 2];
    final avgDt = intervals.reduce((a, b) => a + b) / intervals.length;
    final blended = (median + avgDt) / 2.0;
    final bpm = (60000.0 / blended).round().clamp(40, 220);
    return (bpm: bpm, beats: _tapMs.length);
  }

  void reset() => _tapMs.clear();
}
