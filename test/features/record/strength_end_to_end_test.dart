import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_results_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_share_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_track.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';

void main() {
  group('Strength end-to-end & Results/Share tests', () {
    testWidgets(
      'Full flow: live Weight Training -> Muscles & set -> Save -> Review -> Share',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final memoryStore = MemoryRecordedActivityStore();
        final gearStore = MemoryGearStore();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              recordedActivityStoreProvider.overrideWithValue(memoryStore),
              gearStoreProvider.overrideWithValue(gearStore),
            ],
            child: const MaterialApp(
              home: RecordTrackPage(
                initialSportName: 'Weight Training',
                enableLiveLocation: false,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        // Open Muscles selector, pick Push preset, and log Bench Press
        await tester.tap(find.text('Muscles').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('preset_push')));
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('set_exercise_input')),
          'Bench Press',
        );
        final addSetBtn = find.byKey(const Key('add_strength_set_button'));
        await tester.ensureVisible(addSetBtn);
        await tester.tap(addSetBtn);
        await tester.pump();

        final doneBtn = find.byKey(const Key('muscle_selector_done_button'));
        await tester.ensureVisible(doneBtn);
        await tester.tap(doneBtn);
        await tester.pumpAndSettle();

        // Start recording, record real manual HR readings, and advance 3 seconds
        await tester.tap(find.byIcon(Icons.play_arrow_rounded));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.byKey(const Key('hr_bpm_plus')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.byKey(const Key('hr_bpm_plus')));
        await tester.pump(const Duration(seconds: 3));

        // Pause & Finish
        await tester.tap(find.text('Pause'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Finish'));
        await tester.pumpAndSettle();

        // Save Activity
        final saveButton = find.byKey(const Key('save_activity_submit_button'));
        await tester.scrollUntilVisible(
          saveButton,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.text('Good job!'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.byType(ActivityReviewPage), findsOneWidget);

        final savedAll = await memoryStore.readAll();
        expect(savedAll.length, 1);
        final persisted = savedAll.first;
        expect(persisted.distanceKm, 0);
        expect(persisted.heartRateSamples.length, greaterThanOrEqualTo(2));
        expect(persisted.trainedMuscles, contains('Chest'));
        expect(persisted.strengthSets.length, 1);
        expect(persisted.calories, greaterThan(0));

        // Open Share from ActivityReviewPage and verify Strength share template
        final shareBtn = find.text('Share');
        await tester.scrollUntilVisible(
          shareBtn,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(shareBtn);
        await tester.pumpAndSettle();

        expect(find.byType(ActivitySharePage), findsOneWidget);
        expect(find.text('Avg HR'), findsWidgets);
        expect(find.text('Max HR'), findsWidgets);
        expect(find.text('Chest'), findsWidgets);
        expect(find.text('Distance'), findsNothing);
      },
    );

    testWidgets(
      'ActivityResultsPage shows Strength volume, HR zones, and logged sets',
      (tester) async {
        final start = DateTime(2026, 6, 17, 7);
        final activity = RecordedActivityModel(
          id: 'res-str-1',
          sportName: 'Weight Training',
          title: 'Upper Strength',
          startedAt: start,
          endedAt: start.add(const Duration(minutes: 30)),
          movingTime: const Duration(minutes: 30),
          elapsedTime: const Duration(minutes: 30),
          distanceKm: 0,
          avgHeartRateBpm: 135,
          maxHeartRateBpm: 158,
          heartRateSamples: [
            HeartRateSample(timestamp: start, bpm: 120, elapsedSeconds: 0),
            HeartRateSample(timestamp: start, bpm: 150, elapsedSeconds: 60),
          ],
          trainedMuscles: const ['Chest', 'Shoulders'],
          strengthSets: [
            StrengthSetLog(
              id: 's1',
              muscleGroup: 'Chest',
              exerciseName: 'Bench Press',
              reps: 10,
              weightKg: 60,
              loggedAt: start,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ActivityResultsPage(activity: activity),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('strength_results_view')), findsOneWidget);
        expect(find.text('Total Volume'), findsOneWidget);
        expect(find.text('600 kg'), findsOneWidget);
        expect(find.text('Heart Rate Zones'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Bench Press'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Logged Sets (1)'), findsOneWidget);
        expect(find.text('Bench Press'), findsOneWidget);
      },
    );
  });
}
