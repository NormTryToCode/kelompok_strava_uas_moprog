/// Anatomical body region grouping for strength muscle selection.
enum BodyRegion {
  upperBody('Upper Body'),
  core('Core'),
  lowerBody('Lower Body');

  const BodyRegion(this.label);
  final String label;
}

/// Supported muscle groups for Strength activity tracking and body-map highlighting.
enum MuscleGroup {
  chest('Chest', BodyRegion.upperBody, front: true, back: false),
  shoulders('Shoulders', BodyRegion.upperBody, front: true, back: true),
  upperBack('Upper Back', BodyRegion.upperBody, front: false, back: true),
  biceps('Biceps', BodyRegion.upperBody, front: true, back: false),
  triceps('Triceps', BodyRegion.upperBody, front: false, back: true),
  forearms('Forearms', BodyRegion.upperBody, front: true, back: true),
  abs('Abs', BodyRegion.core, front: true, back: false),
  obliques('Obliques', BodyRegion.core, front: true, back: false),
  lowerBack('Lower Back', BodyRegion.core, front: false, back: true),
  quads('Quads', BodyRegion.lowerBody, front: true, back: false),
  hamstrings('Hamstrings', BodyRegion.lowerBody, front: false, back: true),
  glutes('Glutes', BodyRegion.lowerBody, front: false, back: true),
  calves('Calves', BodyRegion.lowerBody, front: true, back: true);

  const MuscleGroup(
    this.label,
    this.region, {
    required this.front,
    required this.back,
  });

  final String label;
  final BodyRegion region;
  final bool front;
  final bool back;

  static const Map<String, MuscleGroup> _aliases = {
    'core': MuscleGroup.abs,
    'hip flexors': MuscleGroup.quads,
    'back': MuscleGroup.upperBack,
    'arms': MuscleGroup.biceps,
    'legs': MuscleGroup.quads,
  };

  static MuscleGroup? fromLabel(String label) {
    final normalized = label.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final aliased = _aliases[normalized];
    if (aliased != null) return aliased;

    for (final muscle in MuscleGroup.values) {
      if (muscle.label.toLowerCase() == normalized ||
          muscle.name.toLowerCase() == normalized) {
        return muscle;
      }
    }
    return null;
  }

  static Set<MuscleGroup> fromLabels(Iterable<String> labels) {
    final result = <MuscleGroup>{};
    for (final label in labels) {
      final parsed = fromLabel(label);
      if (parsed != null) result.add(parsed);
    }
    return result;
  }

  static List<MuscleGroup> byRegion(BodyRegion region) =>
      MuscleGroup.values.where((m) => m.region == region).toList(growable: false);

  static const Map<String, List<MuscleGroup>> splitPresets = {
    'Full Body': [
      MuscleGroup.chest,
      MuscleGroup.upperBack,
      MuscleGroup.shoulders,
      MuscleGroup.abs,
      MuscleGroup.quads,
      MuscleGroup.glutes,
    ],
    'Upper Body': [
      MuscleGroup.chest,
      MuscleGroup.shoulders,
      MuscleGroup.upperBack,
      MuscleGroup.biceps,
      MuscleGroup.triceps,
    ],
    'Lower Body': [
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.glutes,
      MuscleGroup.calves,
    ],
    'Push': [
      MuscleGroup.chest,
      MuscleGroup.shoulders,
      MuscleGroup.triceps,
    ],
    'Pull': [
      MuscleGroup.upperBack,
      MuscleGroup.biceps,
      MuscleGroup.forearms,
      MuscleGroup.lowerBack,
    ],
    'Core': [
      MuscleGroup.abs,
      MuscleGroup.obliques,
      MuscleGroup.lowerBack,
    ],
  };
}

/// Logged resistance set captured during a Strength training session.
class StrengthSetLog {
  final String id;
  final String muscleGroup;
  final String exerciseName;
  final int reps;
  final double weightKg;
  final DateTime loggedAt;

  const StrengthSetLog({
    required this.id,
    required this.muscleGroup,
    required this.exerciseName,
    required this.reps,
    required this.weightKg,
    required this.loggedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'muscleGroup': muscleGroup,
    'exerciseName': exerciseName,
    'reps': reps,
    'weightKg': weightKg,
    'loggedAt': loggedAt.toIso8601String(),
  };

  factory StrengthSetLog.fromJson(Map<String, dynamic> json) {
    return StrengthSetLog(
      id: json['id'] as String? ?? '',
      muscleGroup: json['muscleGroup'] as String? ?? 'Full Body',
      exerciseName: json['exerciseName'] as String? ?? 'Exercise',
      reps: (json['reps'] as num?)?.toInt() ?? 10,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0,
      loggedAt:
          DateTime.tryParse(json['loggedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
