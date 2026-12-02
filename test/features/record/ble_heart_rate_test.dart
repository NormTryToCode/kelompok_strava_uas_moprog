import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_heart_rate_parser.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_track.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/ble_heart_rate_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/ble_hr_sensor_sheet.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/app_header.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/header_icon_button.dart';
import 'package:kelompok_strava_uas_moprog/shared/widgets/stride_wordmark.dart';

class _FakeBleHeartRateService extends BleHeartRateService {
  final StreamController<BleHeartRatePacket> hrController =
      StreamController<BleHeartRatePacket>.broadcast();
  bool disconnected = false;

  @override
  Stream<List<BleHrDeviceInfo>> scanForHeartRateMonitors({
    Duration timeout = const Duration(seconds: 8),
  }) async* {
    yield const [
      BleHrDeviceInfo(id: 'polar-h10', name: 'Polar H10', rssi: -54),
    ];
  }

  @override
  Future<void> stopScan() async {}

  @override
  Future<Stream<BleHeartRatePacket>> connectAndSubscribe(
    String deviceId,
  ) async {
    return hrController.stream;
  }

  @override
  Future<void> disconnect(String deviceId) async {
    disconnected = true;
  }
}

void main() {
  group('BleHeartRateParser', () {
    test('parses 8-bit BPM, contact flags, energy expended, and RR intervals', () {
      // flags: 0x1E = 16-bit=0, contactDetected=1, contactSupported=1, energy=1, rr=1
      final packet = BleHeartRateParser.parse([
        0x1E,
        142, // 8-bit BPM
        0x10, 0x00, // energy expended (ignored)
        0x00, 0x04, // RR = 1024 -> 1000 ms
      ]);

      expect(packet, isNotNull);
      expect(packet!.bpm, 142);
      expect(packet.sensorContactSupported, isTrue);
      expect(packet.sensorContactDetected, isTrue);
      expect(packet.rrIntervalsMs.length, 1);
      expect(packet.rrIntervalsMs.first, closeTo(1000.0, 0.1));
    });

    test('parses 16-bit BPM and rejects invalid/empty packets', () {
      // flags: 0x01 (16-bit), BPM = 185 (0xB9, 0x00)
      final packet16 = BleHeartRateParser.parse([0x01, 0xB9, 0x00]);
      expect(packet16, isNotNull);
      expect(packet16!.bpm, 185);

      expect(BleHeartRateParser.parse([]), isNull);
      expect(BleHeartRateParser.parse([0x00]), isNull);
      expect(BleHeartRateParser.parse([0x01, 0x80]), isNull); // truncated 16-bit
      expect(BleHeartRateParser.parse([0x00, 10]), isNull); // < 25 BPM
      expect(BleHeartRateParser.parse([0x00, 250]), isNull); // > 240 BPM
    });
  });

  group('BLE HR live tracking & StrideWordmark layout', () {
    testWidgets(
      'RecordTrackPage pairs BLE HR monitor and streams continuous live BPM',
      (tester) async {
        final fakeBle = _FakeBleHeartRateService();
        addTearDown(fakeBle.hrController.close);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: RecordTrackPage(
                initialSportName: 'Weight Training',
                enableLiveLocation: false,
                bleHeartRateService: fakeBle,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final connectBtn = find.byKey(const Key('connect_ble_hr_button'));
        await tester.ensureVisible(connectBtn);
        await tester.tap(connectBtn);
        await tester.pumpAndSettle();

        expect(find.text('Polar H10'), findsOneWidget);
        await tester.tap(find.byKey(const Key('ble_connect_polar-h10')));
        await tester.pumpAndSettle();

        fakeBle.hrController.add(
          const BleHeartRatePacket(
            bpm: 138,
            sensorContactSupported: true,
            sensorContactDetected: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('138'), findsOneWidget);
        expect(find.text('BLE HR Sensor'), findsWidgets);

        fakeBle.hrController.add(
          const BleHeartRatePacket(
            bpm: 144,
            sensorContactSupported: true,
            sensorContactDetected: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('144'), findsOneWidget);
      },
    );

    testWidgets(
      'StrideWordmark inside AppHeader with 4 action buttons has zero overflow on 320px width',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              appBar: AppHeader(
                titleWidget: const StrideWordmark(),
                actions: [
                  HeaderIconButton(icon: Icons.add, onPressed: () {}),
                  HeaderIconButton(icon: Icons.forum_outlined, onPressed: () {}),
                  HeaderIconButton(icon: Icons.search, onPressed: () {}),
                  HeaderIconButton(
                    icon: Icons.notifications_none,
                    onPressed: () {},
                  ),
                ],
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(StrideWordmark), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'showBleHrSensorSheet header has zero overflow on 320px width',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fakeBle = _FakeBleHeartRateService();
        addTearDown(fakeBle.hrController.close);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showBleHrSensorSheet(context, service: fakeBle),
                  child: const Text('Open BLE'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open BLE'));
        await tester.pumpAndSettle();

        expect(find.text('Connect HR Sensor (BLE)'), findsOneWidget);
        expect(find.text('Scan Again'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
