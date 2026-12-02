import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_cadence_parser.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_heart_rate_parser.dart';

/// Discovered Bluetooth Low Energy Heart Rate monitor metadata.
class BleHrDeviceInfo {
  final String id;
  final String name;
  final int rssi;

  const BleHrDeviceInfo({
    required this.id,
    required this.name,
    required this.rssi,
  });
}

/// Scans for, pairs with, and streams real-time BPM from GATT 0x180D BLE HR sensors.
class BleHeartRateService {
  Stream<List<BleHrDeviceInfo>> scanForHeartRateMonitors({
    Duration timeout = const Duration(seconds: 8),
  }) async* {
    try {
      await FlutterBluePlus.startScan(
        withServices: [Guid(BleHeartRateParser.heartRateServiceUuid)],
        timeout: timeout,
      );
      yield* FlutterBluePlus.scanResults.map(
        (results) => [
          for (final r in results)
            BleHrDeviceInfo(
              id: r.device.remoteId.str,
              name: r.device.platformName.trim().isNotEmpty
                  ? r.device.platformName.trim()
                  : (r.advertisementData.advName.trim().isNotEmpty
                        ? r.advertisementData.advName.trim()
                        : 'HR Sensor'),
              rssi: r.rssi,
            ),
        ],
      );
    } catch (_) {
      yield const <BleHrDeviceInfo>[];
    }
  }

  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  Future<Stream<BleHeartRatePacket>> connectAndSubscribe(
    String deviceId,
  ) async {
    final device = BluetoothDevice.fromId(deviceId);
    await device.connect(timeout: const Duration(seconds: 10));
    final services = await device.discoverServices();

    for (final service in services) {
      final serviceUuid = service.uuid.str128.toLowerCase();
      if (!serviceUuid.contains(BleHeartRateParser.heartRateServiceUuid)) {
        continue;
      }
      for (final characteristic in service.characteristics) {
        final charUuid = characteristic.uuid.str128.toLowerCase();
        if (!charUuid.contains(
          BleHeartRateParser.heartRateMeasurementCharUuid,
        )) {
          continue;
        }
        await characteristic.setNotifyValue(true);
        return characteristic.onValueReceived
            .map(BleHeartRateParser.parse)
            .where((packet) => packet != null)
            .cast<BleHeartRatePacket>();
      }
    }

    throw StateError(
      'Heart Rate Measurement (0x2A37) characteristic not found',
    );
  }

  Future<void> disconnect(String deviceId) async {
    try {
      final device = BluetoothDevice.fromId(deviceId);
      await device.disconnect();
    } catch (_) {}
  }

  Stream<List<BleHrDeviceInfo>> scanForSensors(
    BleSensorType type, {
    Duration timeout = const Duration(seconds: 8),
  }) async* {
    if (type == BleSensorType.heartRate) {
      yield* scanForHeartRateMonitors(timeout: timeout);
      return;
    }

    final serviceUuid = type == BleSensorType.cyclingCadence
        ? BleCadenceParser.cscServiceUuid
        : BleCadenceParser.rscServiceUuid;
    try {
      await FlutterBluePlus.startScan(
        withServices: [Guid(serviceUuid)],
        timeout: timeout,
      );
      yield* FlutterBluePlus.scanResults.map(
        (results) => [
          for (final r in results)
            BleHrDeviceInfo(
              id: r.device.remoteId.str,
              name: r.device.platformName.trim().isNotEmpty
                  ? r.device.platformName.trim()
                  : (r.advertisementData.advName.trim().isNotEmpty
                        ? r.advertisementData.advName.trim()
                        : type.label),
              rssi: r.rssi,
            ),
        ],
      );
    } catch (_) {
      yield const <BleHrDeviceInfo>[];
    }
  }

  Future<Stream<BleCadenceSample>> connectCadenceSensor(
    String deviceId,
    BleSensorType type,
  ) async {
    final targetService = type == BleSensorType.cyclingCadence
        ? BleCadenceParser.cscServiceUuid
        : BleCadenceParser.rscServiceUuid;
    final targetChar = type == BleSensorType.cyclingCadence
        ? BleCadenceParser.cscMeasurementUuid
        : BleCadenceParser.rscMeasurementUuid;

    final device = BluetoothDevice.fromId(deviceId);
    await device.connect(timeout: const Duration(seconds: 10));
    final services = await device.discoverServices();

    for (final service in services) {
      final serviceUuid = service.uuid.str128.toLowerCase();
      if (!serviceUuid.contains(targetService) &&
          !serviceUuid.contains(
            type == BleSensorType.cyclingCadence ? '1816' : '1814',
          )) {
        continue;
      }
      for (final characteristic in service.characteristics) {
        final charUuid = characteristic.uuid.str128.toLowerCase();
        if (!charUuid.contains(targetChar) &&
            !charUuid.contains(
              type == BleSensorType.cyclingCadence ? '2a5b' : '2a53',
            )) {
          continue;
        }
        await characteristic.setNotifyValue(true);
        if (type == BleSensorType.runningCadence) {
          return characteristic.onValueReceived
              .map((bytes) => BleCadenceParser.parseRscMeasurement(bytes))
              .where((sample) => sample != null)
              .cast<BleCadenceSample>();
        }
        var cscState = const CscDeltaState();
        return characteristic.onValueReceived
            .map((bytes) {
              final (sample, nextState) = BleCadenceParser.parseCscMeasurement(
                bytes,
                previous: cscState,
              );
              cscState = nextState;
              return sample;
            })
            .where((sample) => sample != null)
            .cast<BleCadenceSample>();
      }
    }

    throw StateError('${type.label} characteristic not found');
  }
}
