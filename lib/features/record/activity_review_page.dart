import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kelompok_strava_uas_moprog/core/database/storage_user_id.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_discussion_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_results_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_share_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/route_camera_helper.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/save_activity_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_body_map.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/streak_detail_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/strength_analysis_section.dart';
import 'package:latlong2/latlong.dart';

enum _ReviewMenuAction {
  addMedia,
  editActivity,
  cropActivity,
  editMapVisibility,
  saveRoute,
  refresh,
  deleteActivity,
}

/// Post-activity review screen displaying the drawn route map, stats, results, and charts.
class ActivityReviewPage extends ConsumerStatefulWidget {
  final String activityId;
  final RecordedActivityModel? initialActivity;
  final WidgetBuilder? mapOverride;
  final bool readOnly;

  const ActivityReviewPage({
    super.key,
    required this.activityId,
    this.initialActivity,
    this.mapOverride,
    this.readOnly = false,
  });

  @override
  ConsumerState<ActivityReviewPage> createState() => _ActivityReviewPageState();
}

class _ActivityReviewPageState extends ConsumerState<ActivityReviewPage> {
  final MapController _mapController = MapController();
  bool _isMapReady = false;

  List<LatLng> _visibleLatLngs(RecordedActivityModel activity) {
    final raw = activity.routePoints;
    final visiblePoints = activity.hideMapStartEnd && raw.length > 4
        ? raw.sublist(1, raw.length - 1)
        : raw;
    return [for (final p in visiblePoints) LatLng(p.lat, p.lng)];
  }

  EdgeInsets _mapPadding(BuildContext context) {
    return RouteCameraHelper.computeVisiblePadding(
      screenHeight: MediaQuery.sizeOf(context).height,
      topInset: MediaQuery.paddingOf(context).top,
      bottomCoveredFraction: 0.60,
    );
  }

  void _fitRoute(RecordedActivityModel activity) {
    if (!_isMapReady) return;
    final latLngs = _visibleLatLngs(activity);
    if (latLngs.isEmpty) return;
    _mapController.fitCamera(
      RouteCameraHelper.buildCameraFit(
        points: latLngs,
        padding: _mapPadding(context),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Styles.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.chip),
            side: const BorderSide(color: Styles.borderGlow),
          ),
          content: Text(
            message,
            style: const TextStyle(color: Styles.textPrimary),
          ),
        ),
      );
  }

  Future<void> _handleAddMedia(RecordedActivityModel activity) async {
    final added = <String>[];
    final picker = ImagePicker();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Styles.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add Media',
                style: TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Styles.primaryLight,
                ),
                title: const Text(
                  'Choose Photo',
                  style: TextStyle(color: Styles.textPrimary),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  try {
                    final file = await picker.pickImage(
                      source: ImageSource.gallery,
                    );
                    if (file != null) added.add(file.path);
                  } catch (_) {}
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.videocam_outlined,
                  color: Styles.primaryLight,
                ),
                title: const Text(
                  'Choose Video',
                  style: TextStyle(color: Styles.textPrimary),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  try {
                    final file = await picker.pickVideo(
                      source: ImageSource.gallery,
                    );
                    if (file != null) added.add(file.path);
                  } catch (_) {}
                },
              ),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text(
                  'Continue to Edit Activity',
                  style: TextStyle(color: Styles.primaryLight),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    await _openEditActivity(activity, preAddedMediaPaths: added);
  }

  Future<void> _openEditActivity(
    RecordedActivityModel activity, {
    List<String> preAddedMediaPaths = const [],
  }) async {
    await Navigator.of(context).push<RecordedActivityModel>(
      MaterialPageRoute<RecordedActivityModel>(
        builder: (_) => SaveActivityPage(
          existingActivity: activity,
          isEditMode: true,
          preAddedMediaPaths: preAddedMediaPaths,
        ),
      ),
    );
  }

  Future<void> _openCropSheet(RecordedActivityModel activity) async {
    if (activity.routePoints.length < 3) {
      _showMessage('Route is too short to crop.');
      return;
    }
    final maxIdx = (activity.routePoints.length - 1).toDouble();
    var range = RangeValues(0, maxIdx);

    final applied = await showModalBottomSheet<RangeValues>(
      context: context,
      backgroundColor: Styles.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Crop Activity',
                  style: TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                RangeSlider(
                  values: range,
                  min: 0,
                  max: maxIdx,
                  activeColor: Styles.primaryLight,
                  onChanged: (next) {
                    if (next.end - next.start >= 2) {
                      setSheetState(() => range = next);
                    }
                  },
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Styles.primary,
                    foregroundColor: Styles.textPrimary,
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(range),
                  child: const Text('Apply Crop'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (applied != null && mounted) {
      final start = applied.start.round();
      final end = applied.end.round();
      final cropped = activity.routePoints.sublist(start, end + 1);
      final ratio = cropped.length / activity.routePoints.length;
      final updated = activity.copyWith(
        routePoints: cropped,
        distanceKm: double.parse(
          (activity.distanceKm * ratio).toStringAsFixed(2),
        ),
      );
      await ref
          .read(recordedActivitiesProvider.notifier)
          .updateActivity(updated);
      _fitRoute(updated);
      _showMessage('Activity route cropped.');
    }
  }

  Future<void> _openMapVisibilitySheet(RecordedActivityModel activity) async {
    var hideEndpoints = activity.hideMapStartEnd;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Styles.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Edit Map Visibility',
                  style: TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Hide start and end points',
                    style: TextStyle(color: Styles.textPrimary),
                  ),
                  value: hideEndpoints,
                  activeThumbColor: Styles.primaryLight,
                  onChanged: (v) async {
                    setSheetState(() => hideEndpoints = v);
                    final updated = activity.copyWith(hideMapStartEnd: v);
                    await ref
                        .read(recordedActivitiesProvider.notifier)
                        .updateActivity(updated);
                    _fitRoute(updated);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleSaveRoute(RecordedActivityModel activity) async {
    final nextSaved = !activity.routeSaved;
    await ref
        .read(recordedActivitiesProvider.notifier)
        .updateActivity(activity.copyWith(routeSaved: nextSaved));
    _showMessage(nextSaved ? 'Route saved!' : 'Route removed from saved.');
  }

  Future<void> _confirmDelete(RecordedActivityModel activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Styles.surfaceElevated,
        title: const Text(
          'Delete Activity?',
          style: TextStyle(color: Styles.textPrimary),
        ),
        content: const Text(
          'This activity will be permanently removed.',
          style: TextStyle(color: Styles.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Styles.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete', style: TextStyle(color: Styles.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref
          .read(recordedActivitiesProvider.notifier)
          .deleteActivity(activity.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(recordedActivitiesProvider);
    final activity =
        list.where((e) => e.id == widget.activityId).firstOrNull ??
        widget.initialActivity;

    if (activity == null) {
      return const Scaffold(
        backgroundColor: Styles.canvas,
        body: Center(
          child: Text(
            'Activity not found',
            style: TextStyle(color: Styles.textSecondary),
          ),
        ),
      );
    }

    final isStrength = activity.isStrengthActivity;

    return Scaffold(
      backgroundColor: Styles.canvas,
      body: Stack(
        children: [
          Positioned.fill(
            child: isStrength
                ? _buildStrengthHero(activity)
                : (widget.mapOverride?.call(context) ??
                      _buildRouteMap(activity)),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Styles.canvas.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(color: Styles.border),
                      ),
                      child: IconButton(
                        tooltip: 'Back',
                        icon: const Icon(
                          Icons.chevron_left,
                          color: Styles.textPrimary,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Row(
                      children: [
                        if (!isStrength &&
                            !(widget.readOnly ||
                                (activity.userId.isNotEmpty &&
                                    activity.userId !=
                                        resolveStorageUserId()))) ...[
                          Container(
                            decoration: BoxDecoration(
                              color: Styles.canvas.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(Radii.chip),
                              border: Border.all(color: Styles.border),
                            ),
                            child: TextButton(
                              onPressed: () => _toggleSaveRoute(activity),
                              child: Text(
                                activity.routeSaved
                                    ? 'Route saved'
                                    : 'Save route',
                                style: const TextStyle(
                                  color: Styles.primaryLight,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (!(widget.readOnly ||
                            (activity.userId.isNotEmpty &&
                                activity.userId != resolveStorageUserId())))
                          Container(
                            decoration: BoxDecoration(
                              color: Styles.canvas.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                              border: Border.all(color: Styles.border),
                            ),
                            child: PopupMenuButton<_ReviewMenuAction>(
                              icon: const Icon(
                                Icons.more_vert,
                                color: Styles.textPrimary,
                              ),
                              color: Styles.surfaceElevated,
                              onSelected: (action) {
                                switch (action) {
                                  case _ReviewMenuAction.addMedia:
                                    _handleAddMedia(activity);
                                  case _ReviewMenuAction.editActivity:
                                    _openEditActivity(activity);
                                  case _ReviewMenuAction.cropActivity:
                                    _openCropSheet(activity);
                                  case _ReviewMenuAction.editMapVisibility:
                                    _openMapVisibilitySheet(activity);
                                  case _ReviewMenuAction.saveRoute:
                                    _toggleSaveRoute(activity);
                                  case _ReviewMenuAction.refresh:
                                    _showMessage('Activity refreshed.');
                                  case _ReviewMenuAction.deleteActivity:
                                    _confirmDelete(activity);
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: _ReviewMenuAction.addMedia,
                                  child: Text(
                                    'Add Media',
                                    style: TextStyle(color: Styles.textPrimary),
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: _ReviewMenuAction.editActivity,
                                  child: Text(
                                    'Edit Activity',
                                    style: TextStyle(color: Styles.textPrimary),
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: _ReviewMenuAction.cropActivity,
                                  child: Text(
                                    'Crop Activity',
                                    style: TextStyle(color: Styles.textPrimary),
                                  ),
                                ),
                                if (!isStrength) ...[
                                  const PopupMenuItem(
                                    value: _ReviewMenuAction.editMapVisibility,
                                    child: Text(
                                      'Edit Map Visibility',
                                      style: TextStyle(
                                        color: Styles.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: _ReviewMenuAction.saveRoute,
                                    child: Text(
                                      'Save Route',
                                      style: TextStyle(
                                        color: Styles.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                                const PopupMenuItem(
                                  value: _ReviewMenuAction.refresh,
                                  child: Text(
                                    'Refresh',
                                    style: TextStyle(color: Styles.textPrimary),
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: _ReviewMenuAction.deleteActivity,
                                  child: Text(
                                    'Delete Activity',
                                    style: TextStyle(color: Styles.danger),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.60,
            minChildSize: 0.28,
            maxChildSize: 0.94,
            builder: (context, scrollController) {
              return Material(
                color: Styles.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(Radii.card),
                  ),
                  side: BorderSide(color: Styles.borderStrong),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Styles.borderStrong,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      activity.effectiveTitle,
                      style: const TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (activity.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        activity.description,
                        style: const TextStyle(
                          color: Styles.textSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                    Builder(
                      builder: (context) {
                        final streakSummary = ref.watch(recordStreakProvider);
                        final effectiveWeeks = activity.streakWeeks > 0
                            ? activity.streakWeeks
                            : streakSummary.weeklyStreak;
                        if (effectiveWeeks <= 0) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: Styles.cardDecoration(
                              radius: Radii.field,
                              highlighted: true,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.local_fire_department_rounded,
                                  color: Styles.warning,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'You reached a $effectiveWeeks week streak',
                                    style: const TextStyle(
                                      color: Styles.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => showActivityStreakSheet(
                                    context: context,
                                    summary: streakSummary,
                                    activityStreakWeeks: effectiveWeeks,
                                  ),
                                  child: const Text(
                                    'View',
                                    style: TextStyle(
                                      color: Styles.primaryLight,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    if (isStrength) ...[
                      Row(
                        children: [
                          Expanded(
                            child: _ReviewStatBlock(
                              label: 'Avg Heart Rate',
                              value: activity.avgHeartRateBpm > 0
                                  ? '${activity.avgHeartRateBpm} bpm'
                                  : '-- bpm',
                            ),
                          ),
                          Expanded(
                            child: _ReviewStatBlock(
                              label: 'Moving Time',
                              value: formatDurationClock(activity.movingTime),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _ReviewStatBlock(
                              label: 'Max Heart Rate',
                              value: activity.maxHeartRateBpm > 0
                                  ? '${activity.maxHeartRateBpm} bpm'
                                  : '-- bpm',
                            ),
                          ),
                          Expanded(
                            child: _ReviewStatBlock(
                              label: 'Est. Calories',
                              value: '${activity.calories} kcal',
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: _ReviewStatBlock(
                              label: 'Distance',
                              value:
                                  '${activity.distanceKm.toStringAsFixed(2)} km',
                            ),
                          ),
                          Expanded(
                            child: _ReviewStatBlock(
                              label: 'Moving Time',
                              value: formatDurationClock(activity.movingTime),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ReviewStatBlock(
                        label: 'Elevation Gain',
                        value: '${activity.elevationGainM.round()} m',
                      ),
                    ],
                    if (activity.gear != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.directions_run_rounded,
                            color: Styles.primaryLight,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              activity.gear!.displayLabel,
                              style: const TextStyle(
                                color: Styles.textSecondary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (activity.visibility == ActivityVisibility.onlyYou) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Styles.fieldFill,
                          borderRadius: BorderRadius.circular(Radii.field),
                          border: Border.all(color: Styles.border),
                        ),
                        child: const Text(
                          "Only you can view the activity. It won't appear on segment leaderboards and may not count toward some challenges.",
                          style: TextStyle(
                            color: Styles.textSecondary,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Divider(color: Styles.divider),
                    Row(
                      children: [
                        Expanded(
                          child: _SocialActionButton(
                            icon: Icons.thumb_up_outlined,
                            label: 'Kudos',
                            enabled: false,
                            onTap: () => _showMessage(
                              "You can't give kudos to your own activity.",
                            ),
                          ),
                        ),
                        Expanded(
                          child: _SocialActionButton(
                            icon: Icons.chat_bubble_outline_rounded,
                            label: 'Comment',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ActivityDiscussionPage(
                                  activityId: activity.id,
                                  fallbackActivity: activity,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _SocialActionButton(
                            icon: Icons.share_outlined,
                            label: 'Share',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ActivitySharePage(activity: activity),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Styles.divider),
                    if (!isStrength ||
                        activity.segments.isNotEmpty ||
                        activity.bestEfforts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        decoration: Styles.cardDecoration(radius: Radii.card),
                        child: Material(
                          color: Colors.transparent,
                          child: ListTile(
                            leading: const Icon(
                              Icons.emoji_events_outlined,
                              color: Styles.primaryLight,
                            ),
                            title: const Text(
                              'Results',
                              style: TextStyle(
                                color: Styles.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              '${activity.bestEfforts.length} Best Efforts • ${activity.segments.length} Segments • ${activity.achievementsCount} Achievements',
                              style: const TextStyle(
                                color: Styles.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: Styles.textMuted,
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ActivityResultsPage(activity: activity),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (isStrength)
                      StrengthAnalysisSection(activity: activity)
                    else
                      ActivityAnalysisChartsSection(activity: activity),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStrengthHero(RecordedActivityModel activity) {
    final muscles = MuscleGroup.fromLabels(activity.trainedMuscles);
    return Container(
      key: const Key('strength_review_hero'),
      decoration: BoxDecoration(
        gradient: Styles.surfaceGradient(
          start: Styles.canvas,
          end: Styles.surfaceElevated,
          begin: Alignment.topCenter,
          endAlignment: Alignment.bottomCenter,
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 56,
        20,
        24,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: MuscleBodyMap(
          selectedMuscles: muscles,
          height: 200,
          compact: true,
        ),
      ),
    );
  }

  Widget _buildRouteMap(RecordedActivityModel activity) {
    final latLngs = _visibleLatLngs(activity);

    return FlutterMap(
      mapController: _mapController,
      options: latLngs.isNotEmpty
          ? MapOptions(
              initialCameraFit: RouteCameraHelper.buildCameraFit(
                points: latLngs,
                padding: _mapPadding(context),
              ),
              maxZoom: 19,
              onMapReady: () => _isMapReady = true,
            )
          : MapOptions(
              initialCenter: const LatLng(-6.2088, 106.8456),
              initialZoom: 15,
              maxZoom: 19,
              onMapReady: () => _isMapReady = true,
            ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.kelompok_strava_uas_moprog',
          maxNativeZoom: 19,
        ),
        if (latLngs.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: latLngs,
                strokeWidth: 4.5,
                color: Styles.primaryLight,
              ),
            ],
          ),
        if (latLngs.isNotEmpty)
          MarkerLayer(
            markers: [
              Marker(
                point: latLngs.first,
                width: 14,
                height: 14,
                child: Container(
                  decoration: BoxDecoration(
                    color: Styles.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: Styles.canvas, width: 2),
                  ),
                ),
              ),
              if (latLngs.length >= 2)
                Marker(
                  point: latLngs.last,
                  width: 14,
                  height: 14,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Styles.primaryLight,
                      shape: BoxShape.circle,
                      border: Border.all(color: Styles.canvas, width: 2),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _ReviewStatBlock extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewStatBlock({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: Styles.cardDecoration(radius: Radii.field),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Styles.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Styles.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _SocialActionButton({
    required this.icon,
    required this.label,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.chip),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: enabled ? Styles.primaryLight : Styles.textMuted,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: enabled ? Styles.textPrimary : Styles.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
