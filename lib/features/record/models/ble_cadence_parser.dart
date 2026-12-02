/// Supported Bluetooth Low Energy fitness sensor profiles.
enum BleSensorType {
  heartRate('Heart Rate'),
  cyclingCadence('Cycling Speed & Cadence'),
  runningCadence('Running Speed & Cadence');

  final String label;
  const BleSensorType(this.label);
}

/// Decoded cadence and speed sample from a BLE RSC or CSC sensor.
class BleCadenceSample {
  final BleSensorType sensorType;
  final int cadenceSpm;
  final double? speedKmh;
  final DateTime timestamp;

  const BleCadenceSample({
    required this.sensorType,
    required this.cadenceSpm,
    this.speedKmh,
    required this.timestamp,
  });
}

/// Previous CSC measurement state for computing revolution & 1/1024s deltas.
class CscDeltaState {
  final int? lastWheelRevolutions;
  final int? lastWheelEventTime;
  final int? lastCrankRevolutions;
  final int? lastCrankEventTime;

  const CscDeltaState({
    this.lastWheelRevolutions,
    this.lastWheelEventTime,
    this.lastCrankRevolutions,
    this.lastCrankEventTime,
  });
}

/// Standard Bluetooth SIG GATT parser for RSC (0x2A53) and CSC (0x2A5B).
class BleCadenceParser {
  BleCadenceParser._();

  static const String cscServiceUuid = '00001816-0000-1000-8000-00805f9b34fb';
  static const String cscMeasurementUuid =
      '00002a5b-0000-1000-8000-00805f9b34fb';

  static const String rscServiceUuid = '00001814-0000-1000-8000-00805f9b34fb';
  static const String rscMeasurementUuid =
      '00002a53-0000-1000-8000-00805f9b34fb';

  /// Parses GATT 0x2A53 Running Speed & Cadence Measurement.
  ///
  /// Byte 0: flags
  /// Bytes 1..2: instantaneous speed (uint16 LE, 1/256 m/s)
  /// Byte 3: instantaneous cadence (uint8, strides/min)
  static BleCadenceSample? parseRscMeasurement(
    List<int> bytes, {
    DateTime? timestamp,
  }) {
    if (bytes.length < 4) return null;
    final rawSpeed = (bytes[1] & 0xFF) | ((bytes[2] & 0xFF) << 8);
    final speedMs = rawSpeed / 256.0;
    final speedKmh = speedMs * 3.6;
    final cadence = bytes[3] & 0xFF;
    return BleCadenceSample(
      sensorType: BleSensorType.runningCadence,
      cadenceSpm: cadence,
      speedKmh: speedKmh,
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  /// Parses GATT 0x2A5B Cycling Speed & Cadence Measurement.
  ///
  /// Handles uint16 1/1024s time rollover across consecutive packets.
  static (BleCadenceSample?, CscDeltaState) parseCscMeasurement(
    List<int> bytes, {
    CscDeltaState? previous,
    double wheelCircumferenceM = 2.105,
    DateTime? timestamp,
  }) {
    if (bytes.isEmpty) {
      return (null, previous ?? const CscDeltaState());
    }
    final flags = bytes[0] & 0xFF;
    final hasWheel = (flags & 0x01) != 0;
    final hasCrank = (flags & 0x02) != 0;
    var offset = 1;

    int? wheelRevs;
    int? wheelTime;
    if (hasWheel) {
      if (bytes.length < offset + 6) {
        return (null, previous ?? const CscDeltaState());
      }
      wheelRevs =
          (bytes[offset] & 0xFF) |
          ((bytes[offset + 1] & 0xFF) << 8) |
          ((bytes[offset + 2] & 0xFF) << 16) |
          ((bytes[offset + 3] & 0xFF) << 24);
      wheelTime =
          (bytes[offset + 4] & 0xFF) | ((bytes[offset + 5] & 0xFF) << 8);
      offset += 6;
    }

    int? crankRevs;
    int? crankTime;
    if (hasCrank) {
      if (bytes.length < offset + 4) {
        return (null, previous ?? const CscDeltaState());
      }
      crankRevs = (bytes[offset] & 0xFF) | ((bytes[offset + 1] & 0xFF) << 8);
      crankTime =
          (bytes[offset + 2] & 0xFF) | ((bytes[offset + 3] & 0xFF) << 8);
    }

    final nextState = CscDeltaState(
      lastWheelRevolutions: wheelRevs ?? previous?.lastWheelRevolutions,
      lastWheelEventTime: wheelTime ?? previous?.lastWheelEventTime,
      lastCrankRevolutions: crankRevs ?? previous?.lastCrankRevolutions,
      lastCrankEventTime: crankTime ?? previous?.lastCrankEventTime,
    );

    if (previous == null) {
      return (null, nextState);
    }

    double? speedKmh;
    if (wheelRevs != null &&
        wheelTime != null &&
        previous.lastWheelRevolutions != null &&
        previous.lastWheelEventTime != null) {
      final deltaRevs = wheelRevs - previous.lastWheelRevolutions!;
      final deltaTicks = (wheelTime - previous.lastWheelEventTime!) & 0xFFFF;
      if (deltaRevs >= 0 && deltaTicks > 0) {
        final seconds = deltaTicks / 1024.0;
        speedKmh = (deltaRevs * wheelCircumferenceM / seconds) * 3.6;
      }
    }

    var cadenceRpm = 0;
    if (crankRevs != null &&
        crankTime != null &&
        previous.lastCrankRevolutions != null &&
        previous.lastCrankEventTime != null) {
      final deltaCrank = (crankRevs - previous.lastCrankRevolutions!) & 0xFFFF;
      final deltaTicks = (crankTime - previous.lastCrankEventTime!) & 0xFFFF;
      if (deltaTicks > 0) {
        final minutes = (deltaTicks / 1024.0) / 60.0;
        cadenceRpm = (deltaCrank / minutes).round();
      }
    }

    if (speedKmh == null && cadenceRpm == 0) {
      return (null, nextState);
    }

    return (
      BleCadenceSample(
        sensorType: BleSensorType.cyclingCadence,
        cadenceSpm: cadenceRpm,
        speedKmh: speedKmh,
        timestamp: timestamp ?? DateTime.now(),
      ),
      nextState,
    );
  }
}
