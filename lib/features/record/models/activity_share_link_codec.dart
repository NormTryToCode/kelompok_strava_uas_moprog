import 'dart:convert';
import 'dart:math' as math;

import 'package:kelompok_strava_uas_moprog/features/record/models/activity_share_template.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';

/// Compact, URL-safe representation of a shared activity for web & in-app preview.
class SharedActivityPayload {
  final String id;
  final String title;
  final String sportName;
  final ActivityShareTemplateType templateType;
  final DateTime startedAt;
  final int movingSeconds;
  final double distanceKm;
  final double elevationGainM;
  final int calories;
  final int avgHeartRateBpm;
  final int maxHeartRateBpm;
  final List<String> trainedMuscles;
  final List<List<double>> routeCoords;
  final bool isStrengthActivity;

  const SharedActivityPayload({
    required this.id,
    required this.title,
    required this.sportName,
    required this.templateType,
    required this.startedAt,
    required this.movingSeconds,
    required this.distanceKm,
    required this.elevationGainM,
    required this.calories,
    required this.avgHeartRateBpm,
    required this.maxHeartRateBpm,
    required this.trainedMuscles,
    required this.routeCoords,
    required this.isStrengthActivity,
  });

  factory SharedActivityPayload.fromActivity(
    RecordedActivityModel activity, {
    ActivityShareTemplateType templateType = ActivityShareTemplateType.neonGlow,
  }) {
    return SharedActivityPayload(
      id: activity.id,
      title: activity.effectiveTitle,
      sportName: activity.sportName,
      templateType: templateType,
      startedAt: activity.startedAt,
      movingSeconds: activity.movingTime.inSeconds,
      distanceKm: _round(activity.distanceKm, 2),
      elevationGainM: _round(activity.elevationGainM, 1),
      calories: activity.calories,
      avgHeartRateBpm: activity.avgHeartRateBpm,
      maxHeartRateBpm: activity.maxHeartRateBpm,
      trainedMuscles: List<String>.unmodifiable(activity.trainedMuscles),
      routeCoords: downsampleRoute(activity.routePoints),
      isStrengthActivity: activity.isStrengthActivity,
    );
  }

  /// Downsamples [points] to at most [maxPoints] `[lat, lng]` pairs while
  /// preserving the start and end coordinates.
  static List<List<double>> downsampleRoute(
    List<TrackPoint> points, {
    int maxPoints = 24,
  }) {
    if (points.isEmpty || maxPoints <= 0) return const [];
    if (points.length <= maxPoints) {
      return points
          .map((p) => [_round(p.lat, 5), _round(p.lng, 5)])
          .toList(growable: false);
    }

    if (maxPoints == 1) {
      final first = points.first;
      return [
        [_round(first.lat, 5), _round(first.lng, 5)],
      ];
    }

    final result = <List<double>>[];
    final step = (points.length - 1) / (maxPoints - 1);
    for (var i = 0; i < maxPoints; i++) {
      final index = (i * step).round().clamp(0, points.length - 1);
      final pt = points[index];
      result.add([_round(pt.lat, 5), _round(pt.lng, 5)]);
    }
    return result;
  }

  static double _round(double value, int decimals) {
    final factor = math.pow(10, decimals).toDouble();
    return (value * factor).round() / factor;
  }

  Map<String, dynamic> toJson() => {
    'v': 1,
    'id': id,
    't': title,
    's': sportName,
    'tpl': templateType.slug,
    'dt': startedAt.toUtc().toIso8601String(),
    'dur': movingSeconds,
    'd': distanceKm,
    'e': elevationGainM,
    'c': calories,
    'hr': avgHeartRateBpm,
    'mhr': maxHeartRateBpm,
    'm': trainedMuscles,
    'r': routeCoords,
    'str': isStrengthActivity,
  };

  factory SharedActivityPayload.fromJson(Map<String, dynamic> json) {
    final rawTemplate = json['tpl'] as String? ?? '';
    final template = ActivityShareTemplateType.values.firstWhere(
      (item) => item.slug == rawTemplate || item.name == rawTemplate,
      orElse: () => ActivityShareTemplateType.neonGlow,
    );

    final rawMuscles = (json['m'] as List?) ?? const [];
    final rawRoute = (json['r'] as List?) ?? const [];
    final parsedRoute = <List<double>>[];
    for (final entry in rawRoute) {
      if (entry is List && entry.length >= 2) {
        final lat = (entry[0] as num?)?.toDouble();
        final lng = (entry[1] as num?)?.toDouble();
        if (lat != null && lng != null) {
          parsedRoute.add([lat, lng]);
        }
      }
    }

    return SharedActivityPayload(
      id: json['id'] as String? ?? 'shared',
      title: json['t'] as String? ?? 'Stride Activity',
      sportName: json['s'] as String? ?? 'Run',
      templateType: template,
      startedAt:
          DateTime.tryParse(json['dt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      movingSeconds: (json['dur'] as num?)?.toInt() ?? 0,
      distanceKm: (json['d'] as num?)?.toDouble() ?? 0,
      elevationGainM: (json['e'] as num?)?.toDouble() ?? 0,
      calories: (json['c'] as num?)?.toInt() ?? 0,
      avgHeartRateBpm: (json['hr'] as num?)?.toInt() ?? 0,
      maxHeartRateBpm: (json['mhr'] as num?)?.toInt() ?? 0,
      trainedMuscles: rawMuscles.map((e) => e.toString()).toList(),
      routeCoords: parsedRoute,
      isStrengthActivity: json['str'] as bool? ?? false,
    );
  }

  /// Reconstructs a [RecordedActivityModel] suitable for rendering with
  /// [ActivityShareTemplateCard].
  RecordedActivityModel toPreviewModel() {
    final duration = Duration(seconds: math.max(0, movingSeconds));
    final points = routeCoords
        .map(
          (pair) => TrackPoint(
            lat: pair[0],
            lng: pair[1],
            elevationM: 0,
            timestamp: startedAt,
            distanceKm: 0,
            speedKmh: 0,
            paceMinPerKm: 0,
            powerWatts: 0,
            cadenceSpm: 0,
          ),
        )
        .toList(growable: false);

    return RecordedActivityModel(
      id: id,
      sportName: sportName,
      title: title,
      startedAt: startedAt,
      endedAt: startedAt.add(duration),
      movingTime: duration,
      elapsedTime: duration,
      distanceKm: distanceKm,
      elevationGainM: elevationGainM,
      calories: calories,
      avgHeartRateBpm: avgHeartRateBpm,
      maxHeartRateBpm: maxHeartRateBpm,
      trainedMuscles: trainedMuscles,
      routePoints: points,
    );
  }
}

/// Encodes and decodes stateless Base64URL activity share links and deep links.
class ActivityShareLinkCodec {
  ActivityShareLinkCodec._();

  static const String defaultWebViewerBaseUrl =
      'https://normtrytocode.github.io/kelompok_strava_uas_moprog/';
  static const String deepLinkScheme = 'stride';
  static const String deepLinkHost = 'activity';

  static String encodePayload(SharedActivityPayload payload) {
    final jsonString = jsonEncode(payload.toJson());
    final encoded = base64Url.encode(utf8.encode(jsonString));
    return encoded.replaceAll('=', '');
  }

  static SharedActivityPayload? decodePayload(String encoded) {
    final trimmed = encoded.trim();
    if (trimmed.isEmpty) return null;
    try {
      final normalized = base64Url.normalize(trimmed);
      final decodedBytes = base64Url.decode(normalized);
      final jsonMap = jsonDecode(utf8.decode(decodedBytes));
      if (jsonMap is! Map<String, dynamic>) return null;
      return SharedActivityPayload.fromJson(jsonMap);
    } catch (_) {
      return null;
    }
  }

  static String buildShareUrl(
    RecordedActivityModel activity, {
    ActivityShareTemplateType templateType = ActivityShareTemplateType.neonGlow,
    String baseUrl = defaultWebViewerBaseUrl,
  }) {
    final payload = SharedActivityPayload.fromActivity(
      activity,
      templateType: templateType,
    );
    final encoded = encodePayload(payload);
    final normalizedBase = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    return '$normalizedBase#a=$encoded';
  }

  static String buildDeepLink(
    RecordedActivityModel activity, {
    ActivityShareTemplateType templateType = ActivityShareTemplateType.neonGlow,
  }) {
    final payload = SharedActivityPayload.fromActivity(
      activity,
      templateType: templateType,
    );
    final encoded = encodePayload(payload);
    final safeId = Uri.encodeComponent(activity.id);
    return '$deepLinkScheme://$deepLinkHost/$safeId?a=$encoded';
  }

  static SharedActivityPayload? decodeUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final queryToken = uri.queryParameters['a'];
      if (queryToken != null && queryToken.isNotEmpty) {
        final decoded = decodePayload(queryToken);
        if (decoded != null) return decoded;
      }

      if (uri.fragment.isNotEmpty) {
        final fragment = uri.fragment;
        if (fragment.startsWith('a=')) {
          final decoded = decodePayload(fragment.substring(2));
          if (decoded != null) return decoded;
        }
        final fragmentParams = Uri.splitQueryString(fragment);
        final fragmentToken = fragmentParams['a'];
        if (fragmentToken != null && fragmentToken.isNotEmpty) {
          final decoded = decodePayload(fragmentToken);
          if (decoded != null) return decoded;
        }
      }
    }

    return decodePayload(trimmed);
  }
}
