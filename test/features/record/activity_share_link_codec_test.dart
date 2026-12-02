import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_link_codec.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/activity_share_link_service.dart';

void main() {
  RecordedActivityModel buildSampleRun({int pointCount = 40}) {
    final startedAt = DateTime(2026, 12, 2, 7, 30);
    final points = List.generate(
      pointCount,
      (i) => TrackPoint(
        lat: -6.175 + i * 0.001,
        lng: 106.827 + i * 0.001,
        elevationM: 12 + i.toDouble(),
        timestamp: startedAt.add(Duration(seconds: i * 10)),
        distanceKm: i * 0.15,
        speedKmh: 11.5,
        paceMinPerKm: 5.2,
        powerWatts: 240,
        cadenceSpm: 172,
      ),
    );
    return RecordedActivityModel(
      id: 'run-milestone-5',
      sportName: 'Run',
      title: 'Morning Tempo',
      startedAt: startedAt,
      endedAt: startedAt.add(const Duration(minutes: 32)),
      movingTime: const Duration(minutes: 32),
      elapsedTime: const Duration(minutes: 33),
      distanceKm: 6.24,
      elevationGainM: 48,
      calories: 412,
      avgHeartRateBpm: 156,
      maxHeartRateBpm: 178,
      routePoints: points,
    );
  }

  group('ActivityShareLinkCodec', () {
    test('round-trips run payload and downsamples route to <= 24 points', () {
      final activity = buildSampleRun(pointCount: 60);
      final url = ActivityShareLinkCodec.buildShareUrl(
        activity,
        templateType: ActivityShareTemplateType.featuredBanner,
      );

      expect(
        url,
        startsWith(
          'https://normtrytocode.github.io/kelompok_strava_uas_moprog/#a=',
        ),
      );
      expect(url.contains('stride.app'), isFalse);

      final decoded = ActivityShareLinkCodec.decodeUrl(url);
      expect(decoded, isNotNull);
      expect(decoded!.id, 'run-milestone-5');
      expect(decoded.title, 'Morning Tempo');
      expect(decoded.sportName, 'Run');
      expect(decoded.templateType, ActivityShareTemplateType.featuredBanner);
      expect(decoded.distanceKm, 6.24);
      expect(decoded.avgHeartRateBpm, 156);
      expect(decoded.routeCoords.length, 24);
      expect(decoded.routeCoords.first.first, closeTo(-6.175, 0.0001));
      expect(decoded.routeCoords.last.first, closeTo(-6.175 + 59 * 0.001, 0.0001));
    });

    test('decodes stride:// deep link and preserves strength muscles', () {
      final startedAt = DateTime(2026, 12, 2, 18, 0);
      final strength = RecordedActivityModel(
        id: 'lift-01',
        sportName: 'Weight Training',
        title: 'Push Day',
        startedAt: startedAt,
        endedAt: startedAt.add(const Duration(minutes: 45)),
        movingTime: const Duration(minutes: 45),
        elapsedTime: const Duration(minutes: 45),
        distanceKm: 0,
        calories: 320,
        trainedMuscles: const ['Chest', 'Shoulders', 'Triceps'],
      );

      final deepLink = ActivityShareLinkCodec.buildDeepLink(
        strength,
        templateType: ActivityShareTemplateType.obsidianCard,
      );

      expect(deepLink, startsWith('stride://activity/lift-01?a='));

      final decoded = ActivityShareLinkCodec.decodeUrl(deepLink);
      expect(decoded, isNotNull);
      expect(decoded!.isStrengthActivity, isTrue);
      expect(decoded.trainedMuscles, ['Chest', 'Shoulders', 'Triceps']);
      expect(decoded.templateType, ActivityShareTemplateType.obsidianCard);

      final model = decoded.toPreviewModel();
      expect(model.effectiveTitle, 'Push Day');
      expect(model.isStrengthActivity, isTrue);
      expect(model.trainedMuscles, ['Chest', 'Shoulders', 'Triceps']);
    });

    test('returns null on invalid or empty input', () {
      expect(ActivityShareLinkCodec.decodeUrl(''), isNull);
      expect(ActivityShareLinkCodec.decodeUrl('https://example.com/nope'), isNull);
      expect(ActivityShareLinkCodec.decodePayload('not-valid-base64!@#'), isNull);
    });
  });

  group('ActivityShareLinkService', () {
    test('returns stateless link gracefully when Firebase is uninitialized', () async {
      const service = ActivityShareLinkService();
      final result = await service.createShareableLink(
        buildSampleRun(pointCount: 5),
        templateType: ActivityShareTemplateType.neonGlow,
      );

      expect(
        result.shareUrl,
        startsWith(
          'https://normtrytocode.github.io/kelompok_strava_uas_moprog/#a=',
        ),
      );
      expect(result.deepLinkUrl, startsWith('stride://activity/run-milestone-5?a='));
      expect(result.syncedToCloud, isFalse);
    });
  });
}
