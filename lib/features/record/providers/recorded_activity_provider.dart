import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/models/manual_activity.dart';
import 'package:kelompok_strava_uas_moprog/features/home/providers/weekly_activity_provider.dart';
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

  Future<void> saveActivity(RecordedActivityModel activity) async {
    final next = [activity, ...state.where((e) => e.id != activity.id)];
    state = List.unmodifiable(next);
    await _store.save(activity);

    try {
      final type = ActivityType.values.firstWhere(
        (t) => t.label.toLowerCase() == activity.sportName.toLowerCase(),
        orElse: () => ActivityType.workout,
      );
      await ref.read(activityProvider.notifier).add(
            ManualActivity(
              id: activity.id,
              title: activity.effectiveTitle,
              type: type,
              date: activity.startedAt,
              duration: activity.movingTime,
              distanceKm: activity.distanceKm,
              notes: activity.description,
            ),
          );
    } catch (_) {}

    try {
      await ref.read(weeklyActivityProvider.notifier).addRecordedActivity(
            distanceKm: activity.distanceKm,
            calories: activity.calories,
            steps: (activity.distanceKm * 1300).round(),
            date: activity.startedAt,
          );
    } catch (_) {}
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
}

final recordedActivitiesProvider =
    NotifierProvider<RecordedActivitiesNotifier, List<RecordedActivityModel>>(
      RecordedActivitiesNotifier.new,
    );
