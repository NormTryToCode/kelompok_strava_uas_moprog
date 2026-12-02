import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ppg_heart_rate_processor.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/heart_rate_measure_sheet.dart';

void main() {
  group('PpgHeartRateProcessor', () {
    test('returns waitingForFinger when finger is not detected', () {
      final processor = PpgHeartRateProcessor();
      final reading = processor.addSample(
        timestampMs: 1000,
        redMean: 40,
        fingerDetected: false,
      );

      expect(reading.quality, PpgSignalQuality.waitingForFinger);
      expect(reading.bpm, isNull);
      expect(reading.progress, 0.0);
    });

    test('detects synthetic 75 BPM and 120 BPM PPG waveforms within +-3 BPM', () {
      for (final targetBpm in [75, 120]) {
        final processor = PpgHeartRateProcessor();
        final freqHz = targetBpm / 60.0;
        PpgReading? lastReading;

        // 20 Hz for 6 seconds = 120 samples
        for (var i = 0; i <= 120; i++) {
          final tMs = i * 50;
          final tSec = tMs / 1000.0;
          final red = 180.0 + 6.0 * math.sin(2 * math.pi * freqHz * tSec);
          lastReading = processor.addSample(
            timestampMs: tMs,
            redMean: red,
            fingerDetected: true,
          );
        }

        expect(lastReading, isNotNull);
        expect(lastReading!.quality, PpgSignalQuality.good);
        expect(lastReading.bpm, isNotNull);
        expect((lastReading.bpm! - targetBpm).abs(), lessThanOrEqualTo(3));
      }
    });
  });

  group('TapPulseCalculator & HeartRateMeasureSheet', () {
    test('computes ~120 BPM from 500ms tap intervals and resets after >3s gap', () {
      final calc = TapPulseCalculator();
      expect(calc.recordTap(1000).bpm, isNull);
      expect(calc.recordTap(1500).bpm, isNull);

      final third = calc.recordTap(2000);
      expect(third.bpm, 120);
      expect(third.beats, 3);

      // Pause > 3s resets tap history
      final afterGap = calc.recordTap(6000);
      expect(afterGap.bpm, isNull);
      expect(afterGap.beats, 1);
    });

    testWidgets(
      'showHeartRateMeasureSheet switches to Tap Pulse and confirms measured BPM',
      (tester) async {
        ({int bpm, HeartRateSource source})? measured;
        var fakeTime = DateTime(2026, 6, 17, 7, 0, 0);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    measured = await showHeartRateMeasureSheet(
                      context,
                      enableCamera: false,
                      now: () => fakeTime,
                    );
                  },
                  child: const Text('Measure'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Measure'));
        await tester.pumpAndSettle();

        expect(
          find.text('Camera unavailable on this device. Use Tap-to-Measure instead.'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('hr_tab_tap')));
        await tester.pumpAndSettle();

        final tapBtn = find.byKey(const Key('tap_pulse_button'));
        for (var i = 0; i < 4; i++) {
          await tester.tap(tapBtn);
          fakeTime = fakeTime.add(const Duration(milliseconds: 500));
          await tester.pump();
        }

        final confirmBtn = find.byKey(const Key('confirm_measured_bpm_button'));
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(measured, isNotNull);
        expect(measured!.source, HeartRateSource.tapPulse);
        expect(measured!.bpm, inInclusiveRange(100, 140));
      },
    );
  });
}
