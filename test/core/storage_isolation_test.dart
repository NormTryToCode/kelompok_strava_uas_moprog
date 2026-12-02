import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_store.dart';
import 'package:kelompok_strava_uas_moprog/features/notifications/models/notification_item.dart';
import 'package:kelompok_strava_uas_moprog/features/notifications/notification_store.dart';
import 'package:kelompok_strava_uas_moprog/features/search/joined_clubs_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/search/search_history_store.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_store.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_store.dart';

void main() {
  test(
    'FirestoreActivityStore isolates empty remote user from local fallback',
    () async {
      final fallback = MemoryActivityStore('[{"id":"a1"}]');

      final onlineStore = FirestoreActivityStore(
        fallback: fallback,
        readAll: (_) async => const [],
        userId: () => 'new_user_uid',
      );
      expect(await onlineStore.read(), isNull);

      final offlineStore = FirestoreActivityStore(
        fallback: fallback,
        readAll: (_) async => throw Exception('offline'),
        userId: () => 'new_user_uid',
      );
      expect(await offlineStore.read(), '[{"id":"a1"}]');
    },
  );

  test('FirestoreFollowStore only uses fallback on remote failure', () async {
    final fallback = MemoryFollowStore({'athlete_1'});

    final onlineStore = FirestoreFollowStore(
      fallback: fallback,
      readAll: (_) async => const [],
      userId: () => 'new_user_uid',
    );
    expect(await onlineStore.read(), isEmpty);

    final offlineStore = FirestoreFollowStore(
      fallback: fallback,
      readAll: (_) async => throw Exception('offline'),
      userId: () => 'new_user_uid',
    );
    expect(await offlineStore.read(), {'athlete_1'});
  });

  test(
    'FirestoreNotificationStore isolates new account notifications',
    () async {
      final sample = NotificationItem(
        id: 'n1',
        title: 'Old account alert',
        body: 'Should not leak',
        createdAt: DateTime(2026, 12, 1),
      );
      final fallback = MemoryNotificationStore([sample]);

      final onlineStore = FirestoreNotificationStore(
        fallback: fallback,
        readAll: (_) async => const [],
        userId: () => 'new_user_uid',
      );
      expect(await onlineStore.read(), isEmpty);

      final offlineStore = FirestoreNotificationStore(
        fallback: fallback,
        readAll: (_) async => throw Exception('offline'),
        userId: () => 'new_user_uid',
      );
      expect((await offlineStore.read())?.length, 1);
    },
  );

  test(
    'FirestoreSearchHistoryStore and FirestoreJoinedClubsStore isolate data',
    () async {
      final historyFallback = MemorySearchHistoryStore(['jakarta']);
      final onlineHistory = FirestoreSearchHistoryStore(
        fallback: historyFallback,
        readAll: (_) async => const [],
        userId: () => 'new_user_uid',
      );
      expect(await onlineHistory.read(), isEmpty);

      final clubsFallback = MemoryJoinedClubsStore({'club_1'});
      final onlineClubs = FirestoreJoinedClubsStore(
        fallback: clubsFallback,
        readAll: (_) async => const [],
        userId: () => 'new_user_uid',
      );
      expect(await onlineClubs.read(), isEmpty);
    },
  );

  test(
    'FirestoreSettingsStore resets cache on user switch without leaking',
    () async {
      final fallback = MemorySettingsStore();
      await fallback.writeString('distance_unit', 'miles');

      var activeUid = 'user_a';
      final store = FirestoreSettingsStore(
        fallback: fallback,
        readAll: (_) async => [
          {'id': 'user_a', 'distance_unit': 'miles'},
        ],
        userId: () => activeUid,
      );

      expect(await store.readString('distance_unit'), 'miles');

      activeUid = 'user_b';
      expect(await store.readString('distance_unit'), isNull);
    },
  );
}
