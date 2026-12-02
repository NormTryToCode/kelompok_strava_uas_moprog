import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// GPS sampling accuracy preference for [RecordTrackPage].
enum GpsAccuracyMode {
  highAccuracy('High Accuracy'),
  batterySaver('Battery Saver');

  final String label;
  const GpsAccuracyMode(this.label);
}

/// Persistent recording & audio-cue settings for [RecordTrackPage].
class TrackerSettings {
  final bool autoPauseEnabled;
  final double autoPauseSpeedKmh;
  final bool audioCuesEnabled;
  final double splitIntervalKm;
  final bool keepScreenOn;
  final bool liveSegmentsEnabled;
  final GpsAccuracyMode gpsAccuracyMode;

  const TrackerSettings({
    this.autoPauseEnabled = true,
    this.autoPauseSpeedKmh = 0.8,
    this.audioCuesEnabled = true,
    this.splitIntervalKm = 1.0,
    this.keepScreenOn = true,
    this.liveSegmentsEnabled = true,
    this.gpsAccuracyMode = GpsAccuracyMode.highAccuracy,
  });

  TrackerSettings copyWith({
    bool? autoPauseEnabled,
    double? autoPauseSpeedKmh,
    bool? audioCuesEnabled,
    double? splitIntervalKm,
    bool? keepScreenOn,
    bool? liveSegmentsEnabled,
    GpsAccuracyMode? gpsAccuracyMode,
  }) {
    return TrackerSettings(
      autoPauseEnabled: autoPauseEnabled ?? this.autoPauseEnabled,
      autoPauseSpeedKmh: autoPauseSpeedKmh ?? this.autoPauseSpeedKmh,
      audioCuesEnabled: audioCuesEnabled ?? this.audioCuesEnabled,
      splitIntervalKm: splitIntervalKm ?? this.splitIntervalKm,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      liveSegmentsEnabled: liveSegmentsEnabled ?? this.liveSegmentsEnabled,
      gpsAccuracyMode: gpsAccuracyMode ?? this.gpsAccuracyMode,
    );
  }

  String get summaryText {
    final parts = <String>[
      autoPauseEnabled ? 'Auto-pause' : 'Manual pause',
      if (audioCuesEnabled)
        'Audio ${splitIntervalKm == 0.5 ? '0.5' : splitIntervalKm.toStringAsFixed(0)} km'
      else
        'Audio off',
      if (keepScreenOn) 'Screen on',
    ];
    return parts.join(' • ');
  }

  Map<String, dynamic> toJson() => {
    'autoPauseEnabled': autoPauseEnabled,
    'autoPauseSpeedKmh': autoPauseSpeedKmh,
    'audioCuesEnabled': audioCuesEnabled,
    'splitIntervalKm': splitIntervalKm,
    'keepScreenOn': keepScreenOn,
    'liveSegmentsEnabled': liveSegmentsEnabled,
    'gpsAccuracyMode': gpsAccuracyMode.name,
  };

  factory TrackerSettings.fromJson(Map<String, dynamic> json) {
    final rawAccuracy = json['gpsAccuracyMode'] as String? ?? '';
    final accuracy = GpsAccuracyMode.values.firstWhere(
      (mode) => mode.name == rawAccuracy || mode.label == rawAccuracy,
      orElse: () => GpsAccuracyMode.highAccuracy,
    );
    return TrackerSettings(
      autoPauseEnabled: json['autoPauseEnabled'] as bool? ?? true,
      autoPauseSpeedKmh:
          (json['autoPauseSpeedKmh'] as num?)?.toDouble() ?? 0.8,
      audioCuesEnabled: json['audioCuesEnabled'] as bool? ?? true,
      splitIntervalKm: (json['splitIntervalKm'] as num?)?.toDouble() ?? 1.0,
      keepScreenOn: json['keepScreenOn'] as bool? ?? true,
      liveSegmentsEnabled: json['liveSegmentsEnabled'] as bool? ?? true,
      gpsAccuracyMode: accuracy,
    );
  }
}

/// Persists [TrackerSettings] in [SharedPreferences].
class TrackerSettingsStore {
  TrackerSettingsStore._();

  static const String _prefsKey = 'stride_tracker_settings_v1';

  static Future<TrackerSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return const TrackerSettings();
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return const TrackerSettings();
      return TrackerSettings.fromJson(map);
    } catch (_) {
      return const TrackerSettings();
    }
  }

  static Future<void> save(TrackerSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(settings.toJson()));
    } catch (_) {}
  }
}

/// Native Android bridge for screen wakelock (`FLAG_KEEP_SCREEN_ON`) and TTS.
class TrackerNativeBridge {
  TrackerNativeBridge._();

  static const MethodChannel _channel = MethodChannel(
    'kelompok_strava_uas_moprog/tracker_native',
  );

  static Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _channel.invokeMethod<bool>('setKeepScreenOn', {
        'enabled': enabled,
      });
    } catch (_) {}
  }

  static Future<void> speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    try {
      await _channel.invokeMethod<bool>('speak', {'text': trimmed});
    } catch (_) {}
  }

  static Future<void> stopSpeaking() async {
    try {
      await _channel.invokeMethod<bool>('stopSpeaking');
    } catch (_) {}
  }
}
