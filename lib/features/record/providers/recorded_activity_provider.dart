import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/models/manual_activity.dart';
import 'package:kelompok_strava_uas_moprog/features/home/providers/weekly_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/feed_posts_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/posts/models/feed_post.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/edit_profile/providers/athlete_profile_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/activity_streak_calculator.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';

final recordedActivityStoreProvider = Provider<RecordedActivityStore>((ref) {
  return FirestoreRecordedActivityStore();
});

final gearStoreProvider = Provider<GearStore>((ref) {
  return FirestoreGearStore();
});

class GearListNotifier extends Notifier<List<GearItem>> {
  GearStore get _store => ref.read(gearStoreProvider);

  @override
  List<GearItem> build() => const [];

  Future<void> load() async {
    try {
      state = await _store.readAll();
    } catch (_) {
      state = const [];
    }
  }

  Future<void> addGear(GearItem gear) async {
    final next = [gear, ...state.where((e) => e.id != gear.id)];
    state = List.unmodifiable(next);
    await _store.save(gear);
  }
}

final gearListProvider = NotifierProvider<GearListNotifier, List<GearItem>>(
  GearListNotifier.new,
);

class RecordedActivitiesNotifier extends Notifier<List<RecordedActivityModel>> {
  RecordedActivityStore get _store => ref.read(recordedActivityStoreProvider);

  @override
  List<RecordedActivityModel> build() => const [];

  Future<void> load() async {
    try {
      state = await _store.readAll();
    } catch (_) {
      state = const [];
    }
  }

  Future<RecordedActivityModel> saveActivity(
    RecordedActivityModel activity,
  ) async {
    var profileWeeklyStreak = 0;
    var profileDailyStreak = 0;
    try {
      final profileNotifier = ref.read(athleteProfileProvider.notifier);
      await profileNotifier.recordDailyStreak(date: activity.startedAt);
      final profile = ref.read(athleteProfileProvider);
      profileWeeklyStreak = profile.effectiveWeeklyStreak();
      profileDailyStreak = profile.effectiveStreak();
    } catch (_) {}

    final candidateNext = [
      activity,
      ...state.where((e) => e.id != activity.id),
    ];
    final streakSummary = ActivityStreakCalculator.compute(
      activities: candidateNext,
      profileWeeklyStreak: profileWeeklyStreak,
      profileDailyStreak: profileDailyStreak,
    );
    final effectiveWeeks = streakSummary.weeklyStreak > 0
        ? streakSummary.weeklyStreak
        : activity.streakWeeks;
    final uid = resolveStorageUserId();
    final withOwner = activity.userId.isEmpty
        ? activity.copyWith(userId: uid)
        : activity;
    final persisted = withOwner.streakWeeks == effectiveWeeks
        ? withOwner
        : withOwner.copyWith(streakWeeks: effectiveWeeks);

    final next = [persisted, ...state.where((e) => e.id != persisted.id)];
    state = List.unmodifiable(next);
    await _store.save(persisted);

    try {
      if (!ref.read(activityProvider).isLoaded) {
        await ref.read(activityProvider.notifier).load();
      }
      final type = ActivityType.values.firstWhere(
        (t) => t.label.toLowerCase() == persisted.sportName.toLowerCase(),
        orElse: () => ActivityType.workout,
      );
      await ref
          .read(activityProvider.notifier)
          .add(
            ManualActivity(
              id: persisted.id,
              title: persisted.effectiveTitle,
              type: type,
              date: persisted.startedAt,
              duration: persisted.movingTime,
              distanceKm: persisted.distanceKm,
              notes: persisted.description,
            ),
          );
    } catch (_) {}

    try {
      await ref
          .read(weeklyActivityProvider.notifier)
          .addRecordedActivity(
            distanceKm: persisted.distanceKm,
            calories: persisted.calories,
            steps: (persisted.distanceKm * 1300).round(),
            date: persisted.startedAt,
          );
    } catch (_) {}

    if (!persisted.muteFromFeeds &&
        persisted.visibility != ActivityVisibility.onlyYou) {
      try {
        var authorName = '';
        try {
          authorName = ref.read(athleteProfileProvider).fullName.trim();
        } catch (_) {}
        final lowerSport = persisted.sportName.toLowerCase();
        final tag = persisted.isStrengthActivity
            ? 'Workout'
            : (lowerSport.contains('ride') || lowerSport.contains('cycl'))
            ? 'Cycling'
            : (lowerSport.contains('trail')
                  ? 'Trail'
                  : (lowerSport.contains('run') || lowerSport.contains('walk'))
                  ? 'Running'
                  : 'Workout');
        await ref
            .read(feedPostsProvider.notifier)
            .create(
              FeedPost(
                id: 'rec_${persisted.id}',
                authorId: resolveStorageUserId(),
                authorName: authorName.isEmpty ? 'Stride Athlete' : authorName,
                title: persisted.effectiveTitle,
                caption: ActivityShareFormatter.buildCaption(persisted),
                tag: tag,
                imagePath: persisted.mediaPaths.isNotEmpty
                    ? persisted.mediaPaths.first
                    : null,
                createdAt: persisted.startedAt,
              ),
            );
      } catch (_) {}
    }

    return persisted;
  }

  Future<void> updateActivity(RecordedActivityModel activity) async {
    final next = [
      for (final item in state)
        if (item.id == activity.id) activity else item,
    ];
    if (!next.any((e) => e.id == activity.id)) {
      next.insert(0, activity);
    }
    state = List.unmodifiable(next);
    await _store.save(activity);
  }

  Future<void> deleteActivity(String id) async {
    state = List.unmodifiable(state.where((e) => e.id != id).toList());
    await _store.delete(id);
    try {
      await ref.read(activityProvider.notifier).remove(id);
    } catch (_) {}
    try {
      await ref.read(feedPostsProvider.notifier).remove('rec_$id');
    } catch (_) {}
  }

  Future<void> addComment(String activityId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final current = byId(activityId);
    if (current == null) return;
    final comment = ActivityComment(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      author: 'You',
      text: trimmed,
      createdAt: DateTime.now(),
    );
    await updateActivity(
      current.copyWith(comments: [...current.comments, comment]),
    );
  }

  RecordedActivityModel? byId(String id) {
    for (final item in state) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<RecordedActivityModel?> fetchById(String id) async {
    final local = byId(id);
    if (local != null) return local;
    try {
      return await _store.readById(id);
    } catch (_) {
      return null;
    }
  }

  Future<List<RecordedActivityModel>> fetchPublicByUser(
    String targetUid, {
    bool isFollowing = false,
  }) async {
    try {
      return await _store.readByUser(
        targetUid,
        publicOnly: true,
        isFollowing: isFollowing,
      );
    } catch (_) {
      return const [];
    }
  }
}

final recordedActivitiesProvider =
    NotifierProvider<RecordedActivitiesNotifier, List<RecordedActivityModel>>(
      RecordedActivitiesNotifier.new,
    );

final recordProfileStreakProvider =
    Provider<({int weeklyStreak, int dailyStreak})>((ref) {
      try {
        final profile = ref.watch(athleteProfileProvider);
        return (
          weeklyStreak: profile.effectiveWeeklyStreak(),
          dailyStreak: profile.effectiveStreak(),
        );
      } catch (_) {
        return (weeklyStreak: 0, dailyStreak: 0);
      }
    });

final recordStreakProvider = Provider<ActivityStreakSummary>((ref) {
  final activities = ref.watch(recordedActivitiesProvider);
  final profileStreak = ref.watch(recordProfileStreakProvider);
  return ActivityStreakCalculator.compute(
    activities: activities,
    profileWeeklyStreak: profileStreak.weeklyStreak,
    profileDailyStreak: profileStreak.dailyStreak,
  );
});
