/// Parsed Bluetooth SIG GATT Heart Rate Measurement (0x2A37) packet.
class BleHeartRatePacket {
  final int bpm;
  final bool sensorContactSupported;
  final bool sensorContactDetected;
  final List<double> rrIntervalsMs;

  const BleHeartRatePacket({
    required this.bpm,
    required this.sensorContactSupported,
    required this.sensorContactDetected,
    this.rrIntervalsMs = const [],
  });
}

/// Decodes standard Bluetooth Low Energy Heart Rate Service (0x180D / 0x2A37) payloads.
class BleHeartRateParser {
  const BleHeartRateParser._();

  static const String heartRateServiceUuid = '180d';
  static const String heartRateMeasurementCharUuid = '2a37';

  static BleHeartRatePacket? parse(List<int> bytes) {
    if (bytes.length < 2) return null;

    final flags = bytes[0];
    final is16Bit = (flags & 0x01) != 0;
    final sensorContactDetected = (flags & 0x02) != 0;
    final sensorContactSupported = (flags & 0x04) != 0;
    final hasEnergyExpended = (flags & 0x08) != 0;
    final hasRrInterval = (flags & 0x10) != 0;

    int bpm;
    int offset;
    if (is16Bit) {
      if (bytes.length < 3) return null;
      bpm = bytes[1] | (bytes[2] << 8);
      offset = 3;
    } else {
      bpm = bytes[1];
      offset = 2;
    }

    if (bpm < 25 || bpm > 240) return null;

    if (hasEnergyExpended) {
      if (offset + 2 > bytes.length) {
        offset = bytes.length;
      } else {
        offset += 2;
      }
    }

    final rrIntervalsMs = <double>[];
    if (hasRrInterval) {
      while (offset + 1 < bytes.length) {
        final rawRr = bytes[offset] | (bytes[offset + 1] << 8);
        rrIntervalsMs.add(rawRr * 1000.0 / 1024.0);
        offset += 2;
      }
    }

    return BleHeartRatePacket(
      bpm: bpm,
      sensorContactSupported: sensorContactSupported,
      sensorContactDetected: sensorContactDetected,
      rrIntervalsMs: rrIntervalsMs,
    );
  }
}
