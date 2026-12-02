import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/activity_review_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/add_gear_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/record_sport_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_selector_sheet.dart';

/// Result returned when navigating back from SaveActivityPage without saving.
enum SaveActivityBackResult { resume, discarded }

/// Draft telemetry passed from RecordTrackPage into SaveActivityPage.
class RecordedActivityDraft {
  final String sportName;
  final DateTime startedAt;
  final Duration movingTime;
  final Duration elapsedTime;
  final double distanceKm;
  final double elevationGainM;
  final List<TrackPoint> routePoints;
  final double? anchorLat;
  final double? anchorLng;
  final List<HeartRateSample> heartRateSamples;
  final int avgHeartRateBpm;
  final int maxHeartRateBpm;
  final List<String> trainedMuscles;
  final List<StrengthSetLog> strengthSets;

  const RecordedActivityDraft({
    required this.sportName,
    required this.startedAt,
    required this.movingTime,
    required this.elapsedTime,
    required this.distanceKm,
    required this.elevationGainM,
    required this.routePoints,
    this.anchorLat,
    this.anchorLng,
    this.heartRateSamples = const [],
    this.avgHeartRateBpm = 0,
    this.maxHeartRateBpm = 0,
    this.trainedMuscles = const [],
    this.strengthSets = const [],
  });
}

/// Form for saving a newly finished activity or editing an existing one.
class SaveActivityPage extends ConsumerStatefulWidget {
  final RecordedActivityDraft? draft;
  final RecordedActivityModel? existingActivity;
  final bool isEditMode;
  final List<String> preAddedMediaPaths;
  final WidgetBuilder? mapOverride;

  const SaveActivityPage({
    super.key,
    this.draft,
    this.existingActivity,
    this.isEditMode = false,
    this.preAddedMediaPaths = const [],
    this.mapOverride,
  }) : assert(draft != null || existingActivity != null);

  @override
  ConsumerState<SaveActivityPage> createState() => _SaveActivityPageState();
}

class _SaveActivityPageState extends ConsumerState<SaveActivityPage> {
  static const _availableTags = <String>[
    'Race',
    'For a Cause',
    'Workout',
    'Recovery',
    'Commute',
    'With Pet',
    'With Kid',
  ];

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _privateNoteController;

  final List<String> _mediaPaths = [];
  final Set<String> _selectedTags = {};

  bool _hasSlidExertion = false;
  double _exertionValue = 0;
  bool _showExertionDetails = true;

  GearItem? _selectedGear;
  ActivityVisibility _visibility = ActivityVisibility.everyone;
  bool _hideStartTime = false;
  bool _hidePace = false;
  bool _hideCalories = false;
  bool _muteFromFeeds = false;

  final Set<MuscleGroup> _trainedMuscles = {};
  final List<StrengthSetLog> _strengthSets = [];

  String get _sportName =>
      widget.existingActivity?.sportName ?? widget.draft!.sportName;

  bool get _isStrength => RecordSportCatalog.isStrengthSportName(_sportName);

  @override
  void initState() {
    super.initState();
    final existing = widget.existingActivity;
    final draft = widget.draft;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _privateNoteController = TextEditingController(
      text: existing?.privateNote ?? '',
    );
    if (existing != null) {
      _mediaPaths.addAll(existing.mediaPaths);
      _selectedTags.addAll(existing.activityTags);
      if (existing.perceivedExertion != null) {
        _hasSlidExertion = true;
        _exertionValue = existing.perceivedExertion!.index.toDouble();
      }
      _selectedGear = existing.gear;
      _visibility = existing.visibility;
      _hideStartTime = existing.hideStartTime;
      _hidePace = existing.hidePace;
      _hideCalories = existing.hideCalories;
      _muteFromFeeds = existing.muteFromFeeds;
      _trainedMuscles.addAll(MuscleGroup.fromLabels(existing.trainedMuscles));
      _strengthSets.addAll(existing.strengthSets);
    } else if (draft != null) {
      _trainedMuscles.addAll(MuscleGroup.fromLabels(draft.trainedMuscles));
      _strengthSets.addAll(draft.strengthSets);
    }
    for (final path in widget.preAddedMediaPaths) {
      if (!_mediaPaths.contains(path)) {
        _mediaPaths.add(path);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _privateNoteController.dispose();
    super.dispose();
  }

  PerceivedExertionLevel? get _currentExertion => _hasSlidExertion
      ? PerceivedExertionLevel.values[_exertionValue.round().clamp(0, 3)]
      : null;

  Future<void> _pickMedia() async {
    final picker = ImagePicker();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Styles.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: Styles.primaryLight,
                  ),
                  title: const Text(
                    'Add Photo',
                    style: TextStyle(color: Styles.textPrimary),
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    try {
                      final file = await picker.pickImage(
                        source: ImageSource.gallery,
                      );
                      if (file != null && mounted) {
                        setState(() => _mediaPaths.add(file.path));
                      }
                    } catch (_) {}
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.videocam_outlined,
                    color: Styles.primaryLight,
                  ),
                  title: const Text(
                    'Add Video',
                    style: TextStyle(color: Styles.textPrimary),
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    try {
                      final file = await picker.pickVideo(
                        source: ImageSource.gallery,
                      );
                      if (file != null && mounted) {
                        setState(() => _mediaPaths.add(file.path));
                      }
                    } catch (_) {}
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickActivityTags() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Styles.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Activity tag',
                            style: TextStyle(
                              color: Styles.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text(
                            'Done',
                            style: TextStyle(color: Styles.primaryLight),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final tag in _availableTags)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _selectedTags.contains(tag),
                        activeColor: Styles.primary,
                        title: Text(
                          tag,
                          style: const TextStyle(color: Styles.textPrimary),
                        ),
                        onChanged: (checked) {
                          setSheetState(() {
                            if (checked ?? false) {
                              _selectedTags.add(tag);
                            } else {
                              _selectedTags.remove(tag);
                            }
                          });
                          setState(() {});
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openAddGear() async {
    final created = await Navigator.of(context).push<GearItem>(
      MaterialPageRoute<GearItem>(builder: (_) => const AddGearPage()),
    );
    if (created != null && mounted) {
      setState(() => _selectedGear = created);
    }
  }

  Future<void> _pickVisibility() async {
    final chosen = await showModalBottomSheet<ActivityVisibility>(
      context: context,
      backgroundColor: Styles.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Who can see',
                  style: TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final option in ActivityVisibility.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      option.label,
                      style: const TextStyle(color: Styles.textPrimary),
                    ),
                    trailing: _visibility == option
                        ? const Icon(Icons.check, color: Styles.primaryLight)
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(option),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (chosen != null && mounted) {
      setState(() => _visibility = chosen);
    }
  }

  Future<void> _pickHiddenDetails() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Styles.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Hidden Details',
                            style: TextStyle(
                              color: Styles.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hidden details info',
                          icon: const Icon(
                            Icons.info_outline,
                            color: Styles.primaryLight,
                          ),
                          onPressed: _showHiddenDetailsInfo,
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Start time',
                        style: TextStyle(color: Styles.textPrimary),
                      ),
                      value: _hideStartTime,
                      activeThumbColor: Styles.primaryLight,
                      onChanged: (v) {
                        setSheetState(() => _hideStartTime = v);
                        setState(() => _hideStartTime = v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Pace',
                        style: TextStyle(color: Styles.textPrimary),
                      ),
                      value: _hidePace,
                      activeThumbColor: Styles.primaryLight,
                      onChanged: (v) {
                        setSheetState(() => _hidePace = v);
                        setState(() => _hidePace = v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Calories',
                        style: TextStyle(color: Styles.textPrimary),
                      ),
                      value: _hideCalories,
                      activeThumbColor: Styles.primaryLight,
                      onChanged: (v) {
                        setSheetState(() => _hideCalories = v);
                        setState(() => _hideCalories = v);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showHiddenDetailsInfo() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Styles.surfaceElevated,
        title: const Text(
          'Hidden Details',
          style: TextStyle(color: Styles.textPrimary),
        ),
        content: const Text(
          'This section hides the options you have selected (such as Start time, Pace, or Calories) from other viewers on your activity.',
          style: TextStyle(color: Styles.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(
              'OK',
              style: TextStyle(color: Styles.primaryLight),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDiscard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Styles.surfaceElevated,
        title: const Text(
          'Permanently discard this activity?',
          style: TextStyle(color: Styles.textPrimary, fontSize: 17),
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
            child: const Text(
              'OK',
              style: TextStyle(color: Styles.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.of(context).pop(SaveActivityBackResult.discarded);
    }
  }

  Future<void> _handleSave() async {
    if (widget.isEditMode && widget.existingActivity != null) {
      final updated = widget.existingActivity!.copyWith(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        privateNote: _privateNoteController.text.trim(),
        mediaPaths: List<String>.from(_mediaPaths),
        activityTags: _selectedTags.toList(),
        perceivedExertion: _currentExertion,
        clearExertion: _currentExertion == null,
        gear: _selectedGear,
        clearGear: _selectedGear == null,
        visibility: _visibility,
        hideStartTime: _hideStartTime,
        hidePace: _hidePace,
        hideCalories: _hideCalories,
        muteFromFeeds: _muteFromFeeds,
        trainedMuscles: _trainedMuscles.map((m) => m.label).toList(),
        strengthSets: List<StrengthSetLog>.from(_strengthSets),
      );
      await ref
          .read(recordedActivitiesProvider.notifier)
          .updateActivity(updated);
      if (!mounted) return;
      Navigator.of(context).pop(updated);
      return;
    }

    final draft = widget.draft!;
    final saved = ActivityTelemetryBuilder.buildFinalized(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      sportName: draft.sportName,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      privateNote: _privateNoteController.text.trim(),
      startedAt: draft.startedAt,
      endedAt: DateTime.now(),
      movingTime: draft.movingTime,
      elapsedTime: draft.elapsedTime,
      rawDistanceKm: draft.distanceKm,
      rawElevationGainM: draft.elevationGainM,
      rawRoutePoints: draft.routePoints,
      mediaPaths: List<String>.from(_mediaPaths),
      activityTags: _selectedTags.toList(),
      perceivedExertion: _currentExertion,
      gear: _selectedGear,
      visibility: _visibility,
      hideStartTime: _hideStartTime,
      hidePace: _hidePace,
      hideCalories: _hideCalories,
      muteFromFeeds: _muteFromFeeds,
      anchorLat: draft.anchorLat,
      anchorLng: draft.anchorLng,
      heartRateSamples: draft.heartRateSamples,
      avgHeartRateBpm: draft.avgHeartRateBpm,
      maxHeartRateBpm: draft.maxHeartRateBpm,
      trainedMuscles: _trainedMuscles.map((m) => m.label).toList(),
      strengthSets: List<StrengthSetLog>.from(_strengthSets),
    );

    final persisted = await ref
        .read(recordedActivitiesProvider.notifier)
        .saveActivity(saved);
    if (!mounted) return;

    await _showCelebrationDialog(persisted);
    if (!mounted) return;

    final currentRoute = ModalRoute.of(context);
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        builder: (_) => ActivityReviewPage(
          activityId: persisted.id,
          initialActivity: persisted,
          mapOverride: widget.mapOverride,
        ),
      ),
      (route) => route.isFirst && route != currentRoute,
    );
  }

  Future<void> _showCelebrationDialog(RecordedActivityModel saved) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Styles.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.card),
            side: const BorderSide(color: Styles.borderGlow),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1.0),
                duration: const Duration(milliseconds: 450),
                curve: Curves.elasticOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Styles.primaryGradient,
                    boxShadow: Styles.glow(intensity: 0.5, blur: 18),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Styles.textPrimary,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Good job!',
                style: TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${saved.effectiveTitle} saved. Keep building your momentum!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Styles.textSecondary,
                  fontSize: 13.5,
                ),
              ),
              if (saved.streakWeeks > 0) ...[
                const SizedBox(height: 12),
                Container(
                  key: const Key('celebration_streak_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Styles.warning.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(Radii.button),
                    border: Border.all(
                      color: Styles.warning.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: Styles.warning,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${saved.streakWeeks} ${saved.streakWeeks == 1 ? 'week' : 'weeks'} streak!',
                        style: const TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Continue',
                style: TextStyle(
                  color: Styles.primaryLight,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final gears = ref.watch(gearListProvider);
    final selectedGear = _selectedGear;
    final hiddenSummary = [
      if (_hideStartTime) 'Start time',
      if (_hidePace) 'Pace',
      if (_hideCalories) 'Calories',
    ];

    final scaffold = Scaffold(
      backgroundColor: Styles.canvas,
      appBar: AppBar(
        backgroundColor: Styles.canvas,
        foregroundColor: Styles.textPrimary,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (widget.isEditMode) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pop(SaveActivityBackResult.resume);
            }
          },
        ),
        title: Text(
          widget.isEditMode ? 'Edit Activity' : 'Save Activity',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildInputField(
            controller: _titleController,
            hint: 'Title your ${_sportName.toLowerCase()}',
          ),
          const SizedBox(height: 12),
          _buildInputField(
            controller: _descriptionController,
            hint:
                "How'd it go? Share more about your activity and use the at sign to tag someone",
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: Styles.cardDecoration(radius: Radii.field),
            child: InkWell(
              onTap: _pickMedia,
              child: Column(
                children: [
                  const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: Styles.primaryLight,
                    size: 28,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _mediaPaths.isEmpty
                        ? 'Upload photo or video'
                        : '${_mediaPaths.length} media selected (tap to add)',
                    style: const TextStyle(
                      color: Styles.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          if (_isStrength) ...[
            _buildStrengthSummaryCard(),
            const SizedBox(height: 22),
          ],
          const Text(
            'Details',
            style: TextStyle(
              color: Styles.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _buildBoxButton(
            label: _selectedTags.isEmpty
                ? 'Activity tag'
                : _selectedTags.join(', '),
            isPlaceholder: _selectedTags.isEmpty,
            onTap: _pickActivityTags,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: Styles.cardDecoration(radius: Radii.field),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Perceived Exertion',
                  style: TextStyle(
                    color: Styles.primaryLight,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _currentExertion?.label ?? 'How did that activity feel?',
                  style: const TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Slider(
                  value: _exertionValue,
                  min: 0,
                  max: 3,
                  divisions: 3,
                  activeColor: Styles.primaryLight,
                  inactiveColor: Styles.borderStrong,
                  onChanged: (value) {
                    setState(() {
                      _hasSlidExertion = true;
                      _exertionValue = value;
                    });
                  },
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Easy',
                      style: TextStyle(color: Styles.textMuted, fontSize: 11),
                    ),
                    Text(
                      'Moderate',
                      style: TextStyle(color: Styles.textMuted, fontSize: 11),
                    ),
                    Text(
                      'Hard',
                      style: TextStyle(color: Styles.textMuted, fontSize: 11),
                    ),
                    Text(
                      'Max Effort',
                      style: TextStyle(color: Styles.textMuted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => setState(
                    () => _showExertionDetails = !_showExertionDetails,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      _showExertionDetails ? 'Hide details' : 'Show details',
                      style: const TextStyle(
                        color: Styles.primaryLight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (_showExertionDetails) ...[
                  const SizedBox(height: 6),
                  Text(
                    _currentExertion?.description ??
                        'What is Perceived Exertion? It rates how hard your body felt the workout was on a scale from Easy to Max Effort.',
                    style: const TextStyle(
                      color: Styles.textSecondary,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildInputField(
            controller: _privateNoteController,
            hint: 'Private note (only visible to you)',
            maxLines: 2,
          ),
          const SizedBox(height: 14),
          if (selectedGear != null || gears.isNotEmpty) ...[
            const Text(
              'Gear',
              style: TextStyle(
                color: Styles.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _buildBoxButton(
              label: selectedGear?.displayLabel ?? 'Select saved gear',
              isPlaceholder: selectedGear == null,
              onTap: () async {
                if (gears.isEmpty) return;
                final picked = await showModalBottomSheet<GearItem>(
                  context: context,
                  backgroundColor: Styles.surface,
                  builder: (sheetContext) => SafeArea(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final g in gears)
                          ListTile(
                            title: Text(
                              g.displayLabel,
                              style: const TextStyle(color: Styles.textPrimary),
                            ),
                            onTap: () => Navigator.of(sheetContext).pop(g),
                          ),
                      ],
                    ),
                  ),
                );
                if (picked != null && mounted) {
                  setState(() => _selectedGear = picked);
                }
              },
            ),
            const SizedBox(height: 10),
          ],
          _buildBoxButton(
            label: 'Add new gear',
            isPlaceholder: false,
            leadingIcon: Icons.add_circle_outline,
            onTap: _openAddGear,
          ),
          const SizedBox(height: 22),
          const Text(
            'Visibility',
            style: TextStyle(
              color: Styles.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Who can see',
            style: TextStyle(color: Styles.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 6),
          _buildBoxButton(
            label: _visibility.label,
            isPlaceholder: false,
            onTap: _pickVisibility,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Hidden Details',
                style: TextStyle(color: Styles.textSecondary, fontSize: 12),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: _showHiddenDetailsInfo,
                child: const Icon(
                  Icons.info_outline,
                  color: Styles.primaryLight,
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildBoxButton(
            label: hiddenSummary.isEmpty ? 'Choose' : hiddenSummary.join(', '),
            isPlaceholder: hiddenSummary.isEmpty,
            onTap: _pickHiddenDetails,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: Styles.cardDecoration(radius: Radii.field),
            child: Material(
              color: Colors.transparent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _muteFromFeeds,
                    activeColor: Styles.primary,
                    title: const Text(
                      "Don't publish to Home or Club feeds",
                      style: TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onChanged: (v) =>
                        setState(() => _muteFromFeeds = v ?? false),
                  ),
                  const Text(
                    'This activity will still be visible on your profile',
                    style: TextStyle(color: Styles.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          if (!widget.isEditMode) ...[
            OutlinedButton(
              onPressed: _confirmDiscard,
              style: OutlinedButton.styleFrom(
                foregroundColor: Styles.danger,
                side: const BorderSide(color: Styles.danger),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.button),
                ),
              ),
              child: const Text(
                'Discard Activity',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Container(
            height: 48,
            decoration: Styles.buttonDecoration(
              radius: Radii.button,
              withGlow: true,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('save_activity_submit_button'),
                borderRadius: BorderRadius.circular(Radii.button),
                onTap: _handleSave,
                child: Center(
                  child: Text(
                    widget.isEditMode ? 'Update Activity' : 'Save Activity',
                    style: const TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );

    if (widget.isEditMode) return scaffold;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(SaveActivityBackResult.resume);
        }
      },
      child: scaffold,
    );
  }

  Future<void> _editStrengthMuscles() async {
    final result = await showMuscleSelectorSheet(
      context: context,
      initialMuscles: _trainedMuscles,
      initialSets: _strengthSets,
    );
    if (result == null || !mounted) return;
    setState(() {
      _trainedMuscles
        ..clear()
        ..addAll(result.muscles);
      _strengthSets
        ..clear()
        ..addAll(result.sets);
    });
  }

  Widget _buildStrengthSummaryCard() {
    final avgHr =
        widget.existingActivity?.avgHeartRateBpm ??
        widget.draft?.avgHeartRateBpm ??
        0;
    final maxHr =
        widget.existingActivity?.maxHeartRateBpm ??
        widget.draft?.maxHeartRateBpm ??
        0;
    return Container(
      key: const Key('save_strength_summary_card'),
      padding: const EdgeInsets.all(14),
      decoration: Styles.cardDecoration(radius: Radii.field, highlighted: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Strength & Heart Rate',
                style: TextStyle(
                  color: Styles.primaryLight,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextButton(
                onPressed: _editStrengthMuscles,
                child: const Text(
                  'Edit Muscles',
                  style: TextStyle(
                    color: Styles.primaryLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Avg HR: ${avgHr > 0 ? '$avgHr bpm' : '-- bpm'}',
                  style: const TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Max HR: ${maxHr > 0 ? '$maxHr bpm' : '-- bpm'}',
                  style: const TextStyle(
                    color: Styles.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${_strengthSets.length} sets',
                style: const TextStyle(
                  color: Styles.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_trainedMuscles.isEmpty)
            const Text(
              'No muscles selected yet. Tap Edit Muscles to tag trained groups.',
              style: TextStyle(color: Styles.textSecondary, fontSize: 12.5),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final muscle in _trainedMuscles)
                  Chip(
                    label: Text(
                      muscle.label,
                      style: const TextStyle(
                        color: Styles.secondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: Styles.surfaceHighlight,
                    side: const BorderSide(color: Styles.borderStrong),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Styles.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Styles.textMuted),
        filled: true,
        fillColor: Styles.fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.field),
          borderSide: const BorderSide(color: Styles.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.field),
          borderSide: const BorderSide(color: Styles.borderGlow),
        ),
      ),
    );
  }

  Widget _buildBoxButton({
    required String label,
    required bool isPlaceholder,
    required VoidCallback onTap,
    IconData? leadingIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Styles.fieldFill,
        borderRadius: BorderRadius.circular(Radii.field),
        border: Border.all(color: Styles.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.field),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, color: Styles.primaryLight, size: 20),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isPlaceholder
                          ? Styles.textMuted
                          : Styles.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Styles.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
