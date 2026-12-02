import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/public_athlete_profile_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';

void main() {
  RecordedActivityModel buildActivity({
    required String id,
    required String userId,
    required String title,
    ActivityVisibility visibility = ActivityVisibility.everyone,
  }) {
    final start = DateTime(2026, 12, 2, 7, 0);
    return RecordedActivityModel(
      id: id,
      userId: userId,
      sportName: 'Run',
      title: title,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 25)),
      movingTime: const Duration(minutes: 25),
      elapsedTime: const Duration(minutes: 26),
      distanceKm: 4.8,
      visibility: visibility,
    );
  }

  group('Multi-account activity visibility & store isolation', () {
    test('isVisibleTo enforces everyone, followers, and onlyYou rules', () {
      final everyoneAct = buildActivity(
        id: 'a1',
        userId: 'user_a',
        title: 'Public Run',
        visibility: ActivityVisibility.everyone,
      );
      final followersAct = buildActivity(
        id: 'a2',
        userId: 'user_a',
        title: 'Followers Run',
        visibility: ActivityVisibility.followers,
      );
      final privateAct = buildActivity(
        id: 'a3',
        userId: 'user_a',
        title: 'Private Run',
        visibility: ActivityVisibility.onlyYou,
      );

      expect(everyoneAct.isVisibleTo(viewerUid: 'user_b'), isTrue);
      expect(
        followersAct.isVisibleTo(viewerUid: 'user_b', isFollowingOwner: false),
        isFalse,
      );
      expect(
        followersAct.isVisibleTo(viewerUid: 'user_b', isFollowingOwner: true),
        isTrue,
      );
      expect(privateAct.isVisibleTo(viewerUid: 'user_b'), isFalse);
      expect(privateAct.isVisibleTo(viewerUid: 'user_a'), isTrue);
    });

    test('readByUser isolates userId and filters private activities when publicOnly=true', () async {
      final store = MemoryRecordedActivityStore([
        buildActivity(
          id: 'pub-a',
          userId: 'user_a',
          title: 'A Public',
          visibility: ActivityVisibility.everyone,
        ),
        buildActivity(
          id: 'priv-a',
          userId: 'user_a',
          title: 'A Private',
          visibility: ActivityVisibility.onlyYou,
        ),
        buildActivity(
          id: 'pub-b',
          userId: 'user_b',
          title: 'B Public',
          visibility: ActivityVisibility.everyone,
        ),
      ]);

      final aPublic = await store.readByUser('user_a', publicOnly: true);
      expect(aPublic.map((e) => e.id).toList(), ['pub-a']);

      final bPublic = await store.readByUser('user_b', publicOnly: true);
      expect(bPublic.map((e) => e.id).toList(), ['pub-b']);
    });
  });

  testWidgets(
    'PublicAthleteProfilePage shows only public activities and opens read-only ActivityReviewPage',
    (tester) async {
      final store = MemoryRecordedActivityStore([
        buildActivity(
          id: 'pub-a',
          userId: 'user_a',
          title: 'Public Tempo Run',
          visibility: ActivityVisibility.everyone,
        ),
        buildActivity(
          id: 'priv-a',
          userId: 'user_a',
          title: 'Secret Workout',
          visibility: ActivityVisibility.onlyYou,
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recordedActivityStoreProvider.overrideWithValue(store),
          ],
          child: const MaterialApp(
            home: PublicAthleteProfilePage(
              userId: 'user_a',
              displayName: 'Alex Runner',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Alex Runner'), findsNWidgets(2));
      expect(find.text('Public Tempo Run'), findsOneWidget);
      expect(find.text('Secret Workout'), findsNothing);

      await tester.tap(find.byKey(const Key('public_activity_card_pub-a')));
      await tester.pumpAndSettle();

      expect(find.byType(ActivityReviewPage), findsOneWidget);
      // Read-only viewer should not see owner edit/delete popup menu
      expect(find.byIcon(Icons.more_vert), findsNothing);
    },
  );
}
