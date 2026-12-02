import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/user_location_marker.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/edit_profile/providers/athlete_profile_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_cadence_parser.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_heart_rate_parser.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/gps_tracking_filter.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/map_layer_config.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/record_sport_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/route_camera_helper.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/tracker_settings.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/record_sport_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/recorded_activity_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/save_activity_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/ble_heart_rate_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/live_location_beacon_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/route_navigation_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/ble_hr_sensor_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/heart_rate_measure_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/live_location_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/map_overlay_sheets.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_selector_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/navigation_route_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/sport_filter_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/strength_tracking_canvas.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/tracker_settings_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/settings/settings_provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';

enum _TrackingPhase { idle, recording, paused }

/// Live activity recording screen with map, GPS tracking, timer, and resizable controls.
class RecordTrackPage extends ConsumerStatefulWidget {
  static const String routeName = '/record/track';

  final String? initialSportName;
  final List<String>? initialTargetMuscles;
  final bool autoStart;
  final bool enableLiveLocation;
  final WidgetBuilder? mapOverride;
  final BleHeartRateService? bleHeartRateService;

  const RecordTrackPage({
    super.key,
    this.initialSportName,
    this.initialTargetMuscles,
    this.autoStart = false,
    this.enableLiveLocation = true,
    this.mapOverride,
    this.bleHeartRateService,
  });

  @override
  ConsumerState<RecordTrackPage> createState() => _RecordTrackPageState();
}

class _RecordTrackPageState extends ConsumerState<RecordTrackPage> {
  static const double _collapsedFraction = 0.34;
  static const double _expandedFraction = 0.70;
  static const double _telemetryBarHeight = 84.0;

  final MapController _mapController = MapController();
  LatLng? _userPosition;
  StreamSubscription<Position>? _positionSub;
  bool _follow = true;
  bool _isMapReady = false;
  double _viewportHeight = 600.0;

  RecordSportItem? _pendingInitialSport;
  _TrackingPhase _phase = _TrackingPhase.idle;
  Timer? _timer;
  DateTime? _startedAt;
  int _movingSeconds = 0;
  int _elapsedSeconds = 0;
  double _distanceKm = 0;
  double _currentSpeedKmh = 0;
  double _elevationGainM = 0;
  double? _smoothedAltitudeM;
  double? _elevationAnchorM;
  LatLng? _lastRecordedPoint;
  DateTime? _lastRecordedAt;
  final List<TrackPoint> _routePoints = [];

  int _currentHeartRateBpm = 0;
  HeartRateSource _heartRateSource = HeartRateSource.unmeasured;
  final List<HeartRateSample> _heartRateSamples = [];
  final Set<MuscleGroup> _selectedMuscles = {};
  final List<StrengthSetLog> _strengthSets = [];

  late final BleHeartRateService _bleService =
      widget.bleHeartRateService ?? BleHeartRateService();
  String? _connectedBleDeviceId;
  String? _connectedBleDeviceName;
  StreamSubscription<BleHeartRatePacket>? _bleHrSub;
  String? _connectedCadenceDeviceId;
  String? _connectedCadenceDeviceName;
  int _sensorCadenceSpm = 0;
  StreamSubscription<BleCadenceSample>? _bleCadenceSub;

  MapLayerConfig _mapLayerConfig = const MapLayerConfig();
  List<({String name, LatLng point})> _poiSpots = const [];
  TrackerSettings _trackerSettings = const TrackerSettings();
  bool _isAutoPaused = false;
  int _lowSpeedStreakSeconds = 0;
  int _lastAnnouncedSplitIndex = 0;

  final LiveLocationBeaconService _beaconService =
      const LiveLocationBeaconService();
  LiveBeaconSession? _activeBeacon;
  DateTime? _lastBeaconSyncAt;

  NavigationTarget? _navigationTarget;
  NavigationProgress? _navigationProgress;
  bool _isPickingDestination = false;

  bool _isTelemetryFullScreen = false;
  double _sheetFraction = _collapsedFraction;

  @override
  void initState() {
    super.initState();
    unawaited(_loadTrackerPreferences());
    unawaited(_loadPoiSpots());
    Future.microtask(() {
      if (!mounted) return;
      if (ref.read(recordedActivitiesProvider).isEmpty) {
        ref.read(recordedActivitiesProvider.notifier).load();
      }
    });
    if (widget.initialSportName != null) {
      final initial = RecordSportCatalog.byName(widget.initialSportName!);
      if (ref.read(selectedRecordSportProvider).id != initial.id) {
        _pendingInitialSport = initial;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref.read(selectedRecordSportProvider.notifier).select(initial);
          if (_pendingInitialSport != null) {
            setState(() => _pendingInitialSport = null);
          }
        });
      }
    }
    if (widget.initialTargetMuscles != null &&
        widget.initialTargetMuscles!.isNotEmpty) {
      _selectedMuscles.addAll(
        MuscleGroup.fromLabels(widget.initialTargetMuscles!),
      );
    }
    if (widget.autoStart) {
      _startRecording();
    }
  }

  Future<void> _loadTrackerPreferences() async {
    final layerConfig = await MapLayerPrefs.load();
    final settings = await TrackerSettingsStore.load();
    if (!mounted) return;
    setState(() {
      _mapLayerConfig = layerConfig;
      _trackerSettings = settings;
    });
    if (_phase == _TrackingPhase.recording) {
      unawaited(TrackerNativeBridge.setKeepScreenOn(settings.keepScreenOn));
    }
  }

  Future<void> _loadPoiSpots() async {
    try {
      final raw = await rootBundle.loadString('asset/spots.json');
      final decoded = jsonDecode(raw);
      if (decoded is! List || !mounted) return;
      final loaded = <({String name, LatLng point})>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          final name = entry['name'] as String?;
          final lat = (entry['lat'] as num?)?.toDouble();
          final lng = (entry['lng'] as num?)?.toDouble();
          if (name != null && lat != null && lng != null) {
            loaded.add((name: name, point: LatLng(lat, lng)));
          }
        }
      }
      if (mounted) {
        setState(() => _poiSpots = loaded);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionSub?.cancel();
    _bleHrSub?.cancel();
    _bleCadenceSub?.cancel();
    if (_connectedBleDeviceId != null) {
      unawaited(_bleService.disconnect(_connectedBleDeviceId!));
    }
    if (_connectedCadenceDeviceId != null) {
      unawaited(_bleService.disconnect(_connectedCadenceDeviceId!));
    }
    if (_activeBeacon?.isActive == true) {
      unawaited(_beaconService.stopBeacon(_activeBeacon!));
    }
    unawaited(TrackerNativeBridge.setKeepScreenOn(false));
    unawaited(TrackerNativeBridge.stopSpeaking());
    super.dispose();
  }

  RecordSportItem get _activeSport =>
      _pendingInitialSport ?? ref.read(selectedRecordSportProvider);

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSeconds++;
        if (_phase == _TrackingPhase.recording) {
          if (_trackerSettings.autoPauseEnabled &&
              !_activeSport.isStrengthMode &&
              _routePoints.length >= 2) {
            if (_currentSpeedKmh < _trackerSettings.autoPauseSpeedKmh) {
              _lowSpeedStreakSeconds++;
              if (_lowSpeedStreakSeconds >= 5) {
                _isAutoPaused = true;
              }
            } else {
              _lowSpeedStreakSeconds = 0;
              _isAutoPaused = false;
            }
          } else {
            _isAutoPaused = false;
          }
          if (!_isAutoPaused) {
            _movingSeconds++;
          }
        }
      });
      if (_phase == _TrackingPhase.recording) {
        _syncLiveBeacon();
      }
    });
  }

  void _syncLiveBeacon({bool force = false}) {
    final beacon = _activeBeacon;
    if (beacon == null || !beacon.isActive) return;
    final now = DateTime.now();
    if (!force &&
        beacon.lastLat != null &&
        _lastBeaconSyncAt != null &&
        now.difference(_lastBeaconSyncAt!).inSeconds < 5) {
      return;
    }
    _lastBeaconSyncAt = now;
    unawaited(
      _beaconService
          .updateBeacon(
            beacon,
            lat: _userPosition?.latitude,
            lng: _userPosition?.longitude,
            distanceKm: _distanceKm,
            elapsedSeconds: _elapsedSeconds,
            speedKmh: _currentSpeedKmh,
          )
          .then((updated) {
            if (mounted) {
              setState(() => _activeBeacon = updated);
            }
          }),
    );
  }

  void _startRecording() {
    _startedAt ??= DateTime.now();
    _phase = _TrackingPhase.recording;
    _isAutoPaused = false;
    _lowSpeedStreakSeconds = 0;
    if (!_activeSport.isStrengthMode) {
      _seedInitialAnchorPoint();
    }
    unawaited(
      TrackerNativeBridge.setKeepScreenOn(_trackerSettings.keepScreenOn),
    );
    _syncLiveBeacon(force: true);
    _startTimer();
  }

  void _pauseRecording() {
    setState(() {
      _phase = _TrackingPhase.paused;
      _isAutoPaused = false;
      _lowSpeedStreakSeconds = 0;
      _lastRecordedPoint = null;
      _lastRecordedAt = null;
      _currentSpeedKmh = 0;
    });
  }

  void _resumeRecording() {
    setState(() {
      _phase = _TrackingPhase.recording;
      _isAutoPaused = false;
      _lowSpeedStreakSeconds = 0;
      _seedInitialAnchorPoint();
    });
    unawaited(
      TrackerNativeBridge.setKeepScreenOn(_trackerSettings.keepScreenOn),
    );
    _syncLiveBeacon(force: true);
    _startTimer();
  }

  void _seedInitialAnchorPoint() {
    final pos = _userPosition;
    if (pos == null) return;
    final now = DateTime.now();
    _lastRecordedPoint = pos;
    _lastRecordedAt = now;
    if (_routePoints.isEmpty) {
      _routePoints.add(
        TrackPoint(
          lat: pos.latitude,
          lng: pos.longitude,
          elevationM: _elevationAnchorM ?? 0,
          timestamp: now,
          distanceKm: _distanceKm,
          speedKmh: 0,
          paceMinPerKm: 0,
          powerWatts: 0,
          cadenceSpm: 0,
        ),
      );
    }
  }

  Future<void> _finishAndOpenSave(RecordSportItem selectedSport) async {
    _timer?.cancel();
    final isStrength = selectedSport.isStrengthMode;
    final hasHeartRate =
        isStrength || _heartRateSamples.isNotEmpty || _currentHeartRateBpm > 0;
    final avgHr = hasHeartRate
        ? (_heartRateSamples.isNotEmpty
              ? HeartRateEngine.averageBpm(_heartRateSamples)
              : _currentHeartRateBpm)
        : 0;
    final maxHr = hasHeartRate
        ? (_heartRateSamples.isNotEmpty
              ? HeartRateEngine.maxBpm(_heartRateSamples)
              : _currentHeartRateBpm)
        : 0;

    final draft = RecordedActivityDraft(
      sportName: selectedSport.name,
      startedAt: _startedAt ?? DateTime.now(),
      movingTime: Duration(seconds: _movingSeconds),
      elapsedTime: Duration(seconds: _elapsedSeconds),
      distanceKm: isStrength ? 0 : _distanceKm,
      elevationGainM: isStrength ? 0 : _elevationGainM,
      routePoints: isStrength ? const [] : List<TrackPoint>.from(_routePoints),
      anchorLat: isStrength ? null : _userPosition?.latitude,
      anchorLng: isStrength ? null : _userPosition?.longitude,
      heartRateSamples: hasHeartRate
          ? List<HeartRateSample>.from(_heartRateSamples)
          : const [],
      avgHeartRateBpm: avgHr,
      maxHeartRateBpm: maxHr,
      trainedMuscles: isStrength
          ? _selectedMuscles.map((m) => m.label).toList()
          : const [],
      strengthSets: isStrength
          ? List<StrengthSetLog>.from(_strengthSets)
          : const [],
    );

    final result = await Navigator.of(context).push<SaveActivityBackResult>(
      MaterialPageRoute<SaveActivityBackResult>(
        builder: (_) =>
            SaveActivityPage(draft: draft, mapOverride: widget.mapOverride),
      ),
    );

    if (!mounted) return;
    if (result == SaveActivityBackResult.resume) {
      _resumeRecording();
    } else if (result == SaveActivityBackResult.discarded) {
      if (_activeBeacon?.isActive == true) {
        unawaited(_beaconService.stopBeacon(_activeBeacon!));
      }
      Navigator.of(context).pop();
    } else {
      if (_activeBeacon?.isActive == true) {
        unawaited(_beaconService.stopBeacon(_activeBeacon!));
      }
      setState(_resetTrackingState);
    }
  }

  void _resetTrackingState() {
    _timer?.cancel();
    _timer = null;
    _phase = _TrackingPhase.idle;
    _isAutoPaused = false;
    _lowSpeedStreakSeconds = 0;
    _lastAnnouncedSplitIndex = 0;
    _startedAt = null;
    _movingSeconds = 0;
    _elapsedSeconds = 0;
    _distanceKm = 0;
    _currentSpeedKmh = 0;
    _elevationGainM = 0;
    _smoothedAltitudeM = null;
    _elevationAnchorM = null;
    _lastRecordedPoint = null;
    _lastRecordedAt = null;
    _routePoints.clear();
    _currentHeartRateBpm = 0;
    _heartRateSource = HeartRateSource.unmeasured;
    _heartRateSamples.clear();
    _strengthSets.clear();
    _activeBeacon = null;
    _lastBeaconSyncAt = null;
    unawaited(TrackerNativeBridge.setKeepScreenOn(false));
  }

  Future<void> _handleBleSensorAction() async {
    final result = await showBleSensorHubSheet(
      context,
      service: _bleService,
      connectedHrName: _connectedBleDeviceName,
      connectedCadenceName: _connectedCadenceDeviceName,
    );
    if (result == null || !mounted) return;

    if (result.sensorType == BleSensorType.heartRate &&
        result.hrStream != null) {
      await _bleHrSub?.cancel();
      if (_connectedBleDeviceId != null &&
          _connectedBleDeviceId != result.deviceId) {
        unawaited(_bleService.disconnect(_connectedBleDeviceId!));
      }
      setState(() {
        _connectedBleDeviceId = result.deviceId;
        _connectedBleDeviceName = result.deviceName;
        _heartRateSource = HeartRateSource.bleSensor;
      });

      _bleHrSub = result.hrStream!.listen((packet) {
        if (!mounted) return;
        setState(() {
          _currentHeartRateBpm = packet.bpm;
          _heartRateSource = HeartRateSource.bleSensor;
          if (_phase == _TrackingPhase.recording || _heartRateSamples.isEmpty) {
            _heartRateSamples.add(
              HeartRateSample(
                timestamp: DateTime.now(),
                bpm: packet.bpm,
                elapsedSeconds: _movingSeconds,
                source: HeartRateSource.bleSensor.name,
              ),
            );
          }
        });
      });
    } else if (result.cadenceStream != null) {
      await _bleCadenceSub?.cancel();
      if (_connectedCadenceDeviceId != null &&
          _connectedCadenceDeviceId != result.deviceId) {
        unawaited(_bleService.disconnect(_connectedCadenceDeviceId!));
      }
      setState(() {
        _connectedCadenceDeviceId = result.deviceId;
        _connectedCadenceDeviceName = result.deviceName;
      });
      _bleCadenceSub = result.cadenceStream!.listen((sample) {
        if (!mounted) return;
        setState(() {
          _sensorCadenceSpm = sample.cadenceSpm;
          if (sample.speedKmh != null && _phase == _TrackingPhase.recording) {
            _currentSpeedKmh = sample.speedKmh!;
          }
        });
      });
    }
  }

  String get _sensorSubtitle {
    final parts = <String>[
      if (_connectedBleDeviceName != null) 'HR: $_connectedBleDeviceName',
      if (_connectedCadenceDeviceName != null)
        'Cadence: $_connectedCadenceDeviceName',
    ];
    return parts.isEmpty ? 'Connect HR or cadence strap' : parts.join(' • ');
  }

  Future<void> _handleShareLiveLocation() async {
    final action = await showLiveLocationSheet(
      context,
      activeSession: _activeBeacon,
      sportName: _activeSport.name,
      onShareLink: (url) async {
        try {
          await SharePlus.instance.share(
            ShareParams(
              text: 'Track my live ${_activeSport.name} on STRIDE: $url',
            ),
          );
        } catch (_) {}
      },
    );
    if (!mounted || action == null || action == LiveLocationSheetAction.none) {
      return;
    }

    if (action == LiveLocationSheetAction.start) {
      final session = await _beaconService.startBeacon(
        sportName: _activeSport.name,
        lat: _userPosition?.latitude,
        lng: _userPosition?.longitude,
        distanceKm: _distanceKm,
        elapsedSeconds: _elapsedSeconds,
        speedKmh: _currentSpeedKmh,
      );
      if (!mounted) return;
      setState(() {
        _activeBeacon = session;
        _lastBeaconSyncAt = DateTime.now();
      });
      _showMessage(
        session.syncedToCloud
            ? 'Live beacon started & syncing.'
            : 'Live beacon link ready.',
      );
      await _handleShareLiveLocation();
    } else if (action == LiveLocationSheetAction.stop &&
        _activeBeacon != null) {
      final stopped = await _beaconService.stopBeacon(_activeBeacon!);
      if (!mounted) return;
      setState(() => _activeBeacon = stopped);
      _showMessage('Live beacon stopped.');
    }
  }

  Future<void> _handleNavigationAction() async {
    final recorded = ref.read(recordedActivitiesProvider);
    final result = await showNavigationRouteSheet(
      context,
      recordedActivities: recorded,
      activeTarget: _navigationTarget,
    );
    if (!mounted || result == null) return;

    switch (result) {
      case SelectSavedRouteResult(:final target):
        setState(() {
          _navigationTarget = target;
          _isPickingDestination = false;
          _navigationProgress = _userPosition != null
              ? RouteNavigationService.computeProgress(
                  current: _userPosition!,
                  target: target,
                )
              : null;
        });
        _showMessage('Following "${target.name}".');
      case PickDestinationOnMapResult():
        setState(() => _isPickingDestination = true);
        _showMessage('Tap anywhere on the map to set your destination.');
      case ClearNavigationResult():
        setState(() {
          _navigationTarget = null;
          _navigationProgress = null;
          _isPickingDestination = false;
        });
        _showMessage('Route navigation cleared.');
    }
  }

  Future<void> _handleMapTapForDestination(LatLng destination) async {
    if (!_isPickingDestination) return;
    setState(() => _isPickingDestination = false);
    final origin = _userPosition ?? const LatLng(-6.2088, 106.8456);
    final target = await RouteNavigationService.fetchRouteToDestination(
      origin: origin,
      destination: destination,
      sportName: _activeSport.name,
    );
    if (!mounted) return;
    setState(() {
      _navigationTarget = target;
      _navigationProgress = RouteNavigationService.computeProgress(
        current: origin,
        target: target,
      );
    });
    _showMessage(
      'Route ready (${target.totalDistanceKm.toStringAsFixed(2)} km • ${target.sourceLabel}).',
    );
  }

  Future<void> _handleTrackerSettingsAction() async {
    final currentUnit = ref.read(settingsProvider).unit;
    final updated = await showTrackerSettingsSheet(
      context,
      initialSettings: _trackerSettings,
      currentUnit: currentUnit,
      onUnitChanged: (unit) {
        ref.read(settingsProvider.notifier).setUnit(unit);
      },
    );
    if (!mounted || updated == null) return;
    final accuracyChanged =
        updated.gpsAccuracyMode != _trackerSettings.gpsAccuracyMode;
    setState(() => _trackerSettings = updated);
    await TrackerSettingsStore.save(updated);
    if (_phase == _TrackingPhase.recording) {
      unawaited(TrackerNativeBridge.setKeepScreenOn(updated.keepScreenOn));
    }
    if (accuracyChanged && widget.enableLiveLocation) {
      unawaited(_positionSub?.cancel());
      _positionSub = null;
      unawaited(_startTracking());
    }
    _showMessage('Tracker settings saved.');
  }

  void _checkSplitCue() {
    if (!_trackerSettings.audioCuesEnabled ||
        _trackerSettings.splitIntervalKm <= 0) {
      return;
    }
    final nextSplitIndex = (_distanceKm / _trackerSettings.splitIntervalKm)
        .floor();
    if (nextSplitIndex > _lastAnnouncedSplitIndex && nextSplitIndex > 0) {
      _lastAnnouncedSplitIndex = nextSplitIndex;
      final splitKm = nextSplitIndex * _trackerSettings.splitIntervalKm;
      final label = splitKm % 1 == 0
          ? '${splitKm.toInt()} kilometers'
          : '${splitKm.toStringAsFixed(1)} kilometers';
      final mins = _movingSeconds ~/ 60;
      final secs = _movingSeconds % 60;
      unawaited(HapticFeedback.mediumImpact());
      unawaited(
        TrackerNativeBridge.speak(
          '$label completed. Moving time $mins minutes $secs seconds.',
        ),
      );
      _showMessage('Split reached: $label');
    }
  }

  Future<void> _openHeartRateMeasureSheet() async {
    final result = await showHeartRateMeasureSheet(
      context,
      enableCamera: widget.enableLiveLocation,
    );
    if (result == null || !mounted) return;
    setState(() {
      _currentHeartRateBpm = result.bpm;
      _heartRateSource = result.source;
      _heartRateSamples.add(
        HeartRateSample(
          timestamp: DateTime.now(),
          bpm: result.bpm,
          elapsedSeconds: _movingSeconds,
          source: result.source.name,
        ),
      );
    });
  }

  Future<void> _openMuscleSelector() async {
    final result = await showMuscleSelectorSheet(
      context: context,
      initialMuscles: _selectedMuscles,
      initialSets: _strengthSets,
    );
    if (result == null || !mounted) return;
    setState(() {
      _selectedMuscles
        ..clear()
        ..addAll(result.muscles);
      _strengthSets
        ..clear()
        ..addAll(result.sets);
    });
  }

  void _toggleMuscle(MuscleGroup muscle) {
    setState(() {
      if (_selectedMuscles.contains(muscle)) {
        _selectedMuscles.remove(muscle);
      } else {
        _selectedMuscles.add(muscle);
      }
    });
  }

  void _adjustManualBpm(int delta) {
    setState(() {
      final base = _currentHeartRateBpm > 0 ? _currentHeartRateBpm : 70;
      _currentHeartRateBpm = (base + delta).clamp(
        40,
        HeartRateEngine.defaultMaxBpm + 20,
      );
      _heartRateSource = HeartRateSource.manual;
      _heartRateSamples.add(
        HeartRateSample(
          timestamp: DateTime.now(),
          bpm: _currentHeartRateBpm,
          elapsedSeconds: _movingSeconds,
          source: HeartRateSource.manual.name,
        ),
      );
    });
  }

  Future<bool> _ensurePermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showMessage('Aktifkan GPS dulu');
        return false;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage('Izin lokasi ditolak');
        return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _startTracking() async {
    if (!widget.enableLiveLocation || _positionSub != null) return;
    if (!await _ensurePermission()) return;

    // Warm up initial fix immediately so short walks capture start coordinates.
    try {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        _handlePositionUpdate(lastKnown);
      }
    } catch (_) {}

    final desiredAccuracy =
        _trackerSettings.gpsAccuracyMode == GpsAccuracyMode.highAccuracy
        ? LocationAccuracy.best
        : LocationAccuracy.medium;

    try {
      final current = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: desiredAccuracy),
      );
      if (mounted) {
        _handlePositionUpdate(current);
      }
    } catch (_) {}

    try {
      _positionSub =
          Geolocator.getPositionStream(
            locationSettings: LocationSettings(
              accuracy: desiredAccuracy,
              distanceFilter:
                  _trackerSettings.gpsAccuracyMode ==
                      GpsAccuracyMode.highAccuracy
                  ? 2
                  : 8,
            ),
          ).listen(
            (pos) {
              if (!mounted) return;
              _handlePositionUpdate(pos);
            },
            onError: (e) {
              _positionSub?.cancel();
              _positionSub = null;
              _showMessage('Gagal ambil lokasi: $e');
            },
          );
    } catch (_) {
      _positionSub = null;
    }
  }

  double _resolveAthleteWeightKg() {
    try {
      final parsed = ref.read(athleteProfileProvider).parsedWeightKg;
      if (parsed >= 30.0 && parsed <= 200.0) return parsed;
    } catch (_) {}
    return GpsTrackingFilter.defaultBodyMassKg;
  }

  void _handlePositionUpdate(Position pos) {
    if (!GpsTrackingFilter.isAcceptableFix(accuracyMeters: pos.accuracy)) {
      return;
    }

    final latLng = LatLng(pos.latitude, pos.longitude);
    final now = DateTime.now();
    final RecordSportItem currentSport =
        _pendingInitialSport ?? ref.read(selectedRecordSportProvider);
    final sportName = currentSport.name;

    setState(() {
      _userPosition = latLng;

      if (_phase == _TrackingPhase.recording) {
        final prev = _lastRecordedPoint;
        final prevAt = _lastRecordedAt;
        var deltaMeters = 0.0;

        if (prev != null && prevAt != null) {
          deltaMeters = const Distance().as(LengthUnit.Meter, prev, latLng);
          final deltaSeconds = now.difference(prevAt).inMilliseconds / 1000.0;

          if (deltaMeters < GpsTrackingFilter.minMoveNoiseMeters &&
              pos.accuracy > 10.0) {
            return;
          }
          if (!GpsTrackingFilter.isPlausibleJump(
            deltaMeters: deltaMeters,
            deltaSeconds: deltaSeconds,
            sportName: sportName,
          )) {
            return;
          }

          _distanceKm += deltaMeters / 1000.0;
          _currentSpeedKmh = GpsTrackingFilter.computeSpeedKmh(
            gpsSpeedMs: pos.speed,
            deltaMeters: deltaMeters,
            deltaSeconds: deltaSeconds,
            previousSpeedKmh: _currentSpeedKmh,
          );
        } else {
          _currentSpeedKmh = pos.speed >= 0.2 ? pos.speed * 3.6 : 0.0;
        }

        final elev = GpsTrackingFilter.processAltitudeSample(
          rawAltitudeM: pos.altitude,
          altitudeAccuracyMeters: pos.altitudeAccuracy,
          deltaMeters: deltaMeters,
          previousSmoothedM: _smoothedAltitudeM,
          previousAnchorM: _elevationAnchorM,
        );
        _smoothedAltitudeM = elev.smoothedAltitudeM;
        _elevationAnchorM = elev.anchorAltitudeM;
        _elevationGainM += elev.addedGainM;

        final pace = _currentSpeedKmh > 0.3 ? 60.0 / _currentSpeedKmh : 0.0;
        _routePoints.add(
          TrackPoint(
            lat: pos.latitude,
            lng: pos.longitude,
            elevationM: elev.smoothedAltitudeM,
            timestamp: now,
            distanceKm: _distanceKm,
            speedKmh: _currentSpeedKmh,
            paceMinPerKm: pace,
            powerWatts: GpsTrackingFilter.estimatePowerWatts(
              speedKmh: _currentSpeedKmh,
              sportName: sportName,
              grade: elev.grade,
              massKg: _resolveAthleteWeightKg(),
            ),
            cadenceSpm: _sensorCadenceSpm > 0
                ? _sensorCadenceSpm
                : GpsTrackingFilter.estimateCadenceSpm(
                    speedKmh: _currentSpeedKmh,
                    sportName: sportName,
                  ),
          ),
        );
        _lastRecordedPoint = latLng;
        _lastRecordedAt = now;
      }

      if (_navigationTarget != null) {
        _navigationProgress = RouteNavigationService.computeProgress(
          current: latLng,
          target: _navigationTarget!,
        );
      }
    });

    if (_phase == _TrackingPhase.recording) {
      _checkSplitCue();
    }

    _syncLiveBeacon();

    if (_follow) {
      _fitCameraToCurrentPath();
    }
  }

  void _fitCameraToCurrentPath() {
    if (!_isMapReady || !_follow || !mounted) return;
    final points = <LatLng>[for (final p in _routePoints) LatLng(p.lat, p.lng)];
    if (points.isEmpty && _userPosition != null) {
      points.add(_userPosition!);
    }
    if (points.isEmpty) return;

    final padding = RouteCameraHelper.computeVisiblePadding(
      screenHeight: _viewportHeight,
      topInset: MediaQuery.paddingOf(context).top,
      bottomCoveredFraction: _sheetFraction,
      horizontal: 36,
      topBarHeight: 68,
    );
    final maxZoom = points.length >= 2
        ? RouteCameraHelper.defaultMaxRouteZoom
        : RouteCameraHelper.singlePointMaxZoom;

    _mapController.fitCamera(
      RouteCameraHelper.buildCameraFit(
        points: points,
        padding: padding,
        maxZoom: maxZoom,
      ),
    );
  }

  void _recenter() {
    if (_userPosition == null && _routePoints.isEmpty) {
      if (widget.enableLiveLocation) {
        _startTracking();
      } else {
        _showMessage('Acquiring GPS...');
      }
      return;
    }
    setState(() => _follow = true);
    _fitCameraToCurrentPath();
  }

  void _showMessage(String text) {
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
            text,
            style: const TextStyle(color: Styles.textPrimary),
          ),
        ),
      );
  }

  Future<void> _openSportFilter() async {
    final RecordSportItem currentSport =
        _pendingInitialSport ?? ref.read(selectedRecordSportProvider);
    final chosen = await showSportFilterSheet(
      context,
      selectedSport: currentSport,
    );
    if (chosen != null && mounted) {
      _pendingInitialSport = null;
      ref.read(selectedRecordSportProvider.notifier).select(chosen);
    }
  }

  void _toggleMenuExpansion() {
    setState(() {
      _sheetFraction = _sheetFraction >= 0.52
          ? _collapsedFraction
          : _expandedFraction;
    });
    if (_follow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fitCameraToCurrentPath();
      });
    }
  }

  String get _gpsStatusLabel =>
      _userPosition == null ? 'Acquiring GPS' : 'GPS Ready';

  String get _formattedTime =>
      formatDurationClock(Duration(seconds: _movingSeconds));

  String get _formattedDistance => '${_distanceKm.toStringAsFixed(2)} km';

  String get _formattedSpeed =>
      _currentSpeedKmh > 0 ? _currentSpeedKmh.toStringAsFixed(1) : '--.-';

  @override
  Widget build(BuildContext context) {
    final RecordSportItem selectedSport =
        _pendingInitialSport ?? ref.watch(selectedRecordSportProvider);

    if (_isTelemetryFullScreen) {
      return _buildFullScreenTelemetry(context, selectedSport);
    }

    return Scaffold(
      backgroundColor: Styles.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final totalHeight = constraints.maxHeight;
          _viewportHeight = totalHeight;
          final totalBottomHeight = totalHeight * _sheetFraction;
          final menuHeight = (totalBottomHeight - _telemetryBarHeight).clamp(
            110.0,
            totalHeight * 0.62,
          );
          final showExtraItems = menuHeight > 165.0;
          final isStrength = selectedSport.isStrengthMode;

          return Stack(
            children: [
              Positioned.fill(
                child: isStrength
                    ? StrengthTrackingCanvas(
                        sport: selectedSport,
                        currentBpm: _currentHeartRateBpm,
                        avgBpm: _heartRateSamples.isNotEmpty
                            ? HeartRateEngine.averageBpm(_heartRateSamples)
                            : _currentHeartRateBpm,
                        maxBpm: _heartRateSamples.isNotEmpty
                            ? HeartRateEngine.maxBpm(_heartRateSamples)
                            : _currentHeartRateBpm,
                        samples: _heartRateSamples,
                        heartRateSource: _heartRateSource,
                        isRecording: _phase == _TrackingPhase.recording,
                        selectedMuscles: _selectedMuscles,
                        loggedSets: _strengthSets,
                        bottomReservedHeight: totalBottomHeight,
                        onMeasurePulse: _openHeartRateMeasureSheet,
                        onManualBpmAdjusted: _adjustManualBpm,
                        connectedSensorName: _connectedBleDeviceName,
                        onConnectBleSensor: _handleBleSensorAction,
                        onToggleMuscle: _toggleMuscle,
                        onOpenMuscleSelector: _openMuscleSelector,
                      )
                    : (widget.mapOverride?.call(context) ?? _buildMap()),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCircleControl(
                          icon: Icons.chevron_left,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.end,
                            children: [
                              if (_isAutoPaused)
                                _buildStatusPill(
                                  label: 'Auto-paused',
                                  color: Styles.warning,
                                  icon: Icons.pause_circle_outline,
                                ),
                              if (_activeBeacon?.isActive == true)
                                _buildStatusPill(
                                  label: 'LIVE BEACON',
                                  color: Styles.success,
                                  icon: Icons.sensors,
                                ),
                              if (_isPickingDestination)
                                _buildStatusPill(
                                  label: 'Tap map to set destination',
                                  color: Styles.primaryLight,
                                  icon: Icons.touch_app_outlined,
                                ),
                              if (_navigationProgress != null &&
                                  _navigationTarget != null)
                                _buildStatusPill(
                                  key: const Key('navigation_hud_pill'),
                                  label: _navigationProgress!.isOffRoute
                                      ? 'Off route • ${_navigationProgress!.distanceRemainingKm.toStringAsFixed(2)} km ${_navigationProgress!.cardinalDirection}'
                                      : '${_navigationProgress!.distanceRemainingKm.toStringAsFixed(2)} km ${_navigationProgress!.cardinalDirection}',
                                  color: _navigationProgress!.isOffRoute
                                      ? Styles.danger
                                      : Styles.primaryLight,
                                  icon: Icons.navigation_outlined,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isStrength)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildCircleControl(
                              icon: Icons.info_outline,
                              tooltip: 'Map data sources',
                              onPressed: () => showMapDataSourcesSheet(
                                context,
                                config: _mapLayerConfig,
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildCircleControl(
                                  icon: Icons.layers_outlined,
                                  tooltip: 'Map layers',
                                  onPressed: () async {
                                    final updated = await showMapLayersSheet(
                                      context,
                                      initialConfig: _mapLayerConfig,
                                    );
                                    if (!mounted || updated == null) return;
                                    setState(() => _mapLayerConfig = updated);
                                    await MapLayerPrefs.save(updated);
                                  },
                                ),
                                const SizedBox(height: 10),
                                _buildCircleControl(
                                  icon: Icons.explore,
                                  tooltip: 'Center map',
                                  iconColor: _follow
                                      ? Styles.primaryLight
                                      : Styles.textPrimary,
                                  onPressed: _recenter,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    _buildCompactTelemetryBar(selectedSport),
                    _buildResizableMenu(
                      totalHeight: totalHeight,
                      menuHeight: menuHeight,
                      showExtraItems: showExtraItems,
                      selectedSport: selectedSport,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusPill({
    Key? key,
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Styles.canvas.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(Radii.chip),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    final recordedHistory = _mapLayerConfig.showPersonalHeatmap
        ? ref
              .watch(recordedActivitiesProvider)
              .where((a) => a.routePoints.length >= 2)
              .toList(growable: false)
        : const <RecordedActivityModel>[];

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: const LatLng(-6.2088, 106.8456),
        initialZoom: 16,
        maxZoom: 19,
        onTap: (_, point) {
          if (_isPickingDestination) {
            unawaited(_handleMapTapForDestination(point));
          }
        },
        onMapReady: () {
          _isMapReady = true;
          if (widget.enableLiveLocation) {
            _startTracking();
          }
          _fitCameraToCurrentPath();
        },
        onPositionChanged: (camera, hasGesture) {
          if (hasGesture && _follow) {
            setState(() => _follow = false);
          }
        },
      ),
      children: [
        TileLayer(
          urlTemplate: _mapLayerConfig.mapType.urlTemplate,
          subdomains: _mapLayerConfig.mapType.subdomains,
          userAgentPackageName: 'com.example.kelompok_strava_uas_moprog',
          maxNativeZoom: 19,
          tileBuilder: _mapLayerConfig.mapType.useDarkFilter
              ? (context, tileWidget, tile) => ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    -0.88,
                    0,
                    0,
                    0,
                    224,
                    0,
                    -0.88,
                    0,
                    0,
                    222,
                    0,
                    0,
                    -0.82,
                    0,
                    232,
                    0,
                    0,
                    0,
                    1,
                    0,
                  ]),
                  child: tileWidget,
                )
              : null,
        ),
        if (_mapLayerConfig.mapType.overlayUrlTemplate != null)
          TileLayer(
            urlTemplate: _mapLayerConfig.mapType.overlayUrlTemplate!,
            subdomains: _mapLayerConfig.mapType.subdomains,
            userAgentPackageName: 'com.example.kelompok_strava_uas_moprog',
            maxNativeZoom: 19,
          ),
        if (_mapLayerConfig.showTrailOverlay)
          TileLayer(
            urlTemplate: MapLayerConfig.trailOverlayUrl,
            userAgentPackageName: 'com.example.kelompok_strava_uas_moprog',
            maxNativeZoom: 18,
          ),
        if (recordedHistory.isNotEmpty)
          PolylineLayer(
            polylines: [
              for (final act in recordedHistory)
                Polyline(
                  points: [
                    for (final p in act.routePoints) LatLng(p.lat, p.lng),
                  ],
                  strokeWidth: 3.5,
                  color: Styles.primary.withValues(alpha: 0.35),
                ),
            ],
          ),
        if (_navigationTarget != null &&
            _navigationTarget!.waypoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: _navigationTarget!.waypoints,
                strokeWidth: 4.5,
                color: Styles.warning.withValues(alpha: 0.85),
              ),
            ],
          ),
        if (_routePoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [for (final p in _routePoints) LatLng(p.lat, p.lng)],
                strokeWidth: 4.5,
                color: Styles.primaryLight,
              ),
            ],
          ),
        if (_mapLayerConfig.showPointsOfInterest && _poiSpots.isNotEmpty)
          MarkerLayer(
            markers: [
              for (final spot in _poiSpots)
                Marker(
                  point: spot.point,
                  width: 34,
                  height: 34,
                  child: Tooltip(
                    message: spot.name,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Styles.surfaceElevated,
                        shape: BoxShape.circle,
                        border: Border.all(color: Styles.primaryLight),
                      ),
                      child: const Icon(
                        Icons.place,
                        color: Styles.primaryLight,
                        size: 18,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        if (_navigationTarget != null &&
            _navigationTarget!.waypoints.isNotEmpty)
          MarkerLayer(
            markers: [
              Marker(
                point: _navigationTarget!.waypoints.last,
                width: 36,
                height: 36,
                child: const Icon(
                  Icons.flag_circle,
                  color: Styles.warning,
                  size: 32,
                ),
              ),
            ],
          ),
        if (_userPosition != null)
          MarkerLayer(
            markers: [
              Marker(
                point: _userPosition!,
                width: 48,
                height: 48,
                child: const UserLocationMarker(),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildCircleControl({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color iconColor = Styles.textPrimary,
  }) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Styles.canvas.withValues(alpha: 0.88),
        shape: BoxShape.circle,
        border: Border.all(color: Styles.border),
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: iconColor, size: 22),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildCompactTelemetryBar(RecordSportItem selectedSport) {
    final isStrength = selectedSport.isStrengthMode;
    final statusColor = isStrength
        ? (_currentHeartRateBpm > 0 ? Styles.success : Styles.textMuted)
        : (_userPosition == null ? Styles.warning : Styles.success);
    final statusLabel = isStrength ? _heartRateSource.label : _gpsStatusLabel;

    return Container(
      height: _telemetryBarHeight,
      decoration: const BoxDecoration(
        color: Styles.surfaceElevated,
        border: Border(
          top: BorderSide(color: Styles.border),
          bottom: BorderSide(color: Styles.border),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _isTelemetryFullScreen = true),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          statusLabel,
                          style: const TextStyle(
                            color: Styles.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const Icon(
                      Icons.open_in_full_rounded,
                      color: Styles.textSecondary,
                      size: 16,
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _TelemetryMetricCell(
                        label: 'Time',
                        value: _formattedTime,
                      ),
                    ),
                    Expanded(
                      child: _TelemetryMetricCell(
                        label: isStrength ? 'Heart Rate' : 'Distance',
                        value: isStrength
                            ? (_currentHeartRateBpm > 0
                                  ? '$_currentHeartRateBpm bpm'
                                  : '-- bpm')
                            : _formattedDistance,
                      ),
                    ),
                    Expanded(
                      child: _TelemetryMetricCell(
                        label: isStrength ? 'Muscles' : 'Speed (km/h)',
                        value: isStrength
                            ? '${_selectedMuscles.length} active'
                            : _formattedSpeed,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResizableMenu({
    required double totalHeight,
    required double menuHeight,
    required bool showExtraItems,
    required RecordSportItem selectedSport,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      height: menuHeight,
      decoration: const BoxDecoration(
        color: Styles.surface,
        border: Border(top: BorderSide(color: Styles.borderStrong)),
      ),
      child: SafeArea(
        top: false,
        child: ClipRect(
          child: Column(
            children: [
              GestureDetector(
                key: const Key('record_track_drag_handle'),
                behavior: HitTestBehavior.opaque,
                onTap: _toggleMenuExpansion,
                onVerticalDragUpdate: (details) {
                  if (totalHeight <= 0) return;
                  setState(() {
                    _sheetFraction =
                        (_sheetFraction - details.delta.dy / totalHeight).clamp(
                          _collapsedFraction,
                          _expandedFraction,
                        );
                  });
                },
                onVerticalDragEnd: (_) {
                  setState(() {
                    _sheetFraction = _sheetFraction >= 0.52
                        ? _expandedFraction
                        : _collapsedFraction;
                  });
                  if (_follow) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _fitCameraToCurrentPath();
                    });
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Styles.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: _buildBottomControls(selectedSport),
              ),
              if (showExtraItems)
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    children: [
                      const Divider(color: Styles.divider),
                      _MenuOptionTile(
                        key: const Key('tracker_menu_live_location'),
                        icon: Icons.share_location_outlined,
                        title: 'Share live location',
                        subtitle: _activeBeacon?.isActive == true
                            ? 'Live • Sharing beacon'
                            : 'Off',
                        onTap: _handleShareLiveLocation,
                      ),
                      _MenuOptionTile(
                        key: const Key('tracker_menu_navigation'),
                        icon: Icons.navigation_outlined,
                        title: 'Navigation',
                        subtitle:
                            _navigationTarget?.name ??
                            (_isPickingDestination
                                ? 'Tap map to route'
                                : 'Off'),
                        onTap: _handleNavigationAction,
                      ),
                      _MenuOptionTile(
                        key: const Key('tracker_menu_add_sensor'),
                        icon: Icons.sensors_outlined,
                        title: 'Add a sensor',
                        subtitle: _sensorSubtitle,
                        onTap: _handleBleSensorAction,
                      ),
                      _MenuOptionTile(
                        key: const Key('tracker_menu_settings'),
                        icon: Icons.tune_outlined,
                        title: 'Settings',
                        subtitle: _trackerSettings.summaryText,
                        onTap: _handleTrackerSettingsAction,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomControls(RecordSportItem selectedSport) {
    switch (_phase) {
      case _TrackingPhase.idle:
        return _buildThreeColumnActionBar(selectedSport);
      case _TrackingPhase.recording:
        return SizedBox(
          width: double.infinity,
          height: 54,
          child: Container(
            decoration: Styles.buttonDecoration(
              radius: Radii.button,
              withGlow: true,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.button),
                onTap: _pauseRecording,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.pause_rounded,
                      color: Styles.textPrimary,
                      size: 26,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Pause',
                      style: TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      case _TrackingPhase.paused:
        return Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 54,
                child: Container(
                  decoration: Styles.buttonDecoration(
                    radius: Radii.button,
                    withGlow: true,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Radii.button),
                      onTap: _resumeRecording,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            color: Styles.textPrimary,
                            size: 24,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Resume',
                            style: TextStyle(
                              color: Styles.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 54,
                child: Container(
                  decoration: BoxDecoration(
                    color: Styles.surfaceElevated,
                    borderRadius: BorderRadius.circular(Radii.button),
                    border: Border.all(color: Styles.borderStrong),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Radii.button),
                      onTap: () => _finishAndOpenSave(selectedSport),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.stop_rounded,
                            color: Styles.textPrimary,
                            size: 24,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Finish',
                            style: TextStyle(
                              color: Styles.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildThreeColumnActionBar(RecordSportItem selectedSport) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.chip),
            onTap: _openSportFilter,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selectedSport.icon,
                    color: Styles.primaryLight,
                    size: 24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedSport.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Semantics(
              button: true,
              label: 'Start recording',
              child: Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Styles.primary,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(_startRecording),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Styles.textPrimary,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.chip),
            onTap: selectedSport.isStrengthMode
                ? _openMuscleSelector
                : () => _showMessage('Add Route coming soon.'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selectedSport.isStrengthMode
                        ? Icons.accessibility_new_rounded
                        : Icons.alt_route_rounded,
                    color: selectedSport.isStrengthMode
                        ? Styles.primaryLight
                        : Styles.textSecondary,
                    size: 24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedSport.isStrengthMode ? 'Muscles' : 'Add Route',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selectedSport.isStrengthMode
                          ? Styles.textPrimary
                          : Styles.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFullScreenTelemetry(
    BuildContext context,
    RecordSportItem selectedSport,
  ) {
    final isStrength = selectedSport.isStrengthMode;
    final zone = _currentHeartRateBpm > 0
        ? HeartRateEngine.zoneForBpm(_currentHeartRateBpm)
        : null;
    final statusBadge = isStrength
        ? (_currentHeartRateBpm > 0 && zone != null
              ? '${_heartRateSource.label} · ${zone.shortLabel}'
              : _heartRateSource.label)
        : _gpsStatusLabel;

    return Scaffold(
      backgroundColor: Styles.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildCircleControl(
                    icon: Icons.chevron_left,
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Styles.surfaceElevated,
                      borderRadius: BorderRadius.circular(Radii.chip),
                      border: Border.all(color: Styles.border),
                    ),
                    child: Text(
                      statusBadge,
                      style: const TextStyle(
                        color: Styles.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _buildCircleControl(
                    icon: Icons.close_fullscreen_rounded,
                    tooltip: 'Exit full screen',
                    onPressed: () =>
                        setState(() => _isTelemetryFullScreen = false),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'TIME',
                      style: TextStyle(
                        color: Styles.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formattedTime,
                      style: const TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 56,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(color: Styles.divider, height: 1),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isStrength ? 'HEART RATE (BPM)' : 'DISTANCE (KM)',
                            style: const TextStyle(
                              color: Styles.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isStrength
                                ? (_currentHeartRateBpm > 0
                                      ? '$_currentHeartRateBpm'
                                      : '--')
                                : _distanceKm.toStringAsFixed(2),
                            style: const TextStyle(
                              color: Styles.textPrimary,
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const VerticalDivider(color: Styles.divider, width: 1),
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isStrength ? 'ACTIVE MUSCLES' : 'SPEED (KM/H)',
                            style: const TextStyle(
                              color: Styles.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isStrength
                                ? '${_selectedMuscles.length}'
                                : _formattedSpeed,
                            style: const TextStyle(
                              color: Styles.textPrimary,
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: Styles.surface,
                border: Border(top: BorderSide(color: Styles.borderStrong)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: _buildBottomControls(selectedSport),
            ),
          ],
        ),
      ),
    );
  }
}

class _TelemetryMetricCell extends StatelessWidget {
  final String label;
  final String value;

  const _TelemetryMetricCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Styles.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Styles.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _MenuOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  const _MenuOptionTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: Icon(icon, color: Styles.primaryLight, size: 22),
        onTap: onTap,
        title: Text(
          title,
          style: const TextStyle(
            color: Styles.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: const TextStyle(
                  color: Styles.textSecondary,
                  fontSize: 12,
                ),
              ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: Styles.textMuted,
        ),
      ),
    );
  }
}
