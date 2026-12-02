import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_store.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';
import 'package:kelompok_strava_uas_moprog/features/record/save_activity_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/record_widget.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_store.dart';

RecordedActivityModel _makeActivity(
  String id,
  DateTime startedAt, {
  int streakWeeks = 0,
}) {
  return RecordedActivityModel(
    id: id,
    sportName: 'Run',
    title: 'Run $id',
    startedAt: startedAt,
    endedAt: startedAt.add(const Duration(minutes: 25)),
    movingTime: const Duration(minutes: 25),
    elapsedTime: const Duration(minutes: 25),
    distanceKm: 4.0,
    streakWeeks: streakWeeks,
  );
}

void main() {
  group('Record streak widget tests', () {
    testWidgets(
      'SaveActivityPage shows celebration streak badge and View opens StreakDetailSheet',
      (tester) async {
        final memoryStore = MemoryRecordedActivityStore();
        final gearStore = MemoryGearStore();
        final now = DateTime.now();
        final draft = RecordedActivityDraft(
          sportName: 'Run',
          startedAt: now.subtract(const Duration(minutes: 20)),
          movingTime: const Duration(minutes: 20),
          elapsedTime: const Duration(minutes: 20),
          distanceKm: 3.2,
          elevationGainM: 12,
          routePoints: const [],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              recordedActivityStoreProvider.overrideWithValue(memoryStore),
              gearStoreProvider.overrideWithValue(gearStore),
            ],
            child: MaterialApp(
              home: SaveActivityPage(
                draft: draft,
                mapOverride: (_) => const SizedBox(height: 180),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final saveButton = find.byKey(const Key('save_activity_submit_button'));
        await tester.scrollUntilVisible(
          saveButton,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.text('Good job!'), findsOneWidget);
        expect(find.byKey(const Key('celebration_streak_badge')), findsOneWidget);
        expect(find.text('1 week streak!'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('You reached a 1 week streak'), findsOneWidget);

        await tester.tap(find.text('View'));
        await tester.pumpAndSettle();

        expect(find.text('1 week streak'), findsOneWidget);
        expect(find.text('THIS WEEK (MON – SUN)'), findsOneWidget);
      },
    );

    testWidgets('ActivityReviewPage hides streak banner when streakWeeks is 0', (
      tester,
    ) async {
      final memoryStore = MemoryRecordedActivityStore();
      final gearStore = MemoryGearStore();
      final activity = _makeActivity(
        'zero-streak',
        DateTime(2026, 1, 5, 7),
        streakWeeks: 0,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recordedActivityStoreProvider.overrideWithValue(memoryStore),
            gearStoreProvider.overrideWithValue(gearStore),
          ],
          child: MaterialApp(
            home: ActivityReviewPage(
              activityId: activity.id,
              initialActivity: activity,
              mapOverride: (_) => const SizedBox(height: 180),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('week streak'), findsNothing);
    });

    testWidgets(
      'RecordWidget renders RecordStreakBanner, updates on save, and opens StreakDetailSheet',
      (tester) async {
        final memoryStore = MemoryRecordedActivityStore();
        final container = ProviderContainer(
          overrides: [
            recordedActivityStoreProvider.overrideWithValue(memoryStore),
            gearStoreProvider.overrideWithValue(MemoryGearStore()),
            activityStoreProvider.overrideWithValue(MemoryActivityStore()),
            settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: RecordWidget()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byKey(const Key('record_streak_banner')), findsOneWidget);
        expect(find.text('Start your weekly streak'), findsOneWidget);

        await container
            .read(recordedActivitiesProvider.notifier)
            .saveActivity(_makeActivity('rec-1', DateTime.now()));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('1 week streak'), findsOneWidget);
        expect(find.text('1/7 active days this week'), findsOneWidget);

        await tester.tap(find.byKey(const Key('record_streak_banner')));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('THIS WEEK (MON – SUN)'), findsOneWidget);
      },
    );
  });
}
