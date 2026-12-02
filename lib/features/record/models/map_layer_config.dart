import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Real tile map sources available on [RecordTrackPage] (zero API-key tiles).
enum TrackerMapType {
  standard(
    label: 'Standard',
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    subdomains: [],
    attribution: 'OpenStreetMap contributors (tile.openstreetmap.org)',
  ),
  dark(
    label: 'Dark',
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    subdomains: [],
    useDarkFilter: true,
    attribution: 'OpenStreetMap contributors (Obsidian Dark Filter)',
  ),
  satellite(
    label: 'Satellite',
    urlTemplate:
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
    subdomains: [],
    attribution: 'Esri World Imagery',
  ),
  hybrid(
    label: 'Hybrid',
    urlTemplate:
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
    overlayUrlTemplate:
        'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
    subdomains: [],
    attribution: 'Esri World Imagery & Reference Labels',
  ),
  topo(
    label: 'Topo',
    urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
    subdomains: ['a', 'b', 'c'],
    attribution: 'OpenTopoMap (CC-BY-SA)',
  );

  final String label;
  final String urlTemplate;
  final String? overlayUrlTemplate;
  final List<String> subdomains;
  final bool useDarkFilter;
  final String attribution;

  const TrackerMapType({
    required this.label,
    required this.urlTemplate,
    this.overlayUrlTemplate,
    required this.subdomains,
    this.useDarkFilter = false,
    required this.attribution,
  });
}

/// Active map base layer and overlay configuration for [RecordTrackPage].
class MapLayerConfig {
  static const String trailOverlayUrl =
      'https://tile.waymarkedtrails.org/cycling/{z}/{x}/{y}.png';

  final TrackerMapType mapType;
  final bool showPersonalHeatmap;
  final bool showPointsOfInterest;
  final bool showTrailOverlay;

  const MapLayerConfig({
    this.mapType = TrackerMapType.standard,
    this.showPersonalHeatmap = false,
    this.showPointsOfInterest = false,
    this.showTrailOverlay = false,
  });

  MapLayerConfig copyWith({
    TrackerMapType? mapType,
    bool? showPersonalHeatmap,
    bool? showPointsOfInterest,
    bool? showTrailOverlay,
  }) {
    return MapLayerConfig(
      mapType: mapType ?? this.mapType,
      showPersonalHeatmap: showPersonalHeatmap ?? this.showPersonalHeatmap,
      showPointsOfInterest: showPointsOfInterest ?? this.showPointsOfInterest,
      showTrailOverlay: showTrailOverlay ?? this.showTrailOverlay,
    );
  }

  String get activeAttributionSummary {
    final parts = <String>[mapType.attribution];
    if (showTrailOverlay) {
      parts.add('Waymarked Trails Cycling/Hiking Overlay');
    }
    if (showPersonalHeatmap) {
      parts.add('Personal Route Heatmap (Local & Firestore History)');
    }
    if (showPointsOfInterest) {
      parts.add('Local Running & Cycling Spots (asset/spots.json)');
    }
    return parts.join(' • ');
  }

  Map<String, dynamic> toJson() => {
    'mapType': mapType.name,
    'showPersonalHeatmap': showPersonalHeatmap,
    'showPointsOfInterest': showPointsOfInterest,
    'showTrailOverlay': showTrailOverlay,
  };

  factory MapLayerConfig.fromJson(Map<String, dynamic> json) {
    final rawType = json['mapType'] as String? ?? '';
    final parsedType = TrackerMapType.values.firstWhere(
      (t) => t.name == rawType || t.label == rawType,
      orElse: () => TrackerMapType.standard,
    );
    return MapLayerConfig(
      mapType: parsedType,
      showPersonalHeatmap: json['showPersonalHeatmap'] as bool? ?? false,
      showPointsOfInterest: json['showPointsOfInterest'] as bool? ?? false,
      showTrailOverlay: json['showTrailOverlay'] as bool? ?? false,
    );
  }
}

/// Persists [MapLayerConfig] in [SharedPreferences].
class MapLayerPrefs {
  MapLayerPrefs._();

  static const String _prefsKey = 'stride_tracker_map_layer_config_v1';

  static Future<MapLayerConfig> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return const MapLayerConfig();
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return const MapLayerConfig();
      return MapLayerConfig.fromJson(map);
    } catch (_) {
      return const MapLayerConfig();
    }
  }

  static Future<void> save(MapLayerConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(config.toJson()));
    } catch (_) {}
  }
}
