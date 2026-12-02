import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';

/// Opens a bottom sheet to select trained muscle groups and optionally log sets.
Future<({Set<MuscleGroup> muscles, List<StrengthSetLog> sets})?>
showMuscleSelectorSheet({
  required BuildContext context,
  required Set<MuscleGroup> initialMuscles,
  List<StrengthSetLog> initialSets = const [],
  bool allowSetLogging = true,
}) {
  return showModalBottomSheet<
    ({Set<MuscleGroup> muscles, List<StrengthSetLog> sets})
  >(
    context: context,
    backgroundColor: Styles.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (_) => _MuscleSelectorSheetBody(
      initialMuscles: initialMuscles,
      initialSets: initialSets,
      allowSetLogging: allowSetLogging,
    ),
  );
}

class _MuscleSelectorSheetBody extends StatefulWidget {
  final Set<MuscleGroup> initialMuscles;
  final List<StrengthSetLog> initialSets;
  final bool allowSetLogging;

  const _MuscleSelectorSheetBody({
    required this.initialMuscles,
    required this.initialSets,
    required this.allowSetLogging,
  });

  @override
  State<_MuscleSelectorSheetBody> createState() =>
      _MuscleSelectorSheetBodyState();
}

class _MuscleSelectorSheetBodyState extends State<_MuscleSelectorSheetBody> {
  late Set<MuscleGroup> _selected;
  late List<StrengthSetLog> _sets;
  final _exerciseController = TextEditingController();
  int _reps = 10;
  double _weightKg = 20;

  @override
  void initState() {
    super.initState();
    _selected = Set<MuscleGroup>.from(widget.initialMuscles);
    _sets = List<StrengthSetLog>.from(widget.initialSets);
  }

  @override
  void dispose() {
    _exerciseController.dispose();
    super.dispose();
  }

  void _toggleMuscle(MuscleGroup muscle) {
    setState(() {
      if (_selected.contains(muscle)) {
        _selected.remove(muscle);
      } else {
        _selected.add(muscle);
      }
    });
  }

  void _applyPreset(String name) {
    final preset = MuscleGroup.splitPresets[name];
    if (preset == null) return;
    setState(() {
      _selected
        ..clear()
        ..addAll(preset);
    });
  }

  void _addSet() {
    final exercise = _exerciseController.text.trim().isEmpty
        ? (_selected.isNotEmpty
              ? '${_selected.first.label} Set'
              : 'Strength Set')
        : _exerciseController.text.trim();
    final primaryMuscle = _selected.isNotEmpty
        ? _selected.first.label
        : 'Full Body';
    setState(() {
      _sets.add(
        StrengthSetLog(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          muscleGroup: primaryMuscle,
          exerciseName: exercise,
          reps: _reps,
          weightKg: _weightKg,
          loggedAt: DateTime.now(),
        ),
      );
      _exerciseController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Styles.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Active Muscle Groups',
                    style: TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${_selected.length} selected',
                    style: const TextStyle(
                      color: Styles.primaryLight,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'SPLIT PRESETS',
                style: TextStyle(
                  color: Styles.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final presetName in MuscleGroup.splitPresets.keys)
                    ActionChip(
                      key: Key(
                        'preset_${presetName.toLowerCase().replaceAll(' ', '_')}',
                      ),
                      label: Text(
                        presetName,
                        style: const TextStyle(
                          color: Styles.secondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: Styles.surfaceHighlight,
                      side: const BorderSide(color: Styles.borderStrong),
                      onPressed: () => _applyPreset(presetName),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              for (final region in BodyRegion.values) ...[
                Text(
                  region.label.toUpperCase(),
                  style: const TextStyle(
                    color: Styles.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final muscle in MuscleGroup.byRegion(region))
                      FilterChip(
                        key: Key('muscle_chip_${muscle.name}'),
                        label: Text(muscle.label),
                        selected: _selected.contains(muscle),
                        selectedColor: Styles.primary.withValues(alpha: 0.25),
                        backgroundColor: Styles.surfaceElevated,
                        checkmarkColor: Styles.primaryLight,
                        labelStyle: TextStyle(
                          color: _selected.contains(muscle)
                              ? Styles.textPrimary
                              : Styles.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(
                          color: _selected.contains(muscle)
                              ? Styles.primaryLight
                              : Styles.border,
                        ),
                        onSelected: (_) => _toggleMuscle(muscle),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (widget.allowSetLogging) ...[
                const Divider(color: Styles.divider),
                const SizedBox(height: 8),
                const Text(
                  'QUICK LOG SET',
                  style: TextStyle(
                    color: Styles.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('set_exercise_input'),
                  controller: _exerciseController,
                  style: const TextStyle(color: Styles.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Exercise (e.g. Bench Press)',
                    hintStyle: const TextStyle(color: Styles.textMuted),
                    filled: true,
                    fillColor: Styles.fieldFill,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Radii.field),
                      borderSide: const BorderSide(color: Styles.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Radii.field),
                      borderSide: const BorderSide(color: Styles.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StepperBox(
                        label: 'Reps',
                        value: '$_reps',
                        onMinus: _reps > 1
                            ? () => setState(() => _reps -= 1)
                            : null,
                        onPlus: () => setState(() => _reps += 1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StepperBox(
                        label: 'Weight',
                        value: '${_weightKg.toStringAsFixed(0)} kg',
                        onMinus: _weightKg >= 5
                            ? () => setState(() => _weightKg -= 5)
                            : null,
                        onPlus: () => setState(() => _weightKg += 5),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      key: const Key('add_strength_set_button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Styles.primary,
                        foregroundColor: Styles.textPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                      onPressed: _addSet,
                      child: const Text(
                        'Add Set',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                if (_sets.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${_sets.length} set${_sets.length == 1 ? '' : 's'} logged · Latest: ${_sets.last.exerciseName} (${_sets.last.reps}×${_sets.last.weightKg.toStringAsFixed(0)}kg)',
                    style: const TextStyle(
                      color: Styles.primaryLight,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
              ],
              ElevatedButton(
                key: const Key('muscle_selector_done_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Styles.primary,
                  foregroundColor: Styles.textPrimary,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.button),
                  ),
                ),
                onPressed: () =>
                    Navigator.of(context)
                        .pop((muscles: _selected, sets: _sets)),
                child: const Text(
                  'Done',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback onPlus;

  const _StepperBox({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: Styles.cardDecoration(radius: Radii.field),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: onMinus,
            child: Icon(
              Icons.remove_rounded,
              size: 18,
              color: onMinus == null ? Styles.textMuted : Styles.textPrimary,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(color: Styles.textMuted, fontSize: 10),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          InkWell(
            onTap: onPlus,
            child: const Icon(
              Icons.add_rounded,
              size: 18,
              color: Styles.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
