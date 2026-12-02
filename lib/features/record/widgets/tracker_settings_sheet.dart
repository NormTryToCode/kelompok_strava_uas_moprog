import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/tracker_settings.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_provider.dart';

/// Opens the live tracker settings bottom sheet and returns updated [TrackerSettings].
Future<TrackerSettings?> showTrackerSettingsSheet(
  BuildContext context, {
  required TrackerSettings initialSettings,
  required SettingsDistanceUnit currentUnit,
  required ValueChanged<SettingsDistanceUnit> onUnitChanged,
}) {
  return showModalBottomSheet<TrackerSettings>(
    context: context,
    backgroundColor: Styles.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (_) => _TrackerSettingsSheet(
      initialSettings: initialSettings,
      currentUnit: currentUnit,
      onUnitChanged: onUnitChanged,
    ),
  );
}

class _TrackerSettingsSheet extends StatefulWidget {
  final TrackerSettings initialSettings;
  final SettingsDistanceUnit currentUnit;
  final ValueChanged<SettingsDistanceUnit> onUnitChanged;

  const _TrackerSettingsSheet({
    required this.initialSettings,
    required this.currentUnit,
    required this.onUnitChanged,
  });

  @override
  State<_TrackerSettingsSheet> createState() => _TrackerSettingsSheetState();
}

class _TrackerSettingsSheetState extends State<_TrackerSettingsSheet> {
  late TrackerSettings _settings = widget.initialSettings;
  late SettingsDistanceUnit _unit = widget.currentUnit;

  static const _splitIntervals = [0.5, 1.0, 2.0];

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
                    'Tracker Settings',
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
            SwitchListTile(
              key: const Key('setting_auto_pause'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Auto-Pause',
                style: TextStyle(color: Styles.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'Pause moving timer when stopped for 5+ seconds',
                style: TextStyle(color: Styles.textSecondary, fontSize: 12),
              ),
              value: _settings.autoPauseEnabled,
              activeThumbColor: Styles.primaryLight,
              onChanged: (value) => setState(
                () => _settings = _settings.copyWith(autoPauseEnabled: value),
              ),
            ),
            SwitchListTile(
              key: const Key('setting_audio_cues'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Audio Split Cues',
                style: TextStyle(color: Styles.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'Spoken & haptic alerts at each distance split',
                style: TextStyle(color: Styles.textSecondary, fontSize: 12),
              ),
              value: _settings.audioCuesEnabled,
              activeThumbColor: Styles.primaryLight,
              onChanged: (value) => setState(
                () => _settings = _settings.copyWith(audioCuesEnabled: value),
              ),
            ),
            if (_settings.audioCuesEnabled) ...[
              const SizedBox(height: 4),
              const Text(
                'Split Interval',
                style: TextStyle(
                  color: Styles.primaryLight,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _splitIntervals.map((km) {
                  final selected = _settings.splitIntervalKm == km;
                  final label = km == 0.5 ? '0.5 km' : '${km.toInt()} km';
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    selectedColor: Styles.surfaceHighlight,
                    backgroundColor: Styles.fieldFill,
                    side: BorderSide(
                      color: selected ? Styles.borderGlow : Styles.border,
                    ),
                    labelStyle: TextStyle(
                      color: selected
                          ? Styles.textPrimary
                          : Styles.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(
                      () => _settings = _settings.copyWith(splitIntervalKm: km),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
            SwitchListTile(
              key: const Key('setting_keep_screen_on'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Keep Screen On',
                style: TextStyle(color: Styles.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'Prevent display sleep while recording',
                style: TextStyle(color: Styles.textSecondary, fontSize: 12),
              ),
              value: _settings.keepScreenOn,
              activeThumbColor: Styles.primaryLight,
              onChanged: (value) => setState(
                () => _settings = _settings.copyWith(keepScreenOn: value),
              ),
            ),
            SwitchListTile(
              key: const Key('setting_live_segments'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Live Segments',
                style: TextStyle(color: Styles.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'Track best-effort splits and route guidance',
                style: TextStyle(color: Styles.textSecondary, fontSize: 12),
              ),
              value: _settings.liveSegmentsEnabled,
              activeThumbColor: Styles.primaryLight,
              onChanged: (value) => setState(
                () =>
                    _settings = _settings.copyWith(liveSegmentsEnabled: value),
              ),
            ),
            const Divider(color: Styles.divider),
            const SizedBox(height: 8),
            const Text(
              'GPS Accuracy',
              style: TextStyle(
                color: Styles.primaryLight,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: GpsAccuracyMode.values.map((mode) {
                final selected = _settings.gpsAccuracyMode == mode;
                return ChoiceChip(
                  label: Text(mode.label),
                  selected: selected,
                  selectedColor: Styles.surfaceHighlight,
                  backgroundColor: Styles.fieldFill,
                  side: BorderSide(
                    color: selected ? Styles.borderGlow : Styles.border,
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? Styles.textPrimary
                        : Styles.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(
                    () => _settings = _settings.copyWith(gpsAccuracyMode: mode),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text(
              'Distance Unit',
              style: TextStyle(
                color: Styles.primaryLight,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: SettingsDistanceUnit.values.map((unit) {
                final selected = _unit == unit;
                return ChoiceChip(
                  label: Text(unit.abbreviation.toUpperCase()),
                  selected: selected,
                  selectedColor: Styles.surfaceHighlight,
                  backgroundColor: Styles.fieldFill,
                  side: BorderSide(
                    color: selected ? Styles.borderGlow : Styles.border,
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? Styles.textPrimary
                        : Styles.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    setState(() => _unit = unit);
                    widget.onUnitChanged(unit);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            FilledButton(
              key: const Key('save_tracker_settings_button'),
              onPressed: () => Navigator.of(context).pop(_settings),
              style: FilledButton.styleFrom(
                backgroundColor: Styles.primary,
                foregroundColor: Styles.canvas,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.button),
                ),
              ),
              child: const Text(
                'Save Settings',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
