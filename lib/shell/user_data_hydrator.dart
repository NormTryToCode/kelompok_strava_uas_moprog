import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/badges/data/badge_firestore_seeder.dart';
import 'package:kelompok_strava_uas_moprog/features/notifications/notification_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/feed_posts_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/search/joined_clubs_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/search/search_history_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_provider.dart';
import 'package:kelompok_strava_uas_moprog/shared/providers/follow_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';

final userDataHydratorProvider = Provider<Future<void> Function()>((ref) {
  return () => Future.wait([
        BadgeFirestoreSeeder.ensureSeeded(),
        ref.read(followProvider.notifier).load(),
        ref.read(searchHistoryProvider.notifier).load(),
        ref.read(notificationsProvider.notifier).load(),
        ref.read(settingsProvider.notifier).load(),
        ref.read(activityProvider.notifier).load(),
        ref.read(joinedClubsProvider.notifier).load(),
        ref.read(feedPostsProvider.notifier).load(),
        ref.read(recordedActivitiesProvider.notifier).load(),
        ref.read(gearListProvider.notifier).load(),
      ]);
});