import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';

class _MuscleZoneRect {
  final MuscleGroup muscle;
  final Rect normalizedRect;

  const _MuscleZoneRect(this.muscle, this.normalizedRect);
}

/// Interactive or read-only dual Front/Back anatomical muscle group diagram.
class MuscleBodyMap extends StatelessWidget {
  final Set<MuscleGroup> selectedMuscles;
  final ValueChanged<MuscleGroup>? onToggleMuscle;
  final double height;
  final bool compact;

  const MuscleBodyMap({
    super.key,
    required this.selectedMuscles,
    this.onToggleMuscle,
    this.height = 220,
    this.compact = false,
  });

  static const List<_MuscleZoneRect> _frontZones = [
    _MuscleZoneRect(
      MuscleGroup.shoulders,
      Rect.fromLTWH(0.18, 0.17, 0.64, 0.08),
    ),
    _MuscleZoneRect(MuscleGroup.chest, Rect.fromLTWH(0.30, 0.23, 0.40, 0.10)),
    _MuscleZoneRect(MuscleGroup.biceps, Rect.fromLTWH(0.14, 0.25, 0.14, 0.13)),
    _MuscleZoneRect(
      MuscleGroup.forearms,
      Rect.fromLTWH(0.12, 0.38, 0.14, 0.13),
    ),
    _MuscleZoneRect(MuscleGroup.abs, Rect.fromLTWH(0.37, 0.33, 0.26, 0.15)),
    _MuscleZoneRect(
      MuscleGroup.obliques,
      Rect.fromLTWH(0.28, 0.35, 0.09, 0.13),
    ),
    _MuscleZoneRect(MuscleGroup.quads, Rect.fromLTWH(0.28, 0.50, 0.44, 0.21)),
    _MuscleZoneRect(MuscleGroup.calves, Rect.fromLTWH(0.30, 0.72, 0.40, 0.18)),
  ];

  static const List<_MuscleZoneRect> _backZones = [
    _MuscleZoneRect(
      MuscleGroup.shoulders,
      Rect.fromLTWH(0.18, 0.17, 0.64, 0.08),
    ),
    _MuscleZoneRect(
      MuscleGroup.upperBack,
      Rect.fromLTWH(0.29, 0.22, 0.42, 0.14),
    ),
    _MuscleZoneRect(MuscleGroup.triceps, Rect.fromLTWH(0.72, 0.25, 0.14, 0.13)),
    _MuscleZoneRect(
      MuscleGroup.forearms,
      Rect.fromLTWH(0.74, 0.38, 0.14, 0.13),
    ),
    _MuscleZoneRect(
      MuscleGroup.lowerBack,
      Rect.fromLTWH(0.34, 0.36, 0.32, 0.11),
    ),
    _MuscleZoneRect(MuscleGroup.glutes, Rect.fromLTWH(0.29, 0.47, 0.42, 0.11)),
    _MuscleZoneRect(
      MuscleGroup.hamstrings,
      Rect.fromLTWH(0.29, 0.58, 0.42, 0.15),
    ),
    _MuscleZoneRect(MuscleGroup.calves, Rect.fromLTWH(0.30, 0.73, 0.40, 0.17)),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: Styles.cardDecoration(radius: Radii.card),
      child: Row(
        children: [
          Expanded(
            child: _SilhouetteColumn(
              key: const Key('muscle_map_front'),
              label: 'FRONT',
              isBack: false,
              zones: _frontZones,
              selectedMuscles: selectedMuscles,
              onToggleMuscle: onToggleMuscle,
            ),
          ),
          Container(
            width: 1,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: Styles.divider,
          ),
          Expanded(
            child: _SilhouetteColumn(
              key: const Key('muscle_map_back'),
              label: 'BACK',
              isBack: true,
              zones: _backZones,
              selectedMuscles: selectedMuscles,
              onToggleMuscle: onToggleMuscle,
            ),
          ),
        ],
      ),
    );
  }
}

class _SilhouetteColumn extends StatelessWidget {
  final String label;
  final bool isBack;
  final List<_MuscleZoneRect> zones;
  final Set<MuscleGroup> selectedMuscles;
  final ValueChanged<MuscleGroup>? onToggleMuscle;

  const _SilhouetteColumn({
    super.key,
    required this.label,
    required this.isBack,
    required this.zones,
    required this.selectedMuscles,
    required this.onToggleMuscle,
  });

  void _handleTap(Offset localPosition, Size size) {
    if (onToggleMuscle == null || size.width <= 0 || size.height <= 0) return;
    final nx = localPosition.dx / size.width;
    final ny = localPosition.dy / size.height;

    for (final zone in zones) {
      if (zone.normalizedRect.contains(Offset(nx, ny))) {
        onToggleMuscle!(zone.muscle);
        return;
      }
    }

    // Mirror symmetric arm/oblique regions if tapped on the opposite side.
    final mirrored = Offset(1.0 - nx, ny);
    for (final zone in zones) {
      if (zone.normalizedRect.contains(mirrored)) {
        onToggleMuscle!(zone.muscle);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Styles.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: onToggleMuscle == null
                    ? null
                    : (details) => _handleTap(details.localPosition, size),
                child: CustomPaint(
                  size: size,
                  painter: _BodySilhouettePainter(
                    isBack: isBack,
                    selectedMuscles: selectedMuscles,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BodySilhouettePainter extends CustomPainter {
  final bool isBack;
  final Set<MuscleGroup> selectedMuscles;

  _BodySilhouettePainter({required this.isBack, required this.selectedMuscles});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final baseFill = Paint()
      ..color = Styles.surfaceElevated
      ..style = PaintingStyle.fill;
    final baseStroke = Paint()
      ..color = Styles.borderStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    // Head
    canvas.drawCircle(Offset(w * 0.50, h * 0.10), h * 0.065, baseFill);
    canvas.drawCircle(Offset(w * 0.50, h * 0.10), h * 0.065, baseStroke);

    // Torso outline
    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.29, h * 0.19, w * 0.42, h * 0.30),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(torsoRect, baseFill);
    canvas.drawRRect(torsoRect, baseStroke);

    // Arms (left & right)
    for (final leftX in [w * 0.15, w * 0.74]) {
      final armRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(leftX, h * 0.20, w * 0.11, h * 0.29),
        Radius.circular(w * 0.05),
      );
      canvas.drawRRect(armRect, baseFill);
      canvas.drawRRect(armRect, baseStroke);
    }

    // Legs (left & right)
    for (final legX in [w * 0.30, w * 0.54]) {
      final legRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(legX, h * 0.50, w * 0.16, h * 0.41),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(legRect, baseFill);
      canvas.drawRRect(legRect, baseStroke);
    }

    // Highlight active muscle groups
    void highlightRect(
      Rect rect,
      MuscleGroup muscle, {
      bool secondary = false,
    }) {
      if (!selectedMuscles.contains(muscle)) return;
      final color = secondary ? Styles.warning : Styles.primary;
      final fill = Paint()
        ..color = color.withValues(alpha: 0.78)
        ..style = PaintingStyle.fill;
      final border = Paint()
        ..color = Styles.primaryLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(rrect, fill);
      canvas.drawRRect(rrect, border);
    }

    // Shoulders (both views)
    highlightRect(
      Rect.fromLTWH(w * 0.20, h * 0.18, w * 0.13, h * 0.065),
      MuscleGroup.shoulders,
    );
    highlightRect(
      Rect.fromLTWH(w * 0.67, h * 0.18, w * 0.13, h * 0.065),
      MuscleGroup.shoulders,
    );

    // Forearms (both views)
    highlightRect(
      Rect.fromLTWH(w * 0.15, h * 0.36, w * 0.11, h * 0.12),
      MuscleGroup.forearms,
    );
    highlightRect(
      Rect.fromLTWH(w * 0.74, h * 0.36, w * 0.11, h * 0.12),
      MuscleGroup.forearms,
    );

    // Calves (both views)
    highlightRect(
      Rect.fromLTWH(w * 0.31, h * 0.73, w * 0.14, h * 0.16),
      MuscleGroup.calves,
    );
    highlightRect(
      Rect.fromLTWH(w * 0.55, h * 0.73, w * 0.14, h * 0.16),
      MuscleGroup.calves,
    );

    if (!isBack) {
      // Chest
      highlightRect(
        Rect.fromLTWH(w * 0.32, h * 0.22, w * 0.17, h * 0.09),
        MuscleGroup.chest,
      );
      highlightRect(
        Rect.fromLTWH(w * 0.51, h * 0.22, w * 0.17, h * 0.09),
        MuscleGroup.chest,
      );
      // Biceps
      highlightRect(
        Rect.fromLTWH(w * 0.15, h * 0.25, w * 0.11, h * 0.10),
        MuscleGroup.biceps,
      );
      highlightRect(
        Rect.fromLTWH(w * 0.74, h * 0.25, w * 0.11, h * 0.10),
        MuscleGroup.biceps,
      );
      // Abs & Obliques
      highlightRect(
        Rect.fromLTWH(w * 0.40, h * 0.32, w * 0.20, h * 0.15),
        MuscleGroup.abs,
        secondary: true,
      );
      highlightRect(
        Rect.fromLTWH(w * 0.30, h * 0.33, w * 0.09, h * 0.13),
        MuscleGroup.obliques,
      );
      highlightRect(
        Rect.fromLTWH(w * 0.61, h * 0.33, w * 0.09, h * 0.13),
        MuscleGroup.obliques,
      );
      // Quads
      highlightRect(
        Rect.fromLTWH(w * 0.305, h * 0.51, w * 0.15, h * 0.20),
        MuscleGroup.quads,
      );
      highlightRect(
        Rect.fromLTWH(w * 0.545, h * 0.51, w * 0.15, h * 0.20),
        MuscleGroup.quads,
      );
    } else {
      // Upper Back
      highlightRect(
        Rect.fromLTWH(w * 0.32, h * 0.22, w * 0.36, h * 0.13),
        MuscleGroup.upperBack,
      );
      // Triceps
      highlightRect(
        Rect.fromLTWH(w * 0.15, h * 0.25, w * 0.11, h * 0.10),
        MuscleGroup.triceps,
      );
      highlightRect(
        Rect.fromLTWH(w * 0.74, h * 0.25, w * 0.11, h * 0.10),
        MuscleGroup.triceps,
      );
      // Lower Back
      highlightRect(
        Rect.fromLTWH(w * 0.36, h * 0.36, w * 0.28, h * 0.10),
        MuscleGroup.lowerBack,
        secondary: true,
      );
      // Glutes
      highlightRect(
        Rect.fromLTWH(w * 0.31, h * 0.47, w * 0.38, h * 0.09),
        MuscleGroup.glutes,
      );
      // Hamstrings
      highlightRect(
        Rect.fromLTWH(w * 0.305, h * 0.57, w * 0.15, h * 0.14),
        MuscleGroup.hamstrings,
      );
      highlightRect(
        Rect.fromLTWH(w * 0.545, h * 0.57, w * 0.15, h * 0.14),
        MuscleGroup.hamstrings,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BodySilhouettePainter oldDelegate) {
    return oldDelegate.isBack != isBack ||
        oldDelegate.selectedMuscles.length != selectedMuscles.length ||
        !oldDelegate.selectedMuscles.containsAll(selectedMuscles);
  }
}
