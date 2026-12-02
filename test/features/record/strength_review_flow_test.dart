import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_store.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_track.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';
import 'package:kelompok_strava_uas_moprog/features/record/save_activity_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/record_widget.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_store.dart';

void main() {
  group('Strength save, review, and guided launch flow', () {
    testWidgets(
      'SaveActivityPage shows Strength summary and ActivityReviewPage renders HR & Muscle analytics',
      (tester) async {
        final memoryStore = MemoryRecordedActivityStore();
        final gearStore = MemoryGearStore();
        final start = DateTime.now().subtract(const Duration(minutes: 25));

        final draft = RecordedActivityDraft(
          sportName: 'Weight Training',
          startedAt: start,
          movingTime: const Duration(minutes: 25),
          elapsedTime: const Duration(minutes: 25),
          distanceKm: 0,
          elevationGainM: 0,
          routePoints: const [],
          heartRateSamples: [
            HeartRateSample(timestamp: start, bpm: 112, elapsedSeconds: 0),
            HeartRateSample(
              timestamp: start.add(const Duration(minutes: 10)),
              bpm: 148,
              elapsedSeconds: 600,
            ),
            HeartRateSample(
              timestamp: start.add(const Duration(minutes: 20)),
              bpm: 136,
              elapsedSeconds: 1200,
            ),
          ],
          avgHeartRateBpm: 132,
          maxHeartRateBpm: 148,
          trainedMuscles: const ['Chest', 'Shoulders', 'Triceps'],
          strengthSets: [
            StrengthSetLog(
              id: 's1',
              muscleGroup: 'Chest',
              exerciseName: 'Incline Press',
              reps: 10,
              weightKg: 50,
              loggedAt: start,
            ),
          ],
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

        expect(
          find.byKey(const Key('save_strength_summary_card')),
          findsOneWidget,
        );
        expect(find.text('Avg HR: 132 bpm'), findsOneWidget);
        expect(find.text('Max HR: 148 bpm'), findsOneWidget);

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
        expect(find.byKey(const Key('strength_review_hero')), findsOneWidget);
        expect(find.text('Avg Heart Rate'), findsOneWidget);
        expect(find.text('Max Heart Rate'), findsOneWidget);
        expect(find.text('Est. Calories'), findsOneWidget);
        expect(find.text('Distance'), findsNothing);
        expect(find.text('Elevation Gain'), findsNothing);
        expect(find.text('Save route'), findsNothing);

        final reviewScrollable = find.byType(Scrollable).last;
        await tester.scrollUntilVisible(
          find.byKey(const Key('strength_analysis_section')),
          250,
          scrollable: reviewScrollable,
        );
        expect(
          find.byKey(const Key('strength_analysis_section')),
          findsOneWidget,
        );
        expect(find.text('Heart Rate Zones'), findsOneWidget);
        expect(find.text('Trained Muscle Groups'), findsOneWidget);
      },
    );

    testWidgets(
      'Guided workout Start Workout launches RecordTrackPage in Strength mode with target muscles',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              recordedActivityStoreProvider.overrideWithValue(
                MemoryRecordedActivityStore(),
              ),
              gearStoreProvider.overrideWithValue(MemoryGearStore()),
              activityStoreProvider.overrideWithValue(MemoryActivityStore()),
              settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
            ],
            child: const MaterialApp(home: RecordWidget()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final verticalScrollable = find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable && widget.axisDirection == AxisDirection.down,
        );
        final fullBodyCard = find.text('Full body');
        await tester.scrollUntilVisible(
          fullBodyCard,
          200,
          scrollable: verticalScrollable,
        );
        await tester.ensureVisible(fullBodyCard);
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(fullBodyCard);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final startWorkoutBtn = find.text('Start Workout');
        await tester.ensureVisible(startWorkoutBtn);
        await tester.tap(startWorkoutBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(RecordTrackPage), findsOneWidget);
        expect(find.byKey(const Key('strength_tracking_canvas')), findsOneWidget);
        expect(find.text('4 active'), findsOneWidget);
      },
    );
  });
}
