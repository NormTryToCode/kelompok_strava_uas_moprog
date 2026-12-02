import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_body_map.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_selector_sheet.dart';

void main() {
  group('MuscleBodyMap & MuscleSelectorSheet tests', () {
    testWidgets(
      'MuscleBodyMap renders front/back and toggles Chest & Upper Back on tap',
      (tester) async {
        var selected = <MuscleGroup>{};

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return MuscleBodyMap(
                    selectedMuscles: selected,
                    onToggleMuscle: (muscle) {
                      setState(() {
                        if (selected.contains(muscle)) {
                          selected.remove(muscle);
                        } else {
                          selected.add(muscle);
                        }
                      });
                    },
                  );
                },
              ),
            ),
          ),
        );

        final frontFinder = find.byKey(const Key('muscle_map_front'));
        final backFinder = find.byKey(const Key('muscle_map_back'));
        expect(frontFinder, findsOneWidget);
        expect(backFinder, findsOneWidget);

        // Tap Chest region on Front (normalized x=0.50, y=0.28 inside CustomPaint)
        final frontPaint = find.descendant(
          of: frontFinder,
          matching: find.byType(CustomPaint),
        );
        final frontBox = tester.getRect(frontPaint);
        await tester.tapAt(
          Offset(
            frontBox.left + frontBox.width * 0.50,
            frontBox.top + frontBox.height * 0.28,
          ),
        );
        await tester.pump();
        expect(selected.contains(MuscleGroup.chest), isTrue);

        // Tap Upper Back region on Back (normalized x=0.50, y=0.28 inside CustomPaint)
        final backPaint = find.descendant(
          of: backFinder,
          matching: find.byType(CustomPaint),
        );
        final backBox = tester.getRect(backPaint);
        await tester.tapAt(
          Offset(
            backBox.left + backBox.width * 0.50,
            backBox.top + backBox.height * 0.28,
          ),
        );
        await tester.pump();
        expect(selected.contains(MuscleGroup.upperBack), isTrue);

        // Read-only mode renders cleanly
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: MuscleBodyMap(selectedMuscles: {MuscleGroup.abs}),
            ),
          ),
        );
        expect(find.byType(MuscleBodyMap), findsOneWidget);
      },
    );

    testWidgets(
      'showMuscleSelectorSheet switches Push/Pull presets, toggles chip, and logs set',
      (tester) async {
        ({Set<MuscleGroup> muscles, List<StrengthSetLog> sets})? result;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    result = await showMuscleSelectorSheet(
                      context: context,
                      initialMuscles: const {},
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('preset_push')));
        await tester.pump();
        expect(find.text('3 selected'), findsOneWidget);

        await tester.tap(find.byKey(const Key('preset_pull')));
        await tester.pump();
        expect(find.text('4 selected'), findsOneWidget);

        final absChip = find.byKey(const Key('muscle_chip_abs'));
        await tester.ensureVisible(absChip);
        await tester.tap(absChip);
        await tester.pump();
        expect(find.text('5 selected'), findsOneWidget);

        final addSetBtn = find.byKey(const Key('add_strength_set_button'));
        await tester.ensureVisible(addSetBtn);
        await tester.tap(addSetBtn);
        await tester.pump();

        final doneBtn = find.byKey(const Key('muscle_selector_done_button'));
        await tester.ensureVisible(doneBtn);
        await tester.tap(doneBtn);
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.muscles, contains(MuscleGroup.abs));
        expect(result!.muscles, contains(MuscleGroup.upperBack));
        expect(result!.sets.length, 1);
      },
    );
  });
}
