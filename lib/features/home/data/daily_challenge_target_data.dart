import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';

/// Sport-specific daily distance challenge displayed on Home.
class DailyChallengeSpec {
  final String title;
  final String sportName;
  final Set<String> matchingSports;
  final double targetDistanceKm;

  const DailyChallengeSpec({
    required this.title,
    required this.sportName,
    required this.matchingSports,
    required this.targetDistanceKm,
  });

  bool matchesSport(String candidate) {
    final normalized = candidate.trim().toLowerCase();
    return matchingSports.contains(normalized);
  }

  /// Sums today's distance strictly from recorded activities matching this challenge's sport.
  double computeTodayProgressKm(
    List<RecordedActivityModel> activities, {
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    var total = 0.0;
    for (final activity in activities) {
      final started = activity.startedAt;
      final isToday =
          started.year == today.year &&
          started.month == today.month &&
          started.day == today.day;
      if (!isToday) continue;
      if (!matchesSport(activity.sportName)) continue;
      total += activity.distanceKm;
    }
    return total;
  }
}

const List<DailyChallengeSpec> dailyChallengeCatalog = [
  DailyChallengeSpec(
    title: 'Run 2.5 km',
    sportName: 'Run',
    matchingSports: {'run', 'trail run', 'virtual run'},
    targetDistanceKm: 2.5,
  ),
  DailyChallengeSpec(
    title: 'Run 5 km',
    sportName: 'Run',
    matchingSports: {'run', 'trail run', 'virtual run'},
    targetDistanceKm: 5.0,
  ),
  DailyChallengeSpec(
    title: 'Walk 3 km',
    sportName: 'Walk',
    matchingSports: {'walk', 'hike'},
    targetDistanceKm: 3.0,
  ),
  DailyChallengeSpec(
    title: 'Ride 10 km',
    sportName: 'Ride',
    matchingSports: {
      'ride',
      'gravel ride',
      'mountain bike ride',
      'e-bike ride',
      'virtual ride',
    },
    targetDistanceKm: 10.0,
  ),
];

final List<double> distance = [2.5, 5.0, 3.0, 10.0];

/// Returns a deterministic daily challenge for [now] so Home and Record stay aligned all day.
DailyChallengeSpec getTodayDailyChallenge({DateTime? now}) {
  final date = now ?? DateTime.now();
  final daySeed = date.year * 1000 + date.month * 32 + date.day;
  return dailyChallengeCatalog[daySeed % dailyChallengeCatalog.length];
}

double getTodayDistance({DateTime? now}) =>
    getTodayDailyChallenge(now: now).targetDistanceKm;
