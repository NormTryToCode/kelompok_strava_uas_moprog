import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_store.dart';
import 'package:kelompok_strava_uas_moprog/features/home/data/daily_challenge_target_data.dart';
import 'package:kelompok_strava_uas_moprog/features/home/widgets/daily_challenges_widget.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/feed_posts_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/models/feed_post.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/post_store.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/overview/providers/profile_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';

class _InMemoryPostStore implements PostStore {
  final List<FeedPost> _posts = [];

  @override
  Future<List<FeedPost>> readAll() async => List.of(_posts);

  @override
  Future<void> remove(String id) async {
    _posts.removeWhere((p) => p.id == id);
  }

  @override
  Future<void> save(FeedPost post) async {
    _posts.removeWhere((p) => p.id == post.id);
    _posts.insert(0, post);
  }
}

void main() {
  group('DailyChallengeSpec sport-matched progress', () {
    test('counts only today activities matching challenge sport', () {
      const runChallenge = DailyChallengeSpec(
        title: 'Run 5 km',
        sportName: 'Run',
        matchingSports: {'run', 'trail run', 'virtual run'},
        targetDistanceKm: 5.0,
      );

      final now = DateTime(2026, 12, 2, 10, 0);
      final yesterday = DateTime(2026, 12, 1, 10, 0);

      final activities = [
        RecordedActivityModel(
          id: 'run-today',
          sportName: 'Run',
          startedAt: now,
          endedAt: now.add(const Duration(minutes: 15)),
          movingTime: const Duration(minutes: 15),
          elapsedTime: const Duration(minutes: 15),
          distanceKm: 2.4,
        ),
        RecordedActivityModel(
          id: 'trail-today',
          sportName: 'Trail Run',
          startedAt: now,
          endedAt: now.add(const Duration(minutes: 10)),
          movingTime: const Duration(minutes: 10),
          elapsedTime: const Duration(minutes: 10),
          distanceKm: 1.6,
        ),
        RecordedActivityModel(
          id: 'ride-today',
          sportName: 'Ride',
          startedAt: now,
          endedAt: now.add(const Duration(minutes: 30)),
          movingTime: const Duration(minutes: 30),
          elapsedTime: const Duration(minutes: 30),
          distanceKm: 12.0,
        ),
        RecordedActivityModel(
          id: 'run-yesterday',
          sportName: 'Run',
          startedAt: yesterday,
          endedAt: yesterday.add(const Duration(minutes: 25)),
          movingTime: const Duration(minutes: 25),
          elapsedTime: const Duration(minutes: 25),
          distanceKm: 5.0,
        ),
      ];

      expect(
        runChallenge.computeTodayProgressKm(activities, now: now),
        closeTo(4.0, 0.001),
      );
    });
  });

  group('RecordedActivitiesNotifier Home & Profile sync', () {
    test('mirrors to activityProvider, feedPostsProvider, and Profile counts', () async {
      final postStore = _InMemoryPostStore();
      final container = ProviderContainer(
        overrides: [
          recordedActivityStoreProvider.overrideWithValue(
            MemoryRecordedActivityStore(),
          ),
          activityStoreProvider.overrideWithValue(MemoryActivityStore()),
          postStoreProvider.overrideWithValue(postStore),
        ],
      );
      addTearDown(container.dispose);

      final now = DateTime.now();
      final visibleRun = RecordedActivityModel(
        id: 'sync-1',
        sportName: 'Run',
        title: 'Synced Morning Run',
        startedAt: now,
        endedAt: now.add(const Duration(minutes: 20)),
        movingTime: const Duration(minutes: 20),
        elapsedTime: const Duration(minutes: 20),
        distanceKm: 3.5,
      );

      final mutedRun = RecordedActivityModel(
        id: 'sync-2',
        sportName: 'Run',
        title: 'Private Treadmill',
        startedAt: now,
        endedAt: now.add(const Duration(minutes: 15)),
        movingTime: const Duration(minutes: 15),
        elapsedTime: const Duration(minutes: 15),
        distanceKm: 2.0,
        muteFromFeeds: true,
      );

      await container
          .read(recordedActivitiesProvider.notifier)
          .saveActivity(visibleRun);
      await container
          .read(recordedActivitiesProvider.notifier)
          .saveActivity(mutedRun);

      expect(container.read(activityProvider).items.length, 2);
      expect(container.read(feedPostsProvider).length, 1);
      expect(container.read(feedPostsProvider).first.id, 'rec_sync-1');
      expect(container.read(feedPostsProvider).first.title, 'Synced Morning Run');
      expect(container.read(totalActivitiesCountProvider), 2);
      expect(container.read(runSessionsProvider), 2);
    });
  });

  testWidgets(
    'DailyChallengeWidget reflects live recorded progress for today matching sport',
    (tester) async {
      final todayChallenge = getTodayDailyChallenge();
      final now = DateTime.now();
      final matching = RecordedActivityModel(
        id: 'dc-1',
        sportName: todayChallenge.sportName,
        title: 'Challenge Effort',
        startedAt: now,
        endedAt: now.add(const Duration(minutes: 12)),
        movingTime: const Duration(minutes: 12),
        elapsedTime: const Duration(minutes: 12),
        distanceKm: 1.5,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recordedActivityStoreProvider.overrideWithValue(
              MemoryRecordedActivityStore([matching]),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: DailyChallengeWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Load recorded activities into provider and rebuild
      final container = ProviderScope.containerOf(
        tester.element(find.byType(DailyChallengeWidget)),
      );
      await container.read(recordedActivitiesProvider.notifier).load();
      await tester.pumpAndSettle();

      expect(find.text(todayChallenge.title), findsOneWidget);
      expect(
        find.text(
          '1.5 / ${todayChallenge.targetDistanceKm.toStringAsFixed(1)} km',
        ),
        findsOneWidget,
      );
    },
  );
}
