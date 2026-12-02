import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_track.dart';

void main() {
  group('Strength live tracking widget tests', () {
    testWidgets(
      'Weight Training hides GPS/Distance UI and renders Strength Heart Rate & Muscles mode',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: RecordTrackPage(
                initialSportName: 'Weight Training',
                enableLiveLocation: false,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byKey(const Key('strength_tracking_canvas')), findsOneWidget);
        expect(find.text('Heart Rate'), findsOneWidget);
        expect(find.text('Muscles'), findsWidgets);
        expect(find.text('Distance'), findsNothing);
        expect(find.text('Speed (km/h)'), findsNothing);
        expect(find.text('Acquiring GPS'), findsNothing);
        expect(find.text('Add Route'), findsNothing);
      },
    );

    testWidgets(
      'Selecting Upper Body preset and logging a set updates active muscles & set summary',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: RecordTrackPage(
                initialSportName: 'Weight Training',
                enableLiveLocation: false,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(find.text('Muscles').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('preset_upper_body')));
        await tester.pump();

        await tester.enterText(
          find.byKey(const Key('set_exercise_input')),
          'Overhead Press',
        );
        final addSetBtn = find.byKey(const Key('add_strength_set_button'));
        await tester.ensureVisible(addSetBtn);
        await tester.tap(addSetBtn);
        await tester.pump();

        final doneBtn = find.byKey(const Key('muscle_selector_done_button'));
        await tester.ensureVisible(doneBtn);
        await tester.tap(doneBtn);
        await tester.pumpAndSettle();

        expect(find.text('5 active'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.textContaining('Overhead Press'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('Overhead Press'), findsOneWidget);
      },
    );

    testWidgets(
      'Manual BPM +5, effort buttons, and full-screen Strength telemetry work',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: RecordTrackPage(
                initialSportName: 'HIIT',
                enableLiveLocation: false,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('68'), findsOneWidget);

        await tester.tap(find.byKey(const Key('hr_effort_highIntensity')));
        await tester.tap(find.byKey(const Key('hr_bpm_plus')));
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('73'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.open_in_full_rounded));
        await tester.pump();

        expect(find.text('HEART RATE (BPM)'), findsOneWidget);
        expect(find.text('ACTIVE MUSCLES'), findsOneWidget);
        expect(find.text('DISTANCE (KM)'), findsNothing);
      },
    );

    testWidgets(
      'Switching from Weight Training to Run restores GPS/Distance tracking mode',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: RecordTrackPage(
                initialSportName: 'Weight Training',
                enableLiveLocation: false,
                mapOverride: (_) => const SizedBox(key: Key('mock_gps_map')),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byKey(const Key('strength_tracking_canvas')), findsOneWidget);

        await tester.tap(find.text('Weight Training').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Run').first);
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byKey(const Key('mock_gps_map')), findsOneWidget);
        expect(find.text('Distance'), findsOneWidget);
        expect(find.text('Speed (km/h)'), findsOneWidget);
      },
    );
  });
}
