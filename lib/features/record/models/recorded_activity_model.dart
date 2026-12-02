import 'dart:math' as math;

import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/record_sport_catalog.dart';

/// Supported gear types in the Add Gear flow.
enum GearType {
  shoes('Shoes'),
  bike('Bike');

  final String label;
  const GearType(this.label);
}

/// Athlete gear item (running/walking shoes or cycling bike).
class GearItem {
  final String id;
  final GearType type;
  final List<String> defaultSports;
  final String brand;
  final String model;
  final String nickname;
  final String notes;
  final int? notifyAtKm;
  final String? bikeType;
  final double? weightKg;
  final DateTime createdAt;

  const GearItem({
    required this.id,
    required this.type,
    this.defaultSports = const [],
    this.brand = '',
    this.model = '',
    this.nickname = '',
    this.notes = '',
    this.notifyAtKm,
    this.bikeType,
    this.weightKg,
    required this.createdAt,
  });

  /// Formats Shoes as "{Shoe_Brand} {Model} {Nickname}".
  String get displayLabel {
    final parts = [
      brand.trim(),
      model.trim(),
      nickname.trim(),
    ].where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) {
      return type.label;
    }
    return parts.join(' ');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'defaultSports': defaultSports,
    'brand': brand,
    'model': model,
    'nickname': nickname,
    'notes': notes,
    'notifyAtKm': notifyAtKm,
    'bikeType': bikeType,
    'weightKg': weightKg,
    'createdAt': createdAt.toIso8601String(),
  };

  factory GearItem.fromJson(Map<String, dynamic> json) {
    return GearItem(
      id: json['id'] as String? ?? '',
      type: GearType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => GearType.shoes,
      ),
      defaultSports: ((json['defaultSports'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      nickname: json['nickname'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      notifyAtKm: (json['notifyAtKm'] as num?)?.toInt(),
      bikeType: json['bikeType'] as String?,
      weightKg: (json['weightKg'] as num?)?.toDouble(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Visibility levels for a saved activity.
enum ActivityVisibility {
  everyone('Everyone'),
  followers('Followers'),
  onlyYou('Only You');

  final String label;
  const ActivityVisibility(this.label);
}

/// Perceived exertion levels on the Save Activity slider.
enum PerceivedExertionLevel {
  easy(
    'Easy',
    'Easy effort means a comfortable, conversational pace you could sustain for a long time without strain.',
  ),
  moderate(
    'Moderate',
    'Moderate effort feels steady and purposeful—your breathing deepens, but you remain in control.',
  ),
  hard(
    'Hard',
    'Hard effort pushes your aerobic threshold; speaking more than a few words feels challenging.',
  ),
  maxEffort(
    'Max Effort',
    'Max Effort is an all-out push at peak intensity that can only be sustained for short bursts.',
  );

  final String label;
  final String description;
  const PerceivedExertionLevel(this.label, this.description);
}

/// A single GPS & telemetry sample along a recorded route.
class TrackPoint {
  final double lat;
  final double lng;
  final double elevationM;
  final DateTime timestamp;
  final double distanceKm;
  final double speedKmh;
  final double paceMinPerKm;
  final double powerWatts;
  final int cadenceSpm;

  const TrackPoint({
    required this.lat,
    required this.lng,
    required this.elevationM,
    required this.timestamp,
    required this.distanceKm,
    required this.speedKmh,
    required this.paceMinPerKm,
    required this.powerWatts,
    required this.cadenceSpm,
  });

  Map<String, dynamic> toJson() => {
    'lat': lat,
    'lng': lng,
    'elevationM': elevationM,
    'timestamp': timestamp.toIso8601String(),
    'distanceKm': distanceKm,
    'speedKmh': speedKmh,
    'paceMinPerKm': paceMinPerKm,
    'powerWatts': powerWatts,
    'cadenceSpm': cadenceSpm,
  };

  factory TrackPoint.fromJson(Map<String, dynamic> json) {
    return TrackPoint(
      lat: (json['lat'] as num?)?.toDouble() ?? 0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0,
      elevationM: (json['elevationM'] as num?)?.toDouble() ?? 0,
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
      speedKmh: (json['speedKmh'] as num?)?.toDouble() ?? 0,
      paceMinPerKm: (json['paceMinPerKm'] as num?)?.toDouble() ?? 6.0,
      powerWatts: (json['powerWatts'] as num?)?.toDouble() ?? 150,
      cadenceSpm: (json['cadenceSpm'] as num?)?.toInt() ?? 140,
    );
  }
}

/// Represents one lap / split in Workout Analysis.
class ActivityLap {
  final int lapNumber;
  final double distanceKm;
  final Duration duration;
  final double avgPaceMinPerKm;

  const ActivityLap({
    required this.lapNumber,
    required this.distanceKm,
    required this.duration,
    required this.avgPaceMinPerKm,
  });

  Map<String, dynamic> toJson() => {
    'lapNumber': lapNumber,
    'distanceKm': distanceKm,
    'durationSeconds': duration.inSeconds,
    'avgPaceMinPerKm': avgPaceMinPerKm,
  };

  factory ActivityLap.fromJson(Map<String, dynamic> json) {
    return ActivityLap(
      lapNumber: (json['lapNumber'] as num?)?.toInt() ?? 1,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
      duration: Duration(
        seconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      ),
      avgPaceMinPerKm: (json['avgPaceMinPerKm'] as num?)?.toDouble() ?? 6.0,
    );
  }
}

/// Segment result displayed in the Results screen.
class ActivitySegmentResult {
  final String name;
  final double distanceKm;
  final Duration time;
  final String badge;

  const ActivitySegmentResult({
    required this.name,
    required this.distanceKm,
    required this.time,
    this.badge = '',
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'distanceKm': distanceKm,
    'timeSeconds': time.inSeconds,
    'badge': badge,
  };

  factory ActivitySegmentResult.fromJson(Map<String, dynamic> json) {
    return ActivitySegmentResult(
      name: json['name'] as String? ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
      time: Duration(seconds: (json['timeSeconds'] as num?)?.toInt() ?? 0),
      badge: json['badge'] as String? ?? '',
    );
  }
}

/// Best effort result displayed in the Results screen.
class ActivityBestEffort {
  final String distanceLabel;
  final Duration time;
  final String achievement;

  const ActivityBestEffort({
    required this.distanceLabel,
    required this.time,
    this.achievement = '',
  });

  Map<String, dynamic> toJson() => {
    'distanceLabel': distanceLabel,
    'timeSeconds': time.inSeconds,
    'achievement': achievement,
  };

  factory ActivityBestEffort.fromJson(Map<String, dynamic> json) {
    return ActivityBestEffort(
      distanceLabel: json['distanceLabel'] as String? ?? '',
      time: Duration(seconds: (json['timeSeconds'] as num?)?.toInt() ?? 0),
      achievement: json['achievement'] as String? ?? '',
    );
  }
}

/// Comment item inside the Discussion page for a recorded activity.
class ActivityComment {
  final String id;
  final String author;
  final String text;
  final DateTime createdAt;

  const ActivityComment({
    required this.id,
    required this.author,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'author': author,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ActivityComment.fromJson(Map<String, dynamic> json) {
    return ActivityComment(
      id: json['id'] as String? ?? '',
      author: json['author'] as String? ?? 'You',
      text: json['text'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Complete recorded activity entity supporting Save, Edit, Review, Charts, Results, Discussion, and Share.
class RecordedActivityModel {
  final String id;
  final String userId;
  final String sportName;
  final String title;
  final String description;
  final String privateNote;
  final DateTime startedAt;
  final DateTime endedAt;
  final Duration movingTime;
  final Duration elapsedTime;
  final double distanceKm;
  final double elevationGainM;
  final double maxElevationM;
  final double avgSpeedKmh;
  final int calories;
  final List<String> mediaPaths;
  final List<String> activityTags;
  final PerceivedExertionLevel? perceivedExertion;
  final GearItem? gear;
  final ActivityVisibility visibility;
  final bool hideStartTime;
  final bool hidePace;
  final bool hideCalories;
  final bool muteFromFeeds;
  final bool hideMapStartEnd;
  final bool routeSaved;
  final List<TrackPoint> routePoints;
  final List<ActivityLap> laps;
  final List<ActivitySegmentResult> segments;
  final List<ActivityBestEffort> bestEfforts;
  final int achievementsCount;
  final int streakWeeks;
  final List<ActivityComment> comments;
  final List<HeartRateSample> heartRateSamples;
  final int avgHeartRateBpm;
  final int maxHeartRateBpm;
  final List<String> trainedMuscles;
  final List<StrengthSetLog> strengthSets;

  const RecordedActivityModel({
    required this.id,
    this.userId = '',
    required this.sportName,
    this.title = '',
    this.description = '',
    this.privateNote = '',
    required this.startedAt,
    required this.endedAt,
    required this.movingTime,
    required this.elapsedTime,
    required this.distanceKm,
    this.elevationGainM = 0,
    this.maxElevationM = 0,
    this.avgSpeedKmh = 0,
    this.calories = 0,
    this.mediaPaths = const [],
    this.activityTags = const [],
    this.perceivedExertion,
    this.gear,
    this.visibility = ActivityVisibility.everyone,
    this.hideStartTime = false,
    this.hidePace = false,
    this.hideCalories = false,
    this.muteFromFeeds = false,
    this.hideMapStartEnd = false,
    this.routeSaved = false,
    this.routePoints = const [],
    this.laps = const [],
    this.segments = const [],
    this.bestEfforts = const [],
    this.achievementsCount = 0,
    this.streakWeeks = 0,
    this.comments = const [],
    this.heartRateSamples = const [],
    this.avgHeartRateBpm = 0,
    this.maxHeartRateBpm = 0,
    this.trainedMuscles = const [],
    this.strengthSets = const [],
  });

  bool get isStrengthActivity => RecordSportCatalog.isStrengthSportName(sportName);

  static String defaultTitleFor(String sportName, DateTime time) {
    final h = time.hour;
    final period = switch (h) {
      >= 5 && <= 11 => 'Morning',
      >= 12 && <= 16 => 'Afternoon',
      >= 17 && <= 20 => 'Evening',
      _ => 'Night',
    };
    return '$period $sportName';
  }

  String get effectiveTitle =>
      title.trim().isEmpty ? defaultTitleFor(sportName, startedAt) : title.trim();

  double get avgPaceMinPerKm {
    if (distanceKm <= 0 || movingTime.inSeconds <= 0) return 0;
    return (movingTime.inSeconds / 60.0) / distanceKm;
  }

  double get avgElapsedPaceMinPerKm {
    if (distanceKm <= 0 || elapsedTime.inSeconds <= 0) return 0;
    return (elapsedTime.inSeconds / 60.0) / distanceKm;
  }

  double get fastestSplitMinPerKm {
    if (laps.isEmpty) return avgPaceMinPerKm;
    return laps
        .map((l) => l.avgPaceMinPerKm)
        .reduce((a, b) => a < b ? a : b);
  }

  double get _sampledDurationSeconds {
    var total = 0.0;
    for (var i = 1; i < routePoints.length; i++) {
      final dt =
          routePoints[i].timestamp
              .difference(routePoints[i - 1].timestamp)
              .inMilliseconds /
          1000.0;
      total += dt.clamp(0.0, 30.0);
    }
    return total;
  }

  double get _effectiveWeightDenominator {
    final sampled = _sampledDurationSeconds;
    final moving = movingTime.inSeconds.toDouble();
    if (moving > 0) return math.max(sampled, moving);
    return sampled;
  }

  int get avgPowerWatts {
    if (routePoints.isEmpty) return 0;
    if (routePoints.length == 1) return routePoints.first.powerWatts.round();
    final denom = _effectiveWeightDenominator;
    if (denom <= 0) {
      final sum = routePoints.fold<double>(0, (acc, p) => acc + p.powerWatts);
      return (sum / routePoints.length).round();
    }
    var weightedSum = 0.0;
    for (var i = 1; i < routePoints.length; i++) {
      final dt =
          (routePoints[i].timestamp
                      .difference(routePoints[i - 1].timestamp)
                      .inMilliseconds /
                  1000.0)
              .clamp(0.0, 30.0);
      final avgSegmentPower =
          (routePoints[i - 1].powerWatts + routePoints[i].powerWatts) / 2.0;
      weightedSum += avgSegmentPower * dt;
    }
    return (weightedSum / denom).round();
  }

  int get maxPowerWatts {
    if (routePoints.isEmpty) return 0;
    return routePoints
        .map((p) => p.powerWatts.round())
        .reduce((a, b) => a > b ? a : b);
  }

  int get weightedAvgPowerWatts {
    final avg = avgPowerWatts;
    if (avg <= 0) return 0;
    if (routePoints.length < 2) return avg;
    final denom = _effectiveWeightDenominator;
    if (denom <= 0) return avg;
    var fourthSum = 0.0;
    for (var i = 1; i < routePoints.length; i++) {
      final dt =
          (routePoints[i].timestamp
                      .difference(routePoints[i - 1].timestamp)
                      .inMilliseconds /
                  1000.0)
              .clamp(0.0, 30.0);
      final p =
          (routePoints[i - 1].powerWatts + routePoints[i].powerWatts) / 2.0;
      fourthSum += math.pow(p, 4) * dt;
    }
    final np = math.pow(fourthSum / denom, 0.25).round();
    return math.max(avg, np);
  }

  int get totalWorkKj =>
      ((avgPowerWatts * movingTime.inSeconds) / 1000.0).round();

  int get trainingLoad {
    if (avgPowerWatts <= 0 || movingTime.inSeconds <= 0) return 0;
    return math.max(1, ((movingTime.inMinutes * intensityPercent) / 65).round());
  }

  int get intensityPercent {
    if (avgPowerWatts <= 0) return 0;
    return ((avgPowerWatts / 240.0) * 100).clamp(1, 100).round();
  }

  int get avgCadenceSpm {
    if (routePoints.isEmpty) return 0;
    if (routePoints.length == 1) return routePoints.first.cadenceSpm;
    final denom = _effectiveWeightDenominator;
    if (denom <= 0) {
      final sum = routePoints.fold<int>(0, (acc, p) => acc + p.cadenceSpm);
      return (sum / routePoints.length).round();
    }
    var weightedSum = 0.0;
    for (var i = 1; i < routePoints.length; i++) {
      final dt =
          (routePoints[i].timestamp
                      .difference(routePoints[i - 1].timestamp)
                      .inMilliseconds /
                  1000.0)
              .clamp(0.0, 30.0);
      final avgSegmentCadence =
          (routePoints[i - 1].cadenceSpm + routePoints[i].cadenceSpm) / 2.0;
      weightedSum += avgSegmentCadence * dt;
    }
    return (weightedSum / denom).round();
  }

  int get maxCadenceSpm {
    if (routePoints.isEmpty) return 0;
    return routePoints.map((p) => p.cadenceSpm).reduce((a, b) => a > b ? a : b);
  }

  bool isVisibleTo({
    required String viewerUid,
    bool isFollowingOwner = false,
  }) {
    if (userId.isEmpty || userId == viewerUid) return true;
    return switch (visibility) {
      ActivityVisibility.everyone => true,
      ActivityVisibility.followers => isFollowingOwner,
      ActivityVisibility.onlyYou => false,
    };
  }

  RecordedActivityModel copyWith({
    String? id,
    String? userId,
    String? sportName,
    String? title,
    String? description,
    String? privateNote,
    DateTime? startedAt,
    DateTime? endedAt,
    Duration? movingTime,
    Duration? elapsedTime,
    double? distanceKm,
    double? elevationGainM,
    double? maxElevationM,
    double? avgSpeedKmh,
    int? calories,
    List<String>? mediaPaths,
    List<String>? activityTags,
    PerceivedExertionLevel? perceivedExertion,
    bool clearExertion = false,
    GearItem? gear,
    bool clearGear = false,
    ActivityVisibility? visibility,
    bool? hideStartTime,
    bool? hidePace,
    bool? hideCalories,
    bool? muteFromFeeds,
    bool? hideMapStartEnd,
    bool? routeSaved,
    List<TrackPoint>? routePoints,
    List<ActivityLap>? laps,
    List<ActivitySegmentResult>? segments,
    List<ActivityBestEffort>? bestEfforts,
    int? achievementsCount,
    int? streakWeeks,
    List<ActivityComment>? comments,
    List<HeartRateSample>? heartRateSamples,
    int? avgHeartRateBpm,
    int? maxHeartRateBpm,
    List<String>? trainedMuscles,
    List<StrengthSetLog>? strengthSets,
  }) {
    return RecordedActivityModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      sportName: sportName ?? this.sportName,
      title: title ?? this.title,
      description: description ?? this.description,
      privateNote: privateNote ?? this.privateNote,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      movingTime: movingTime ?? this.movingTime,
      elapsedTime: elapsedTime ?? this.elapsedTime,
      distanceKm: distanceKm ?? this.distanceKm,
      elevationGainM: elevationGainM ?? this.elevationGainM,
      maxElevationM: maxElevationM ?? this.maxElevationM,
      avgSpeedKmh: avgSpeedKmh ?? this.avgSpeedKmh,
      calories: calories ?? this.calories,
      mediaPaths: mediaPaths ?? this.mediaPaths,
      activityTags: activityTags ?? this.activityTags,
      perceivedExertion: clearExertion
          ? null
          : (perceivedExertion ?? this.perceivedExertion),
      gear: clearGear ? null : (gear ?? this.gear),
      visibility: visibility ?? this.visibility,
      hideStartTime: hideStartTime ?? this.hideStartTime,
      hidePace: hidePace ?? this.hidePace,
      hideCalories: hideCalories ?? this.hideCalories,
      muteFromFeeds: muteFromFeeds ?? this.muteFromFeeds,
      hideMapStartEnd: hideMapStartEnd ?? this.hideMapStartEnd,
      routeSaved: routeSaved ?? this.routeSaved,
      routePoints: routePoints ?? this.routePoints,
      laps: laps ?? this.laps,
      segments: segments ?? this.segments,
      bestEfforts: bestEfforts ?? this.bestEfforts,
      achievementsCount: achievementsCount ?? this.achievementsCount,
      streakWeeks: streakWeeks ?? this.streakWeeks,
      comments: comments ?? this.comments,
      heartRateSamples: heartRateSamples ?? this.heartRateSamples,
      avgHeartRateBpm: avgHeartRateBpm ?? this.avgHeartRateBpm,
      maxHeartRateBpm: maxHeartRateBpm ?? this.maxHeartRateBpm,
      trainedMuscles: trainedMuscles ?? this.trainedMuscles,
      strengthSets: strengthSets ?? this.strengthSets,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'sportName': sportName,
    'title': title,
    'description': description,
    'privateNote': privateNote,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'movingTimeSeconds': movingTime.inSeconds,
    'elapsedTimeSeconds': elapsedTime.inSeconds,
    'distanceKm': distanceKm,
    'elevationGainM': elevationGainM,
    'maxElevationM': maxElevationM,
    'avgSpeedKmh': avgSpeedKmh,
    'calories': calories,
    'mediaPaths': mediaPaths,
    'activityTags': activityTags,
    'perceivedExertion': perceivedExertion?.name,
    'gear': gear?.toJson(),
    'visibility': visibility.name,
    'hideStartTime': hideStartTime,
    'hidePace': hidePace,
    'hideCalories': hideCalories,
    'muteFromFeeds': muteFromFeeds,
    'hideMapStartEnd': hideMapStartEnd,
    'routeSaved': routeSaved,
    'routePoints': routePoints.map((p) => p.toJson()).toList(),
    'laps': laps.map((l) => l.toJson()).toList(),
    'segments': segments.map((s) => s.toJson()).toList(),
    'bestEfforts': bestEfforts.map((b) => b.toJson()).toList(),
    'achievementsCount': achievementsCount,
    'streakWeeks': streakWeeks,
    'comments': comments.map((c) => c.toJson()).toList(),
    'heartRateSamples': heartRateSamples.map((s) => s.toJson()).toList(),
    'avgHeartRateBpm': avgHeartRateBpm,
    'maxHeartRateBpm': maxHeartRateBpm,
    'trainedMuscles': trainedMuscles,
    'strengthSets': strengthSets.map((s) => s.toJson()).toList(),
  };

  factory RecordedActivityModel.fromJson(Map<String, dynamic> json) {
    return RecordedActivityModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      sportName: json['sportName'] as String? ?? 'Run',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      privateNote: json['privateNote'] as String? ?? '',
      startedAt:
          DateTime.tryParse(json['startedAt'] as String? ?? '') ??
          DateTime.now(),
      endedAt:
          DateTime.tryParse(json['endedAt'] as String? ?? '') ?? DateTime.now(),
      movingTime: Duration(
        seconds: (json['movingTimeSeconds'] as num?)?.toInt() ?? 0,
      ),
      elapsedTime: Duration(
        seconds: (json['elapsedTimeSeconds'] as num?)?.toInt() ?? 0,
      ),
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
      elevationGainM: (json['elevationGainM'] as num?)?.toDouble() ?? 0,
      maxElevationM: (json['maxElevationM'] as num?)?.toDouble() ?? 0,
      avgSpeedKmh: (json['avgSpeedKmh'] as num?)?.toDouble() ?? 0,
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      mediaPaths: ((json['mediaPaths'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      activityTags: ((json['activityTags'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      perceivedExertion: json['perceivedExertion'] == null
          ? null
          : PerceivedExertionLevel.values.firstWhere(
              (v) => v.name == json['perceivedExertion'],
              orElse: () => PerceivedExertionLevel.moderate,
            ),
      gear: json['gear'] is Map<String, dynamic>
          ? GearItem.fromJson(json['gear'] as Map<String, dynamic>)
          : null,
      visibility: ActivityVisibility.values.firstWhere(
        (v) => v.name == json['visibility'],
        orElse: () => ActivityVisibility.everyone,
      ),
      hideStartTime: json['hideStartTime'] as bool? ?? false,
      hidePace: json['hidePace'] as bool? ?? false,
      hideCalories: json['hideCalories'] as bool? ?? false,
      muteFromFeeds: json['muteFromFeeds'] as bool? ?? false,
      hideMapStartEnd: json['hideMapStartEnd'] as bool? ?? false,
      routeSaved: json['routeSaved'] as bool? ?? false,
      routePoints: ((json['routePoints'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TrackPoint.fromJson)
          .toList(),
      laps: ((json['laps'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ActivityLap.fromJson)
          .toList(),
      segments: ((json['segments'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ActivitySegmentResult.fromJson)
          .toList(),
      bestEfforts: ((json['bestEfforts'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ActivityBestEffort.fromJson)
          .toList(),
      achievementsCount: (json['achievementsCount'] as num?)?.toInt() ?? 0,
      streakWeeks: (json['streakWeeks'] as num?)?.toInt() ?? 0,
      comments: ((json['comments'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ActivityComment.fromJson)
          .toList(),
      heartRateSamples: ((json['heartRateSamples'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(HeartRateSample.fromJson)
          .toList(),
      avgHeartRateBpm: (json['avgHeartRateBpm'] as num?)?.toInt() ?? 0,
      maxHeartRateBpm: (json['maxHeartRateBpm'] as num?)?.toInt() ?? 0,
      trainedMuscles: ((json['trainedMuscles'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      strengthSets: ((json['strengthSets'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StrengthSetLog.fromJson)
          .toList(),
    );
  }
}

/// Builds finalized telemetry, laps, and fallback sample route when indoors with 0 GPS delta.
class ActivityTelemetryBuilder {
  ActivityTelemetryBuilder._();

  static RecordedActivityModel buildFinalized({
    required String id,
    required String sportName,
    required String title,
    required String description,
    required String privateNote,
    required DateTime startedAt,
    required DateTime endedAt,
    required Duration movingTime,
    required Duration elapsedTime,
    required double rawDistanceKm,
    required double rawElevationGainM,
    required List<TrackPoint> rawRoutePoints,
    required List<String> mediaPaths,
    required List<String> activityTags,
    required PerceivedExertionLevel? perceivedExertion,
    required GearItem? gear,
    required ActivityVisibility visibility,
    required bool hideStartTime,
    required bool hidePace,
    required bool hideCalories,
    required bool muteFromFeeds,
    double? anchorLat,
    double? anchorLng,
    int streakWeeks = 0,
    List<HeartRateSample> heartRateSamples = const [],
    int avgHeartRateBpm = 0,
    int maxHeartRateBpm = 0,
    List<String> trainedMuscles = const [],
    List<StrengthSetLog> strengthSets = const [],
    double athleteWeightKg = 70.0,
  }) {
    final isStrength = RecordSportCatalog.isStrengthSportName(sportName);
    if (isStrength) {
      final resolvedAvgHr = avgHeartRateBpm > 0
          ? avgHeartRateBpm
          : HeartRateEngine.averageBpm(heartRateSamples);
      final resolvedMaxHr = maxHeartRateBpm > 0
          ? maxHeartRateBpm
          : HeartRateEngine.maxBpm(heartRateSamples);
      final effectiveElapsed =
          elapsedTime >= movingTime ? elapsedTime : movingTime;
      final calories = resolvedAvgHr > 0
          ? HeartRateEngine.estimateStrengthCalories(
              avgBpm: resolvedAvgHr,
              duration: movingTime,
              weightKg: athleteWeightKg,
            )
          : HeartRateEngine.estimateStrengthCaloriesFallback(
              duration: movingTime,
              weightKg: athleteWeightKg,
            );
      return RecordedActivityModel(
        id: id,
        sportName: sportName,
        title: title,
        description: description,
        privateNote: privateNote,
        startedAt: startedAt,
        endedAt: endedAt,
        movingTime: movingTime,
        elapsedTime: effectiveElapsed,
        distanceKm: 0,
        elevationGainM: 0,
        maxElevationM: 0,
        avgSpeedKmh: 0,
        calories: calories,
        mediaPaths: mediaPaths,
        activityTags: activityTags,
        perceivedExertion: perceivedExertion,
        gear: gear,
        visibility: visibility,
        hideStartTime: hideStartTime,
        hidePace: hidePace,
        hideCalories: hideCalories,
        muteFromFeeds: muteFromFeeds,
        routePoints: const [],
        laps: const [],
        segments: const [],
        bestEfforts: const [],
        achievementsCount: 0,
        streakWeeks: streakWeeks,
        heartRateSamples: heartRateSamples,
        avgHeartRateBpm: resolvedAvgHr,
        maxHeartRateBpm: resolvedMaxHr,
        trainedMuscles: trainedMuscles,
        strengthSets: strengthSets,
      );
    }

    final isWalk = sportName.toLowerCase().contains('walk');
    final List<TrackPoint> routePoints = rawRoutePoints;
    final double distanceKm = rawDistanceKm;
    final double elevationGainM = rawElevationGainM;

    final effectiveMoving = movingTime;
    final effectiveElapsed = elapsedTime >= effectiveMoving
        ? elapsedTime
        : effectiveMoving;

    final maxElevation = routePoints.isEmpty
        ? elevationGainM
        : routePoints.map((p) => p.elevationM).reduce((a, b) => a > b ? a : b);
    final avgSpeed = effectiveMoving.inSeconds > 0 && distanceKm > 0
        ? distanceKm / (effectiveMoving.inSeconds / 3600.0)
        : 0.0;
    final calories = ((distanceKm * (isWalk ? 58 : 74))).round();

    final laps = distanceKm > 0
        ? _buildLaps(
            distanceKm: distanceKm,
            movingTime: effectiveMoving,
            routePoints: routePoints,
          )
        : const <ActivityLap>[];

    const segments = <ActivitySegmentResult>[];
    final bestEfforts = _computeBestEfforts(routePoints);

    return RecordedActivityModel(
      id: id,
      sportName: sportName,
      title: title,
      description: description,
      privateNote: privateNote,
      startedAt: startedAt,
      endedAt: endedAt,
      movingTime: effectiveMoving,
      elapsedTime: effectiveElapsed,
      distanceKm: distanceKm,
      elevationGainM: elevationGainM,
      maxElevationM: maxElevation,
      avgSpeedKmh: avgSpeed,
      calories: calories,
      mediaPaths: mediaPaths,
      activityTags: activityTags,
      perceivedExertion: perceivedExertion,
      gear: gear,
      visibility: visibility,
      hideStartTime: hideStartTime,
      hidePace: hidePace,
      hideCalories: hideCalories,
      muteFromFeeds: muteFromFeeds,
      routePoints: routePoints,
      laps: laps,
      segments: segments,
      bestEfforts: bestEfforts,
      achievementsCount: bestEfforts.length,
      streakWeeks: streakWeeks,
    );
  }

  static List<ActivityBestEffort> _computeBestEfforts(
    List<TrackPoint> routePoints,
  ) {
    if (routePoints.length < 2) return const <ActivityBestEffort>[];

    const targets = <({String label, double km})>[
      (label: '400m', km: 0.4),
      (label: '1/2 Mile', km: 0.804672),
      (label: '1K', km: 1.0),
      (label: '5K', km: 5.0),
    ];

    final totalKm = routePoints.last.distanceKm;
    final results = <ActivityBestEffort>[];

    for (final target in targets) {
      if (totalKm < target.km) continue;
      int? bestSeconds;
      var right = 0;

      for (var left = 0; left < routePoints.length; left++) {
        while (right < routePoints.length &&
            (routePoints[right].distanceKm - routePoints[left].distanceKm) <
                target.km) {
          right++;
        }
        if (right >= routePoints.length) break;

        final segDist =
            routePoints[right].distanceKm - routePoints[left].distanceKm;
        final segSec = routePoints[right].timestamp
            .difference(routePoints[left].timestamp)
            .inSeconds;
        if (segDist <= 0 || segSec <= 0) continue;

        final scaledSec = math.max(1, (segSec * (target.km / segDist)).round());
        if (bestSeconds == null || scaledSec < bestSeconds) {
          bestSeconds = scaledSec;
        }
      }

      if (bestSeconds != null) {
        results.add(
          ActivityBestEffort(
            distanceLabel: target.label,
            time: Duration(seconds: bestSeconds),
            achievement: '',
          ),
        );
      }
    }

    return results;
  }

  static List<ActivityLap> _buildLaps({
    required double distanceKm,
    required Duration movingTime,
    required List<TrackPoint> routePoints,
  }) {
    final lapCount = math.max(1, distanceKm.ceil());
    final laps = <ActivityLap>[];
    for (var i = 0; i < lapCount; i++) {
      final isLast = i == lapCount - 1;
      final lapDist = isLast
          ? math.max(0.1, distanceKm - i)
          : 1.0;
      final share = distanceKm > 0 ? lapDist / distanceKm : 1.0 / lapCount;
      final lapDur = Duration(
        seconds: math.max(30, (movingTime.inSeconds * share).round()),
      );
      final pace = lapDist > 0 ? (lapDur.inSeconds / 60.0) / lapDist : 6.0;
      laps.add(
        ActivityLap(
          lapNumber: i + 1,
          distanceKm: double.parse(lapDist.toStringAsFixed(2)),
          duration: lapDur,
          avgPaceMinPerKm: pace,
        ),
      );
    }
    return laps;
  }
}
