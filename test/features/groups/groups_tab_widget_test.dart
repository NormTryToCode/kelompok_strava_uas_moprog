import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/challenge_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/club_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/event_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/models/race_model.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/challenge_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/club_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/event_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/providers/race_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/challenges/challenges_tab.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/clubs/clubs_tab.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/clubs/subfeatures/club_detail/widgets/club_action_buttons.dart';
import 'package:kelompok_strava_uas_moprog/features/groups/tabs/events/events_tab.dart';

class _FakeClubsNotifier extends ClubsNotifier {
  final List<Club> _items;
  _FakeClubsNotifier(this._items);

  @override
  Future<List<Club>> build() async => _items;
}

class _FakeEventsNotifier extends EventsNotifier {
  final List<Event> _items;
  _FakeEventsNotifier(this._items);

  @override
  Future<List<Event>> build() async => _items;
}

class _FakeRacesNotifier extends RacesNotifier {
  final List<Race> _items;
  _FakeRacesNotifier(this._items);

  @override
  Future<List<Race>> build() async => _items;
}

class _FakeChallengesNotifier extends ChallengesNotifier {
  final List<Challenge> _items;
  _FakeChallengesNotifier(this._items);

  @override
  Future<List<Challenge>> build() async => _items;
}

void _noop() {}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  group('ClubActionButtons Requests visibility', () {
    testWidgets('hides Requests button when pendingRequestCount is 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClubActionButtons(
              onInviteTap: _noop,
              onEditDetailsTap: _noop,
              onShareTap: _noop,
              onEventsTap: _noop,
              onOverviewTap: _noop,
              onPostsTap: _noop,
              canManage: true,
              showPendingRequests: true,
              pendingRequestCount: 0,
              onPendingRequestsTap: _noop,
            ),
          ),
        ),
      );

      expect(find.text('Requests'), findsNothing);
    });

    testWidgets('hides Requests button when user cannot manage club', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClubActionButtons(
              onInviteTap: _noop,
              onEditDetailsTap: _noop,
              onShareTap: _noop,
              onEventsTap: _noop,
              onOverviewTap: _noop,
              onPostsTap: _noop,
              canManage: false,
              showPendingRequests: true,
              pendingRequestCount: 3,
              onPendingRequestsTap: _noop,
            ),
          ),
        ),
      );

      expect(find.text('Requests'), findsNothing);
    });

    testWidgets('shows Requests button when manager has pending requests', (
      tester,
    ) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClubActionButtons(
              onInviteTap: _noop,
              onEditDetailsTap: _noop,
              onShareTap: _noop,
              onEventsTap: _noop,
              onOverviewTap: _noop,
              onPostsTap: _noop,
              canManage: true,
              showPendingRequests: true,
              pendingRequestCount: 2,
              onPendingRequestsTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Requests'), findsOneWidget);
      await tester.tap(find.text('Requests'));
      expect(tapped, isTrue);
    });
  });

  group('EventsTab widget', () {
    testWidgets('renders Club Events / Races mode switcher and switches mode', (
      tester,
    ) async {
      _setPhoneViewport(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            eventsProvider.overrideWith(() => _FakeEventsNotifier(const [])),
            racesProvider.overrideWith(() => _FakeRacesNotifier(const [])),
          ],
          child: const MaterialApp(home: Scaffold(body: EventsTab())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Club Events'), findsOneWidget);
      expect(find.text('Races'), findsOneWidget);
      expect(find.text('Your upcoming'), findsOneWidget);
      expect(find.text('Local club events'), findsOneWidget);

      await tester.tap(find.text('Races'));
      await tester.pumpAndSettle();

      expect(find.text('Featured Races'), findsOneWidget);
    });
  });

  group('ClubsTab widget', () {
    testWidgets(
      'renders CreateClubBar, sections, and category filters cleanly',
      (tester) async {
        _setPhoneViewport(tester);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clubsProvider.overrideWith(() => _FakeClubsNotifier(const [])),
            ],
            child: const MaterialApp(home: Scaffold(body: ClubsTab())),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Start your own club'), findsOneWidget);
        expect(find.text('Popular near you'), findsOneWidget);
        expect(find.text('Your clubs'), findsOneWidget);
        expect(find.text('No clubs joined yet'), findsOneWidget);

        await tester.tap(find.text('Running'));
        await tester.pumpAndSettle();

        expect(find.text('No clubs in this category'), findsOneWidget);
        expect(find.text('Show all clubs'), findsOneWidget);
      },
    );
  });

  group('ChallengesTab widget', () {
    testWidgets('renders sport filters and Deck/Grid view toggle', (
      tester,
    ) async {
      _setPhoneViewport(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            challengesProvider.overrideWith(
              () => _FakeChallengesNotifier(const []),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: ChallengesTab())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Discover Challenges'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Run'), findsOneWidget);
      expect(find.byIcon(Icons.style_outlined), findsOneWidget);
      expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      await tester.pumpAndSettle();

      expect(find.text('No challenges for this sport yet.'), findsOneWidget);
    });
  });
}