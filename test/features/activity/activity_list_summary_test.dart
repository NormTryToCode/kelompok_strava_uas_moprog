import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_list_page.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_store.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/models/manual_activity.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_store.dart';

void main() {
  testWidgets(
    'displays total activities, distance in km/mi, total duration, and filters by sport',
    (tester) async {
      final activities = [
        ManualActivity(
          id: 'a1',
          title: 'Morning 5K',
          type: ActivityType.run,
          date: DateTime(2026, 12, 1),
          duration: const Duration(minutes: 30),
          distanceKm: 5,
        ),
        ManualActivity(
          id: 'a2',
          title: 'City Ride',
          type: ActivityType.ride,
          date: DateTime(2026, 12, 1),
          duration: const Duration(minutes: 45),
          distanceKm: 10,
        ),
      ];

      final encoded = jsonEncode([for (final a in activities) a.toJson()]);
      final container = ProviderContainer(
        overrides: [
          activityStoreProvider.overrideWithValue(MemoryActivityStore(encoded)),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(activityProvider.notifier).load();
      await container.read(settingsProvider.notifier).load();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ActivityListPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ACTIVITIES'), findsOneWidget);
      expect(find.text('TOTAL DISTANCE'), findsOneWidget);
      expect(find.text('TOTAL TIME'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('15 km'), findsOneWidget);
      expect(find.text('1:15:00'), findsOneWidget);

      await container
          .read(settingsProvider.notifier)
          .setUnit(SettingsDistanceUnit.miles);
      await tester.pumpAndSettle();
      expect(find.text('9.32 mi'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Run'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Morning 5K'), findsOneWidget);
      expect(find.text('City Ride'), findsNothing);
    },
  );
}
