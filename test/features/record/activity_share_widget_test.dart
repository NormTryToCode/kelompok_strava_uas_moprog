import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_share_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/activity_share_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_body_map.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/share_route_mini_painter.dart';

class _SpyActivityShareService extends ActivityShareService {
  final Uint8List fakePng = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3, 4]);

  int captureCount = 0;
  Uint8List? copiedPng;
  Uint8List? savedPng;
  Uint8List? sharedPng;
  String? sharedPackage;
  String? sharedActivityName;
  String? sharedCaption;

  @override
  Future<List<ActivityShareTarget>> getInstalledImageTargets() async {
    return [
      ActivityShareTarget(
        label: 'Signal',
        packageName: 'org.thoughtcrime.securesms',
        activityName: 'org.thoughtcrime.securesms.ShareActivity',
        iconBytes: Uint8List(0),
      ),
    ];
  }

  @override
  Future<Uint8List?> captureTemplatePng(
    GlobalKey repaintKey, {
    double pixelRatio = 3.0,
  }) async {
    captureCount += 1;
    return fakePng;
  }

  @override
  Future<bool> copyTemplateImageToClipboard({
    required Uint8List pngBytes,
    required String activityId,
    required String variantSlug,
  }) async {
    copiedPng = pngBytes;
    return true;
  }

  @override
  Future<String?> saveTemplateToGallery({
    required Uint8List pngBytes,
    required String activityId,
    required String variantSlug,
  }) async {
    savedPng = pngBytes;
    return '/storage/Pictures/Stride/stride_${activityId}_$variantSlug.png';
  }

  @override
  Future<bool> shareTemplateImage({
    required Uint8List pngBytes,
    required String activityId,
    required String variantSlug,
    required String caption,
    required String subject,
    String? androidPackageName,
    String? androidActivityName,
  }) async {
    sharedPng = pngBytes;
    sharedPackage = androidPackageName;
    sharedActivityName = androidActivityName;
    sharedCaption = caption;
    return true;
  }
}

void main() {
  group('ActivitySharePage template image export tests', () {
    testWidgets(
      'GPS activity renders ShareRouteMiniMap, toggles options, and exports PNG on Copy sticker, Save, and Instagram Stories',
      (tester) async {
        final spy = _SpyActivityShareService();
        final start = DateTime(2026, 6, 17, 7);
        final gpsActivity = RecordedActivityModel(
          id: 'run-share-1',
          sportName: 'Run',
          title: 'Sunrise Tempo',
          startedAt: start,
          endedAt: start.add(const Duration(minutes: 25)),
          movingTime: const Duration(minutes: 25),
          elapsedTime: const Duration(minutes: 25),
          distanceKm: 5.0,
          elevationGainM: 35,
          routePoints: [
            TrackPoint(
              lat: -6.2088,
              lng: 106.8456,
              elevationM: 20,
              timestamp: start,
              distanceKm: 0,
              speedKmh: 12,
              paceMinPerKm: 5,
              powerWatts: 220,
              cadenceSpm: 170,
            ),
            TrackPoint(
              lat: -6.2040,
              lng: 106.8490,
              elevationM: 35,
              timestamp: start.add(const Duration(minutes: 25)),
              distanceKm: 5.0,
              speedKmh: 12,
              paceMinPerKm: 5,
              powerWatts: 220,
              cadenceSpm: 170,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ActivitySharePage(
              activity: gpsActivity,
              shareService: spy,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ShareRouteMiniMap), findsWidgets);
        expect(find.byKey(const Key('share_route_mini_paint')), findsWidgets);

        // Toggle Show Route off and back on
        await tester.tap(find.byKey(const Key('share_toggle_visual')));
        await tester.pumpAndSettle();
        expect(find.byType(ShareRouteMiniMap), findsNothing);

        await tester.tap(find.byKey(const Key('share_toggle_visual')));
        await tester.pumpAndSettle();
        expect(find.byType(ShareRouteMiniMap), findsWidgets);

        // Copy sticker copies rendered PNG image to clipboard
        await tester.tap(find.text('Copy sticker'));
        await tester.pumpAndSettle();
        expect(spy.copiedPng, spy.fakePng);
        expect(
          find.text('Template image copied to clipboard — ready to paste!'),
          findsOneWidget,
        );
        ScaffoldMessenger.of(
          tester.element(find.byType(ActivitySharePage)),
        ).hideCurrentSnackBar();
        await tester.pumpAndSettle();

        // Save exports rendered PNG image to gallery
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(spy.savedPng, spy.fakePng);
        expect(
          find.text('Saved "Neon Glow" template image to gallery.'),
          findsOneWidget,
        );
        ScaffoldMessenger.of(
          tester.element(find.byType(ActivitySharePage)),
        ).hideCurrentSnackBar();
        await tester.pumpAndSettle();

        // More -> Instagram Stories shares rendered PNG image to Instagram package
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Instagram\nStories'));
        await tester.pumpAndSettle();

        expect(spy.sharedPng, spy.fakePng);
        expect(spy.sharedPackage, 'com.instagram.android');
        expect(spy.sharedCaption, contains('Distance: 5.00 km'));
      },
    );

    testWidgets(
      'Strength activity renders MuscleBodyMap inside ActivitySharePage',
      (tester) async {
        final spy = _SpyActivityShareService();
        final start = DateTime(2026, 6, 17, 7);
        final strengthActivity = RecordedActivityModel(
          id: 'str-share-1',
          sportName: 'Weight Training',
          title: 'Upper Hypertrophy',
          startedAt: start,
          endedAt: start.add(const Duration(minutes: 30)),
          movingTime: const Duration(minutes: 30),
          elapsedTime: const Duration(minutes: 30),
          distanceKm: 0,
          avgHeartRateBpm: 136,
          maxHeartRateBpm: 162,
          calories: 255,
          trainedMuscles: const ['Chest', 'Shoulders', 'Triceps'],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ActivitySharePage(
              activity: strengthActivity,
              shareService: spy,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MuscleBodyMap), findsWidgets);
        expect(find.text('Show Muscles'), findsOneWidget);
        expect(find.text('Avg HR'), findsWidgets);
      },
    );

    testWidgets(
      'Share via grid has zero bottom overflow on narrow 320x640 screen',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final spy = _SpyActivityShareService();
        final start = DateTime(2026, 6, 17, 7);
        final gpsActivity = RecordedActivityModel(
          id: 'narrow-share-1',
          sportName: 'Run',
          title: 'Narrow Screen Test',
          startedAt: start,
          endedAt: start.add(const Duration(minutes: 20)),
          movingTime: const Duration(minutes: 20),
          elapsedTime: const Duration(minutes: 20),
          distanceKm: 3.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ActivitySharePage(
              activity: gpsActivity,
              shareService: spy,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();

        expect(find.text('Share via'), findsOneWidget);
        expect(find.text('INSTALLED APPS'), findsOneWidget);
        expect(find.text('Signal'), findsOneWidget);
        expect(find.text('WhatsApp'), findsOneWidget);
        expect(find.text('Telegram'), findsOneWidget);
        expect(find.text('Instagram\nStories'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('WhatsApp'));
        await tester.pumpAndSettle();
        expect(spy.sharedPackage, 'com.whatsapp');
        expect(spy.sharedPng, spy.fakePng);

        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('installed_app_org.thoughtcrime.securesms')));
        await tester.pumpAndSettle();
        expect(spy.sharedPackage, 'org.thoughtcrime.securesms');
        expect(
          spy.sharedActivityName,
          'org.thoughtcrime.securesms.ShareActivity',
        );
      },
    );
  });
}
