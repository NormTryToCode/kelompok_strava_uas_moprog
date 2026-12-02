import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/activity_share_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const activityChannel = MethodChannel(
    'kelompok_strava_uas_moprog/activity_share',
  );
  const pathProviderChannel = MethodChannel(
    'plugins.flutter.io/path_provider',
  );

  late Directory tempRoot;
  final List<MethodCall> methodCalls = [];

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('stride_share_test_');
    methodCalls.clear();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          return tempRoot.path;
        });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(activityChannel, (call) async {
          methodCalls.add(call);
          if (call.method == 'copyImageToClipboard') return true;
          if (call.method == 'saveImageToGallery') {
            return 'content://media/external/images/media/42';
          }
          if (call.method == 'getImageShareTargets') {
            return [
              {
                'label': 'WhatsApp',
                'packageName': 'com.whatsapp',
                'activityName': 'com.whatsapp.ContactPicker',
                'icon': Uint8List(0),
              },
            ];
          }
          return false;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(activityChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  group('ActivityShareFormatter & ActivityShareService', () {
    test('buildCaption formats GPS and Strength summaries distinctly', () {
      final start = DateTime(2026, 6, 17, 7);
      final gps = RecordedActivityModel(
        id: 'gps-1',
        sportName: 'Run',
        title: 'Morning Loop',
        startedAt: start,
        endedAt: start.add(const Duration(minutes: 25)),
        movingTime: const Duration(minutes: 25),
        elapsedTime: const Duration(minutes: 25),
        distanceKm: 5.25,
        elevationGainM: 42,
      );
      final gpsCaption = ActivityShareFormatter.buildCaption(gps);
      expect(gpsCaption, contains('Distance: 5.25 km'));
      expect(gpsCaption, contains('Elv gain: 42 m'));

      final strength = RecordedActivityModel(
        id: 'str-1',
        sportName: 'Weight Training',
        title: 'Push Session',
        startedAt: start,
        endedAt: start.add(const Duration(minutes: 30)),
        movingTime: const Duration(minutes: 30),
        elapsedTime: const Duration(minutes: 30),
        distanceKm: 0,
        avgHeartRateBpm: 132,
        maxHeartRateBpm: 158,
        calories: 240,
        trainedMuscles: const ['Chest', 'Shoulders'],
      );
      final strengthCaption = ActivityShareFormatter.buildCaption(strength);
      expect(strengthCaption, contains('Avg HR: 132 bpm'));
      expect(strengthCaption, contains('Muscles: Chest, Shoulders'));
      expect(strengthCaption, isNot(contains('Distance:')));
    });

    test('copyTemplateImageToClipboard and saveTemplateToGallery write PNG and call native channel', () async {
      final service = ActivityShareService();
      final fakePng = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);

      final copied = await service.copyTemplateImageToClipboard(
        pngBytes: fakePng,
        activityId: 'act-1',
        variantSlug: 'neon_glow',
      );
      expect(copied, isTrue);
      expect(methodCalls.last.method, 'copyImageToClipboard');
      final copiedPath =
          (methodCalls.last.arguments as Map)['imagePath'] as String;
      expect(File(copiedPath).existsSync(), isTrue);
      expect(File(copiedPath).readAsBytesSync(), fakePng);

      final savedUri = await service.saveTemplateToGallery(
        pngBytes: fakePng,
        activityId: 'act-1',
        variantSlug: 'neon_glow',
      );
      expect(savedUri, 'content://media/external/images/media/42');
      expect(methodCalls.last.method, 'saveImageToGallery');
      expect(
        (methodCalls.last.arguments as Map)['fileName'],
        'stride_act-1_neon_glow.png',
      );

      final targets = await service.getInstalledImageTargets();
      expect(targets.length, 1);
      expect(targets.first.label, 'WhatsApp');
      expect(targets.first.packageName, 'com.whatsapp');
      expect(targets.first.activityName, 'com.whatsapp.ContactPicker');
    });
  });
}
