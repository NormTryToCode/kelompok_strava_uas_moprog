import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_store.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/overview/tabs/aktivitas_tab.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/overview/widgets/weekly_run_counter.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/record_track.dart';
import 'package:kelompok_strava_uas_moprog/features/record/repositories/record_repository.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/recorded_history_section.dart';

class _InMemoryRecordedStore implements RecordedActivityStore {
  final List<RecordedActivityModel> items;
  _InMemoryRecordedStore(this.items);

  @override
  Future<void> delete(String id) async {
    items.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<RecordedActivityModel>> readAll() async => List.of(items);

  @override
  Future<RecordedActivityModel?> readById(String id) async {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<RecordedActivityModel>> readByUser(
    String userId, {
    bool publicOnly = false,
    bool isFollowing = false,
  }) async {
    return items
        .where(
          (item) =>
              item.userId == userId &&
              (!publicOnly ||
                  item.isVisibleTo(
                    viewerUid: 'viewer',
                    isFollowingOwner: isFollowing,
                  )),
        )
        .toList(growable: false);
  }

  @override
  Future<void> save(RecordedActivityModel activity) async {
    items.removeWhere((e) => e.id == activity.id);
    items.insert(0, activity);
  }
}

class _InMemoryActivityStore implements ActivityStore {
  String? _raw;
  _InMemoryActivityStore();

  @override
  Future<String?> read() async => _raw;

  @override
  Future<void> write(String value) async {
    _raw = value;
  }
}

RecordedActivityModel _sampleRecordedRun() {
  final start = DateTime(2026, 12, 2, 7, 0);
  return RecordedActivityModel(
    id: 'rec-run-1',
    sportName: 'Run',
    title: 'Senayan Morning Loop',
    startedAt: start,
    endedAt: start.add(const Duration(minutes: 25)),
    movingTime: const Duration(minutes: 25),
    elapsedTime: const Duration(minutes: 26),
    distanceKm: 4.5,
    elevationGainM: 32,
    calories: 310,
    routePoints: [
      TrackPoint(
        lat: -6.2186,
        lng: 106.8019,
        elevationM: 10,
        timestamp: start,
        distanceKm: 0,
        speedKmh: 10.5,
        paceMinPerKm: 5.7,
        powerWatts: 220,
        cadenceSpm: 170,
      ),
      TrackPoint(
        lat: -6.2150,
        lng: 106.8045,
        elevationM: 14,
        timestamp: start.add(const Duration(minutes: 12)),
        distanceKm: 2.2,
        speedKmh: 11.0,
        paceMinPerKm: 5.45,
        powerWatts: 230,
        cadenceSpm: 172,
      ),
    ],
  );
}

void main() {
  testWidgets(
    'AktivitasTab opens ActivityReviewPage when tapping a recorded activity',
    (tester) async {
      final recorded = _sampleRecordedRun();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recordedActivityStoreProvider.overrideWithValue(
              _InMemoryRecordedStore([recorded]),
            ),
            activityStoreProvider.overrideWithValue(
              _InMemoryActivityStore(),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AktivitasTab(
                  activityCount: 1,
                  onAddFirstActivity: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Senayan Morning Loop'), findsOneWidget);
      expect(find.text('Recorded'), findsOneWidget);

      await tester.tap(find.text('Senayan Morning Loop'));
      await tester.pumpAndSettle();

      expect(find.byType(ActivityReviewPage), findsOneWidget);
    },
  );

  testWidgets(
    'RecordedHistorySection renders recent recorded cards and opens ActivityReviewPage',
    (tester) async {
      final recorded = _sampleRecordedRun();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recordedActivityStoreProvider.overrideWithValue(
              _InMemoryRecordedStore([recorded]),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: RecordedHistorySection(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('RECENT RECORDED'), findsOneWidget);
      expect(find.byKey(const Key('recorded_history_card_rec-run-1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('recorded_history_card_rec-run-1')));
      await tester.pumpAndSettle();

      expect(find.byType(ActivityReviewPage), findsOneWidget);
    },
  );

  testWidgets(
    'RecordTrackPage opens Map Layers, Settings, Live Beacon, and Navigation sheets',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      final recorded = _sampleRecordedRun();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recordedActivityStoreProvider.overrideWithValue(
              _InMemoryRecordedStore([recorded]),
            ),
          ],
          child: MaterialApp(
            home: RecordTrackPage(
              initialSportName: 'Run',
              enableLiveLocation: false,
              mapOverride: (_) => const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Map Layers sheet
      await tester.tap(find.byTooltip('Map layers'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('map_type_satellite')));
      await tester.tap(find.byKey(const Key('toggle_personal_heatmap')));
      await tester.tap(find.byKey(const Key('apply_map_layers_button')));
      await tester.pumpAndSettle();

      // Expand the bottom drawer to reveal all 4 menu options
      await tester.tap(find.byKey(const Key('record_track_drag_handle')));
      await tester.pumpAndSettle();

      // 2. Settings sheet
      await tester.ensureVisible(find.byKey(const Key('tracker_menu_settings')));
      await tester.tap(find.byKey(const Key('tracker_menu_settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('setting_auto_pause')));
      await tester.ensureVisible(
        find.byKey(const Key('save_tracker_settings_button')),
      );
      await tester.tap(find.byKey(const Key('save_tracker_settings_button')));
      await tester.pumpAndSettle();

      // 3. Share live location (Beacon)
      await tester.ensureVisible(
        find.byKey(const Key('tracker_menu_live_location')),
      );
      await tester.tap(find.byKey(const Key('tracker_menu_live_location')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start_live_beacon_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('live_beacon_url_text')), findsOneWidget);
      await tester.tap(find.byKey(const Key('stop_live_beacon_button')));
      await tester.pumpAndSettle();

      // 4. Navigation (saved route)
      await tester.ensureVisible(
        find.byKey(const Key('tracker_menu_navigation')),
      );
      await tester.tap(find.byKey(const Key('tracker_menu_navigation')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('follow_route_rec-run-1')));
      await tester.pumpAndSettle();

      expect(find.text('Senayan Morning Loop'), findsOneWidget);
    },
  );

  testWidgets(
    'WeeklyRunCounter Log Quick Session row renders without overflow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 560,
                child: SingleChildScrollView(
                  child: WeeklyRunCounter(
                    runSessions: 3,
                    onDecrement: () {},
                    onReset: () {},
                    onIncrement: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Log Quick Session'), findsOneWidget);
      expect(
        tester.getRect(find.byIcon(Icons.add)).right,
        lessThanOrEqualTo(tester.getRect(find.byType(WeeklyRunCounter)).right),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
