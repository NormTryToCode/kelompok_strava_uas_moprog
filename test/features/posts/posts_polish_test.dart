import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/feed_posts_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/models/feed_post.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/post_store.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/widgets/home_posts_section.dart';

void main() {
  test('toggleLike tracks likes independently per userId', () async {
    final post = FeedPost(
      id: 'p1',
      authorId: 'owner_uid',
      authorName: 'Angga',
      title: 'Tempo Run',
      caption: 'Solid pace today',
      createdAt: DateTime(2026, 12, 1, 7, 0),
    );
    final container = ProviderContainer(
      overrides: [
        postStoreProvider.overrideWithValue(MemoryPostStore([post])),
      ],
    );
    addTearDown(container.dispose);
    await container.read(feedPostsProvider.notifier).load();

    await container
        .read(feedPostsProvider.notifier)
        .toggleLike('p1', userId: 'uid_a');
    await container
        .read(feedPostsProvider.notifier)
        .toggleLike('p1', userId: 'uid_b');

    var current = container.read(feedPostsProvider).first;
    expect(current.likes, 2);
    expect(current.isLikedBy('uid_a'), isTrue);
    expect(current.isLikedBy('uid_b'), isTrue);

    await container
        .read(feedPostsProvider.notifier)
        .toggleLike('p1', userId: 'uid_a');

    current = container.read(feedPostsProvider).first;
    expect(current.likes, 1);
    expect(current.isLikedBy('uid_a'), isFalse);
    expect(current.isLikedBy('uid_b'), isTrue);
  });

  test('remove blocks non-author requester and allows owner', () async {
    final post = FeedPost(
      id: 'p1',
      authorId: 'owner_uid',
      authorName: 'Angga',
      title: 'Morning Loop',
      caption: 'Easy recovery run',
      createdAt: DateTime(2026, 12, 1, 7, 0),
    );
    final container = ProviderContainer(
      overrides: [
        postStoreProvider.overrideWithValue(MemoryPostStore([post])),
      ],
    );
    addTearDown(container.dispose);
    await container.read(feedPostsProvider.notifier).load();

    await container
        .read(feedPostsProvider.notifier)
        .remove('p1', requesterId: 'intruder_uid');
    expect(container.read(feedPostsProvider), hasLength(1));

    await container
        .read(feedPostsProvider.notifier)
        .remove('p1', requesterId: 'owner_uid');
    expect(container.read(feedPostsProvider), isEmpty);
  });

  testWidgets('supports category filter chips and owner-only post editing', (
    tester,
  ) async {
    final ownPost = FeedPost(
      id: 'p1',
      authorId: defaultStorageUserId,
      authorName: 'Angga',
      title: 'Morning 5K',
      caption: 'Warmup around GBK',
      tag: 'Running',
      likes: 3,
      createdAt: DateTime(2026, 12, 1, 7, 0),
    );
    final otherPost = FeedPost(
      id: 'p2',
      authorId: 'other_uid',
      authorName: 'Cake',
      title: 'Trail Climb',
      caption: 'Sentul hills',
      tag: 'Trail',
      createdAt: DateTime(2026, 12, 1, 6, 0),
    );

    final container = ProviderContainer(
      overrides: [
        postStoreProvider.overrideWithValue(
          MemoryPostStore([ownPost, otherPost]),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(feedPostsProvider.notifier).load();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: HomePostsSection()),
          ),
        ),
      ),
    );

    expect(find.byTooltip('Edit Morning 5K'), findsOneWidget);
    expect(find.byTooltip('Edit Trail Climb'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Cycling'));
    await tester.pumpAndSettle();
    expect(find.text('No Cycling posts yet'), findsOneWidget);

    await tester.tap(find.text('Show all posts'));
    await tester.pumpAndSettle();
    expect(find.text('Morning 5K'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit Morning 5K'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Post'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Updated 10K');
    await tester.scrollUntilVisible(
      find.text('Save Changes'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Updated 10K'), findsOneWidget);
    expect(find.text('3 likes'), findsOneWidget);
  });
}
