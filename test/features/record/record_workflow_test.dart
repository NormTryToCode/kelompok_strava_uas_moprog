import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_store.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_discussion_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_results_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_share_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/add_gear_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_track.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';
import 'package:kelompok_strava_uas_moprog/features/record/save_activity_page.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_store.dart';

Finder _verticalScrollable() => find
    .descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    )
    .first;

Widget _wrapWithStores(Widget child) {
  return ProviderScope(
    overrides: [
      activityStoreProvider.overrideWithValue(MemoryActivityStore()),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      recordedActivityStoreProvider.overrideWithValue(
        MemoryRecordedActivityStore(),
      ),
      gearStoreProvider.overrideWithValue(MemoryGearStore()),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets(
      'live timer ticks, Pause/Finish opens Save Activity, and Back resumes timer',
      (tester) async {
    await tester.pumpWidget(
      _wrapWithStores(
        RecordTrackPage(
          initialSportName: 'Walk',
          autoStart: true,
          enableLiveLocation: false,
          mapOverride: (_) => const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('00:02'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);

    await tester.tap(find.text('Finish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(SaveActivityPage), findsOneWidget);
    expect(find.text('Title your walk'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(RecordTrackPage), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
  });

  testWidgets(
      'Save Activity form supports tags, exertion slider, discard dialog, and Add Gear Shoes & Bike',
      (tester) async {
    final draft = RecordedActivityDraft(
      sportName: 'Walk',
      startedAt: DateTime(2026, 11, 27, 18, 30),
      movingTime: const Duration(minutes: 15),
      elapsedTime: const Duration(minutes: 15),
      distanceKm: 0,
      elevationGainM: 0,
      routePoints: const [],
    );

    await tester.pumpWidget(
      _wrapWithStores(
        SaveActivityPage(
          draft: draft,
          mapOverride: (_) => const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('How did that activity feel?'), findsOneWidget);
    final slider = find.byType(Slider);
    await tester.scrollUntilVisible(
      slider,
      200,
      scrollable: _verticalScrollable(),
    );
    await tester.drag(slider, const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(find.text('Easy'), findsWidgets);

    await tester.tap(find.text('Hide details'));
    await tester.pumpAndSettle();
    expect(find.text('Show details'), findsOneWidget);

    // Navigate to Add Gear -> Shoes
    await tester.scrollUntilVisible(
      find.text('Add new gear'),
      200,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.text('Add new gear'));
    await tester.pumpAndSettle();

    expect(find.byType(AddGearPage), findsOneWidget);
    expect(find.text('Shoes'), findsOneWidget);

    // Verify 700 km box is disabled before checking checkbox
    await tester.scrollUntilVisible(
      find.byKey(const Key('notify_km_box')),
      200,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.byKey(const Key('notify_km_box')));
    await tester.pumpAndSettle();
    expect(find.text('Notify at Distance'), findsNothing);

    await tester.tap(find.text('Notify me when I have reached'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notify_km_box')));
    await tester.pumpAndSettle();
    expect(find.text('Notify at Distance'), findsOneWidget);
    expect(find.text('400 km'), findsOneWidget);
    await tester.tap(find.text('800 km'));
    await tester.pumpAndSettle();

    // Switch Gear Type to Bike to verify Bike fields
    await tester.scrollUntilVisible(
      find.text('Shoes'),
      -200,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.text('Shoes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bike').last);
    await tester.pumpAndSettle();
    expect(find.text('Bike Type'), findsWidgets);
    expect(find.text('Weight (kg)'), findsWidgets);

    // Switch back to Shoes and save with Brand, Model, Nickname
    await tester.tap(find.text('Bike').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shoes').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Brand').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nike'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Model'),
      'Pegasus',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nickname'),
      'Daily',
    );
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();

    expect(find.text('Nike Pegasus Daily'), findsOneWidget);

    // Discard confirmation dialog
    await tester.scrollUntilVisible(
      find.text('Discard Activity'),
      250,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.text('Discard Activity'));
    await tester.pumpAndSettle();
    expect(
      find.text('Permanently discard this activity?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'Saving navigates to ActivityReviewPage with Results, Discussion, Charts, and Share templates',
      (tester) async {
    final start = DateTime(2026, 11, 27, 18, 30);
    final draftPoints = List<TrackPoint>.generate(12, (i) {
      final t = i / 11.0;
      return TrackPoint(
        lat: -6.2088 + t * 0.008,
        lng: 106.8456 + t * 0.004,
        elevationM: 20.0 + t * 12.0,
        timestamp: start.add(Duration(seconds: (t * 1200).round())),
        distanceKm: t * 1.1,
        speedKmh: 3.3,
        paceMinPerKm: 18.0,
        powerWatts: 110.0,
        cadenceSpm: 112,
      );
    });
    final draft = RecordedActivityDraft(
      sportName: 'Walk',
      startedAt: start,
      movingTime: const Duration(minutes: 20),
      elapsedTime: const Duration(minutes: 20),
      distanceKm: 1.1,
      elevationGainM: 12,
      routePoints: draftPoints,
    );

    await tester.pumpWidget(
      _wrapWithStores(
        SaveActivityPage(
          draft: draft,
          mapOverride: (_) => const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Set Visibility to Only You
    await tester.scrollUntilVisible(
      find.text('Everyone'),
      250,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.text('Everyone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Only You'));
    await tester.pumpAndSettle();

    // Save Activity -> Celebration -> Review Page
    final saveButton = find.byKey(const Key('save_activity_submit_button'));
    await tester.scrollUntilVisible(
      saveButton,
      250,
      scrollable: _verticalScrollable(),
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Good job!'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityReviewPage), findsOneWidget);
    expect(find.text('Evening Walk'), findsOneWidget);
    expect(
      find.text(
        "Only you can view the activity. It won't appear on segment leaderboards and may not count toward some challenges.",
      ),
      findsOneWidget,
    );

    // Open Discussion
    await tester.scrollUntilVisible(
      find.text('Comment'),
      200,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.text('Comment'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityDiscussionPage), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Great evening walk!');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Great evening walk!'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Open Results
    await tester.scrollUntilVisible(
      find.text('Results'),
      200,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.text('Results'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityResultsPage), findsOneWidget);
    expect(find.text('Best Efforts'), findsOneWidget);
    expect(find.text('Segments'), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Verify Workout Analysis & Charts
    await tester.scrollUntilVisible(
      find.text('Workout Analysis'),
      250,
      scrollable: _verticalScrollable(),
    );
    expect(find.text('Workout Analysis'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Elevation'),
      250,
      scrollable: _verticalScrollable(),
    );
    expect(find.text('Pace'), findsOneWidget);
    expect(find.text('Power'), findsOneWidget);
    expect(find.text('Cadence'), findsOneWidget);
    expect(find.text('Elevation'), findsOneWidget);

    // Open Share & Share via sheet
    await tester.scrollUntilVisible(
      find.text('Share'),
      -250,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivitySharePage), findsOneWidget);
    expect(find.text('STRIDE'), findsWidgets);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Share via'), findsOneWidget);
    expect(find.text('Link'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Gmail'),
      150,
      scrollable: find.descendant(
        of: find.byType(GridView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Gmail'), findsOneWidget);
  });

  testWidgets(
      'post-save Back on ActivityReviewPage returns to Record without paused RecordTrackPage',
      (tester) async {
    await tester.pumpWidget(_wrapWithStores(const Record()));
    await tester.pump(const Duration(milliseconds: 200));

    final recordContext = tester.element(find.byType(Record));
    Navigator.of(recordContext).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: RecordTrackPage.routeName),
        builder: (_) => RecordTrackPage(
          initialSportName: 'Walk',
          autoStart: true,
          enableLiveLocation: false,
          mapOverride: (_) => const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(RecordTrackPage), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(SaveActivityPage), findsOneWidget);

    final saveButton = find.byKey(const Key('save_activity_submit_button'));
    await tester.scrollUntilVisible(
      saveButton,
      250,
      scrollable: _verticalScrollable(),
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Good job!'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityReviewPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(ActivityReviewPage), findsNothing);
    expect(find.byType(RecordTrackPage), findsNothing);
    expect(find.text('Resume'), findsNothing);
    expect(find.text('Finish'), findsNothing);
    expect(find.text('More sports'), findsOneWidget);
  });

  testWidgets('discarding activity returns cleanly to Record without paused tracker',
      (tester) async {
    await tester.pumpWidget(_wrapWithStores(const Record()));
    await tester.pump(const Duration(milliseconds: 200));

    final recordContext = tester.element(find.byType(Record));
    Navigator.of(recordContext).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: RecordTrackPage.routeName),
        builder: (_) => RecordTrackPage(
          initialSportName: 'Run',
          autoStart: true,
          enableLiveLocation: false,
          mapOverride: (_) => const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Pause'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.scrollUntilVisible(
      find.text('Discard Activity'),
      250,
      scrollable: _verticalScrollable(),
    );
    await tester.tap(find.text('Discard Activity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(SaveActivityPage), findsNothing);
    expect(find.byType(RecordTrackPage), findsNothing);
    expect(find.text('More sports'), findsOneWidget);
  });
}
