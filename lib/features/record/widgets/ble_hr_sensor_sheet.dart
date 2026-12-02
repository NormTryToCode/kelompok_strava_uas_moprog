import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_cadence_parser.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_heart_rate_parser.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/ble_heart_rate_service.dart';

/// Unified connection result returned from [showBleSensorHubSheet].
class BleSensorConnectionResult {
  final BleSensorType sensorType;
  final String deviceId;
  final String deviceName;
  final Stream<BleHeartRatePacket>? hrStream;
  final Stream<BleCadenceSample>? cadenceStream;

  const BleSensorConnectionResult({
    required this.sensorType,
    required this.deviceId,
    required this.deviceName,
    this.hrStream,
    this.cadenceStream,
  });
}

/// Opens the multi-sensor BLE hub (Heart Rate 0x180D, Cycling CSC 0x1816, Running RSC 0x1814).
Future<BleSensorConnectionResult?> showBleSensorHubSheet(
  BuildContext context, {
  BleHeartRateService? service,
  String? connectedHrName,
  String? connectedCadenceName,
}) {
  return showModalBottomSheet<BleSensorConnectionResult>(
    context: context,
    backgroundColor: Styles.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (_) => _BleSensorHubSheetBody(
      service: service ?? BleHeartRateService(),
      connectedHrName: connectedHrName,
      connectedCadenceName: connectedCadenceName,
    ),
  );
}

/// Opens a modal sheet to scan for and connect a BLE Heart Rate Monitor (0x180D).
Future<
    ({
      String deviceId,
      String deviceName,
      Stream<BleHeartRatePacket> stream,
    })?>
showBleHrSensorSheet(
  BuildContext context, {
  BleHeartRateService? service,
}) {
  return showModalBottomSheet<
      ({
        String deviceId,
        String deviceName,
        Stream<BleHeartRatePacket> stream,
      })>(
    context: context,
    backgroundColor: Styles.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (_) => _BleHrSensorSheetBody(
      service: service ?? BleHeartRateService(),
    ),
  );
}

class _BleHrSensorSheetBody extends StatefulWidget {
  final BleHeartRateService service;

  const _BleHrSensorSheetBody({required this.service});

  @override
  State<_BleHrSensorSheetBody> createState() => _BleHrSensorSheetBodyState();
}

class _BleHrSensorSheetBodyState extends State<_BleHrSensorSheetBody> {
  StreamSubscription<List<BleHrDeviceInfo>>? _scanSub;
  List<BleHrDeviceInfo> _devices = const [];
  bool _scanning = true;
  bool _connecting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    unawaited(widget.service.stopScan());
    super.dispose();
  }

  void _startScan() {
    _scanSub?.cancel();
    setState(() {
      _scanning = true;
      _errorText = null;
    });
    _scanSub = widget.service
        .scanForHeartRateMonitors()
        .listen(
          (list) {
            if (!mounted) return;
            setState(() {
              _devices = list;
              _scanning = false;
            });
          },
          onError: (_) {
            if (!mounted) return;
            setState(() {
              _scanning = false;
              _errorText =
                  'Bluetooth unavailable or permission denied. Use Camera PPG or Tap Pulse on your phone.';
            });
          },
          onDone: () {
            if (!mounted) return;
            setState(() => _scanning = false);
          },
        );
  }

  Future<void> _connect(BleHrDeviceInfo device) async {
    setState(() {
      _connecting = true;
      _errorText = null;
    });
    try {
      await widget.service.stopScan();
      final stream = await widget.service.connectAndSubscribe(device.id);
      if (!mounted) return;
      Navigator.of(context).pop((
        deviceId: device.id,
        deviceName: device.name,
        stream: stream,
      ));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _errorText = 'Could not connect to ${device.name}. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Styles.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Connect HR Sensor (BLE)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _scanning || _connecting ? null : _startScan,
                  child: const Text(
                    'Scan Again',
                    style: TextStyle(
                      color: Styles.primaryLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const Text(
              'Pair a Bluetooth chest strap or watch (Service 0x180D) for continuous live BPM.',
              style: TextStyle(color: Styles.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            if (_scanning || _connecting)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(
                  backgroundColor: Styles.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(Styles.primaryLight),
                ),
              ),
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _errorText!,
                  style: const TextStyle(color: Styles.warning, fontSize: 12.5),
                ),
              ),
            if (_devices.isEmpty && !_scanning)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: Styles.cardDecoration(radius: Radii.field),
                child: const Text(
                  'No BLE HR strap found nearby. You can still use Camera PPG or Tap Pulse on your phone.',
                  style: TextStyle(color: Styles.textSecondary, fontSize: 12.5),
                ),
              )
            else
              for (final device in _devices) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: Styles.cardDecoration(radius: Radii.field),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.bluetooth_connected_rounded,
                        color: Styles.primaryLight,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device.name,
                              style: const TextStyle(
                                color: Styles.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Signal ${device.rssi} dBm',
                              style: const TextStyle(
                                color: Styles.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        key: Key('ble_connect_${device.id}'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Styles.primary,
                          foregroundColor: Styles.textPrimary,
                        ),
                        onPressed: _connecting ? null : () => _connect(device),
                        child: const Text(
                          'Connect',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }
}

class _BleSensorHubSheetBody extends StatefulWidget {
  final BleHeartRateService service;
  final String? connectedHrName;
  final String? connectedCadenceName;

  const _BleSensorHubSheetBody({
    required this.service,
    this.connectedHrName,
    this.connectedCadenceName,
  });

  @override
  State<_BleSensorHubSheetBody> createState() => _BleSensorHubSheetBodyState();
}

class _BleSensorHubSheetBodyState extends State<_BleSensorHubSheetBody> {
  BleSensorType _selectedType = BleSensorType.heartRate;
  StreamSubscription<List<BleHrDeviceInfo>>? _scanSub;
  List<BleHrDeviceInfo> _devices = const [];
  bool _scanning = true;
  bool _connecting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    unawaited(widget.service.stopScan());
    super.dispose();
  }

  void _startScan() {
    _scanSub?.cancel();
    setState(() {
      _scanning = true;
      _errorText = null;
      _devices = const [];
    });
    _scanSub = widget.service
        .scanForSensors(_selectedType)
        .listen(
          (list) {
            if (!mounted) return;
            setState(() {
              _devices = list;
              _scanning = false;
            });
          },
          onError: (_) {
            if (!mounted) return;
            setState(() {
              _scanning = false;
              _errorText =
                  'Bluetooth unavailable or permission denied.';
            });
          },
          onDone: () {
            if (!mounted) return;
            setState(() => _scanning = false);
          },
        );
  }

  Future<void> _connect(BleHrDeviceInfo device) async {
    setState(() {
      _connecting = true;
      _errorText = null;
    });
    try {
      await widget.service.stopScan();
      if (_selectedType == BleSensorType.heartRate) {
        final stream = await widget.service.connectAndSubscribe(device.id);
        if (!mounted) return;
        Navigator.of(context).pop(
          BleSensorConnectionResult(
            sensorType: BleSensorType.heartRate,
            deviceId: device.id,
            deviceName: device.name,
            hrStream: stream,
          ),
        );
      } else {
        final stream = await widget.service.connectCadenceSensor(
          device.id,
          _selectedType,
        );
        if (!mounted) return;
        Navigator.of(context).pop(
          BleSensorConnectionResult(
            sensorType: _selectedType,
            deviceId: device.id,
            deviceName: device.name,
            cadenceStream: stream,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _errorText = 'Could not connect to ${device.name}. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Styles.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'BLE Sensor Hub',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _scanning || _connecting ? null : _startScan,
                  child: const Text(
                    'Scan Again',
                    style: TextStyle(
                      color: Styles.primaryLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (widget.connectedHrName != null ||
                widget.connectedCadenceName != null) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (widget.connectedHrName != null)
                    Chip(
                      backgroundColor: Styles.surfaceHighlight,
                      label: Text(
                        'HR: ${widget.connectedHrName}',
                        style: const TextStyle(
                          color: Styles.primaryLight,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (widget.connectedCadenceName != null)
                    Chip(
                      backgroundColor: Styles.surfaceHighlight,
                      label: Text(
                        'Cadence: ${widget.connectedCadenceName}',
                        style: const TextStyle(
                          color: Styles.primaryLight,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: BleSensorType.values.map((type) {
                final selected = _selectedType == type;
                return ChoiceChip(
                  key: Key('sensor_type_${type.name}'),
                  label: Text(type.label),
                  selected: selected,
                  selectedColor: Styles.surfaceHighlight,
                  backgroundColor: Styles.fieldFill,
                  side: BorderSide(
                    color: selected ? Styles.borderGlow : Styles.border,
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? Styles.textPrimary
                        : Styles.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    if (_selectedType == type) return;
                    setState(() => _selectedType = type);
                    _startScan();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            if (_scanning || _connecting)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(
                  backgroundColor: Styles.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(Styles.primaryLight),
                ),
              ),
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _errorText!,
                  style: const TextStyle(color: Styles.warning, fontSize: 12.5),
                ),
              ),
            if (_devices.isEmpty && !_scanning)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: Styles.cardDecoration(radius: Radii.field),
                child: Text(
                  'No ${_selectedType.label} sensor found nearby.',
                  style: const TextStyle(
                    color: Styles.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              )
            else
              for (final device in _devices) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: Styles.cardDecoration(radius: Radii.field),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.bluetooth_connected_rounded,
                        color: Styles.primaryLight,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device.name,
                              style: const TextStyle(
                                color: Styles.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Signal ${device.rssi} dBm',
                              style: const TextStyle(
                                color: Styles.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        key: Key('ble_connect_${device.id}'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Styles.primary,
                          foregroundColor: Styles.textPrimary,
                        ),
                        onPressed: _connecting ? null : () => _connect(device),
                        child: const Text(
                          'Connect',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }
}
