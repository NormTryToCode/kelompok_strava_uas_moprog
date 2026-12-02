import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelompok_strava_uas_moprog/features/activity/activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/auth/auth_providers.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';

import '../../statistics/providers/sport_statistics_provider.dart';

enum ProfileSubScreen {
  overview,
  editProfile,
  trophyCase,
  feedback,
  followersFollowing,
  gearManagement,
  segments,
  statistics,
}

@immutable
class ProfileNavigationState {
  final ProfileSubScreen activeScreen;
  final int activeTab;
  final int followInitialTab;

  const ProfileNavigationState({
    this.activeScreen = ProfileSubScreen.overview,
    this.activeTab = 0,
    this.followInitialTab = 0,
  });

  ProfileNavigationState copyWith({
    ProfileSubScreen? activeScreen,
    int? activeTab,
    int? followInitialTab,
  }) {
    return ProfileNavigationState(
      activeScreen: activeScreen ?? this.activeScreen,
      activeTab: activeTab ?? this.activeTab,
      followInitialTab: followInitialTab ?? this.followInitialTab,
    );
  }
}

final profileNavigationProvider =
    NotifierProvider<ProfileNavigationNotifier, ProfileNavigationState>(
      ProfileNavigationNotifier.new,
    );

class ProfileNavigationNotifier extends Notifier<ProfileNavigationState> {
  @override
  ProfileNavigationState build() {
    ref.watch(authStateProvider);
    return const ProfileNavigationState();
  }

  void selectTab(int tabIndex) {
    state = state.copyWith(activeTab: tabIndex);
  }

  void openScreen(ProfileSubScreen screen) {
    state = state.copyWith(activeScreen: screen);
  }

  void openFollowersFollowing({required int initialTab}) {
    state = state.copyWith(
      activeScreen: ProfileSubScreen.followersFollowing,
      followInitialTab: initialTab,
    );
  }

  void backToOverview() {
    state = state.copyWith(activeScreen: ProfileSubScreen.overview);
  }
}

int _safeQuickRuns(Ref ref) {
  try {
    return ref.watch(sportStatisticsProvider).runSessions;
  } catch (_) {
    return 0;
  }
}

int _safeTotalQuickSessions(Ref ref) {
  try {
    return ref.watch(sportStatisticsProvider).totalQuickSessions;
  } catch (_) {
    return 0;
  }
}

final runSessionsProvider = Provider<int>((ref) {
  final quickRuns = _safeQuickRuns(ref);
  final recorded = ref.watch(recordedActivitiesProvider);
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
  final weekEnd = weekStart.add(const Duration(days: 7));
  final recordedThisWeek = recorded
      .where(
        (a) =>
            !a.startedAt.isBefore(weekStart) && a.startedAt.isBefore(weekEnd),
      )
      .length;
  return quickRuns + recordedThisWeek;
});

final totalActivitiesCountProvider = Provider<int>((ref) {
  final manualItems = ref.watch(activityProvider).items;
  final recordedItems = ref.watch(recordedActivitiesProvider);
  final uniqueIds = <String>{
    for (final m in manualItems) m.id,
    for (final r in recordedItems) r.id,
  };
  final int quickCount = _safeTotalQuickSessions(ref);
  return uniqueIds.length + quickCount;
});
