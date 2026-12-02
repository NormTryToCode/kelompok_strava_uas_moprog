import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';

/// Visual card template variants available on [ActivitySharePage].
enum ActivityShareTemplateType {
  neonGlow('neon_glow'),
  stickerMinimal('sticker_minimal'),
  featuredBanner('featured_banner'),
  obsidianCard('obsidian_card');

  const ActivityShareTemplateType(this.slug);
  final String slug;

  String labelFor(bool isStrength) => switch (this) {
    ActivityShareTemplateType.neonGlow => 'Neon Glow',
    ActivityShareTemplateType.stickerMinimal => 'Sticker Minimal',
    ActivityShareTemplateType.featuredBanner =>
      isStrength ? 'Strength Card' : 'Route Banner',
    ActivityShareTemplateType.obsidianCard => 'Obsidian Card',
  };
}

/// User-togglable visual & caption options for exported activity templates.
class ActivityShareOptions {
  final bool showVisual;
  final bool includeCaption;

  const ActivityShareOptions({
    this.showVisual = true,
    this.includeCaption = true,
  });

  ActivityShareOptions copyWith({
    bool? showVisual,
    bool? includeCaption,
  }) {
    return ActivityShareOptions(
      showVisual: showVisual ?? this.showVisual,
      includeCaption: includeCaption ?? this.includeCaption,
    );
  }
}

/// Formats human-readable social captions for GPS and Strength sessions.
class ActivityShareFormatter {
  const ActivityShareFormatter._();

  static String buildCaption(RecordedActivityModel activity) {
    if (activity.isStrengthActivity) {
      final muscles = activity.trainedMuscles.isEmpty
          ? 'Full Body'
          : activity.trainedMuscles.join(', ');
      return 'STRIDE • ${activity.effectiveTitle}\n'
          'Avg HR: ${activity.avgHeartRateBpm > 0 ? '${activity.avgHeartRateBpm} bpm' : '-- bpm'}\n'
          'Max HR: ${activity.maxHeartRateBpm > 0 ? '${activity.maxHeartRateBpm} bpm' : '-- bpm'}\n'
          'Muscles: $muscles\n'
          'Calories: ${activity.calories} kcal\n'
          'Time: ${formatDurationClock(activity.movingTime)}';
    }
    return 'STRIDE • ${activity.effectiveTitle}\n'
        'Distance: ${activity.distanceKm.toStringAsFixed(2)} km\n'
        'Time moved: ${activity.movingTime.inSeconds}s\n'
        'Elv gain: ${activity.elevationGainM.round()} m\n'
        'Time: ${formatDurationClock(activity.elapsedTime)}';
  }
}
