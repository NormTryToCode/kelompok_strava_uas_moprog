import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/map_layer_config.dart';

/// Displays active map attribution & data sources used on RecordTrackPage.
Future<void> showMapDataSourcesSheet(
  BuildContext context, {
  MapLayerConfig config = const MapLayerConfig(),
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Styles.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Styles.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Map data sources',
                      style: TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Styles.textSecondary),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Styles.fieldFill,
                  borderRadius: BorderRadius.circular(Radii.field),
                  border: Border.all(color: Styles.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Base Layer: ${config.mapType.label}',
                      style: const TextStyle(
                        color: Styles.primaryLight,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      config.activeAttributionSummary,
                      style: const TextStyle(
                        color: Styles.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Interactive map layer & overlay selector returning an updated [MapLayerConfig].
Future<MapLayerConfig?> showMapLayersSheet(
  BuildContext context, {
  MapLayerConfig initialConfig = const MapLayerConfig(),
}) {
  return showModalBottomSheet<MapLayerConfig>(
    context: context,
    backgroundColor: Styles.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (_) => _MapLayersSheet(initialConfig: initialConfig),
  );
}

class _MapLayersSheet extends StatefulWidget {
  final MapLayerConfig initialConfig;

  const _MapLayersSheet({required this.initialConfig});

  @override
  State<_MapLayersSheet> createState() => _MapLayersSheetState();
}

class _MapLayersSheetState extends State<_MapLayersSheet> {
  late MapLayerConfig _config = widget.initialConfig;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Styles.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Map Layers',
                    style: TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Styles.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Text(
              'Choose a base map style and toggle live GPS & trail overlays.',
              style: TextStyle(color: Styles.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            const Text(
              'Map Types',
              style: TextStyle(
                color: Styles.primaryLight,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TrackerMapType.values.map((type) {
                final isSelected = _config.mapType == type;
                return ChoiceChip(
                  key: Key('map_type_${type.name}'),
                  label: Text(type.label),
                  selected: isSelected,
                  selectedColor: Styles.surfaceHighlight,
                  backgroundColor: Styles.fieldFill,
                  side: BorderSide(
                    color: isSelected ? Styles.borderGlow : Styles.border,
                  ),
                  labelStyle: TextStyle(
                    color: isSelected
                        ? Styles.textPrimary
                        : Styles.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) =>
                      setState(() => _config = _config.copyWith(mapType: type)),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Overlays',
              style: TextStyle(
                color: Styles.primaryLight,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            SwitchListTile(
              key: const Key('toggle_personal_heatmap'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'My Route Heatmap',
                style: TextStyle(color: Styles.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'Overlay your saved GPS routes on the map',
                style: TextStyle(color: Styles.textSecondary, fontSize: 12),
              ),
              value: _config.showPersonalHeatmap,
              activeThumbColor: Styles.primaryLight,
              onChanged: (value) => setState(
                () => _config = _config.copyWith(showPersonalHeatmap: value),
              ),
            ),
            SwitchListTile(
              key: const Key('toggle_poi_overlay'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Points of Interest',
                style: TextStyle(color: Styles.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'Show nearby running & cycling spots',
                style: TextStyle(color: Styles.textSecondary, fontSize: 12),
              ),
              value: _config.showPointsOfInterest,
              activeThumbColor: Styles.primaryLight,
              onChanged: (value) => setState(
                () => _config = _config.copyWith(showPointsOfInterest: value),
              ),
            ),
            SwitchListTile(
              key: const Key('toggle_trail_overlay'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Bike & Trail Overlay',
                style: TextStyle(color: Styles.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'Waymarked cycling & trail network tiles',
                style: TextStyle(color: Styles.textSecondary, fontSize: 12),
              ),
              value: _config.showTrailOverlay,
              activeThumbColor: Styles.primaryLight,
              onChanged: (value) => setState(
                () => _config = _config.copyWith(showTrailOverlay: value),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const Key('apply_map_layers_button'),
              onPressed: () => Navigator.of(context).pop(_config),
              style: FilledButton.styleFrom(
                backgroundColor: Styles.primary,
                foregroundColor: Styles.canvas,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.button),
                ),
              ),
              child: const Text(
                'Apply Layers',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
