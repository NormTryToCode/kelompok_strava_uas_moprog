import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

class MapLayerToggles extends StatelessWidget {
  final bool showClubs;
  final bool showEvents;
  final ValueChanged<bool> onClubsChanged;
  final ValueChanged<bool> onEventsChanged;

  const MapLayerToggles({
    super.key,
    required this.showClubs,
    required this.showEvents,
    required this.onClubsChanged,
    required this.onEventsChanged,
  });

  Widget _chip(String label, bool selected, ValueChanged<bool> onChanged) {
    return Material(
      color: Colors.transparent,
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: onChanged,
        selectedColor: Styles.accent,
        backgroundColor: Styles.surface,
        checkmarkColor: Colors.white,
        labelStyle: const TextStyle(color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _chip('Club', showClubs, onClubsChanged),
        const SizedBox(width: 8),
        _chip('Event', showEvents, onEventsChanged),
      ],
    );
  }
}
