import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_share_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_link_codec.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/shared_activity_preview_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  RecordedActivityModel buildRun({
    String id = 'act-1',
    String title = 'Morning Run',
    double distanceKm = 5.4,
  }) {
    final start = DateTime(2026, 12, 2, 6, 30);
    return RecordedActivityModel(
      id: id,
      sportName: 'Run',
      title: title,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 28)),
      movingTime: const Duration(minutes: 28),
      elapsedTime: const Duration(minutes: 29),
      distanceKm: distanceKm,
      elevationGainM: 42,
      calories: 360,
      avgHeartRateBpm: 154,
      maxHeartRateBpm: 174,
      routePoints: [
        TrackPoint(
          lat: -6.175,
          lng: 106.827,
          elevationM: 10,
          timestamp: start,
          distanceKm: 0,
          speedKmh: 11,
          paceMinPerKm: 5.4,
          powerWatts: 220,
          cadenceSpm: 170,
        ),
        TrackPoint(
          lat: -6.171,
          lng: 106.831,
          elevationM: 15,
          timestamp: start.add(const Duration(minutes: 14)),
          distanceKm: distanceKm,
          speedKmh: 11.5,
          paceMinPerKm: 5.2,
          powerWatts: 230,
          cadenceSpm: 172,
        ),
      ],
    );
  }

  testWidgets(
    'ActivitySharePage opens SharedActivityPreviewPage, copies URL, and decodes friend link',
    (tester) async {
      String? copiedClipboardText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedClipboardText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final activity = buildRun();

      await tester.pumpWidget(
        MaterialApp(home: ActivitySharePage(activity: activity)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('preview_share_link_button')));
      await tester.pumpAndSettle();

      expect(find.byType(SharedActivityPreviewPage), findsOneWidget);
      final urlFinder = find.byKey(const Key('share_preview_url_text'));
      expect(urlFinder, findsOneWidget);
      final urlText = tester.widget<SelectableText>(urlFinder).data ?? '';
      expect(
        urlText,
        startsWith(
          'https://normtrytocode.github.io/kelompok_strava_uas_moprog/#a=',
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('preview_copy_link_button')),
      );
      await tester.tap(find.byKey(const Key('preview_copy_link_button')));
      await tester.pump();
      expect(copiedClipboardText, equals(urlText));

      // Decode a friend's shared link
      final friendActivity = buildRun(
        id: 'friend-ride-99',
        title: 'Friend Sunset Ride',
        distanceKm: 18.75,
      );
      final friendUrl = ActivityShareLinkCodec.buildShareUrl(
        friendActivity,
        templateType: ActivityShareTemplateType.stickerMinimal,
      );

      await tester.ensureVisible(
        find.byKey(const Key('decode_share_link_input')),
      );
      await tester.enterText(
        find.byKey(const Key('decode_share_link_input')),
        friendUrl,
      );
      await tester.ensureVisible(
        find.byKey(const Key('decode_share_link_button')),
      );
      await tester.tap(find.byKey(const Key('decode_share_link_button')));
      await tester.pumpAndSettle();

      expect(find.text('Friend Sunset Ride'), findsOneWidget);
    },
  );
}
