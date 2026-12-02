import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/map/widgets/user_location_marker.dart';
import 'package:kelompok_strava_uas_moprog/features/profile/edit_profile/providers/athlete_profile_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ble_heart_rate_parser.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/gps_tracking_filter.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/muscle_group_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/record_sport_catalog.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/route_camera_helper.dart';
import 'package:kelompok_strava_uas_moprog/features/record/providers/record_sport_provider.dart';
import 'package:kelompok_strava_uas_moprog/features/record/save_activity_page.dart';
import 'package:kelompok_strava_uas_moprog/features/record/services/ble_heart_rate_service.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/activity_analysis_charts.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/ble_hr_sensor_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/heart_rate_measure_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/map_overlay_sheets.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/muscle_selector_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/sport_filter_sheet.dart';
import 'package:kelompok_strava_uas_moprog/features/record/widgets/strength_tracking_canvas.dart';
import 'package:latlong2/latlong.dart';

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

  bool _isTelemetryFullScreen = false;
  double _sheetFraction = _collapsedFraction;

  @override
  void initState() {
    super.initState();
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

  @override
  void dispose() {
    _timer?.cancel();
    _positionSub?.cancel();
    _bleHrSub?.cancel();
    if (_connectedBleDeviceId != null) {
      unawaited(_bleService.disconnect(_connectedBleDeviceId!));
    }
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
          _movingSeconds++;
        }
      });
    });
  }

  void _startRecording() {
    _startedAt ??= DateTime.now();
    _phase = _TrackingPhase.recording;
    if (!_activeSport.isStrengthMode) {
      _seedInitialAnchorPoint();
    }
    _startTimer();
  }

  void _pauseRecording() {
    setState(() {
      _phase = _TrackingPhase.paused;
      _lastRecordedPoint = null;
      _lastRecordedAt = null;
      _currentSpeedKmh = 0;
    });
  }

  void _resumeRecording() {
    setState(() {
      _phase = _TrackingPhase.recording;
      _seedInitialAnchorPoint();
    });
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
      heartRateSamples: isStrength
          ? List<HeartRateSample>.from(_heartRateSamples)
          : const [],
      avgHeartRateBpm: isStrength
          ? (_heartRateSamples.isNotEmpty
                ? HeartRateEngine.averageBpm(_heartRateSamples)
                : _currentHeartRateBpm)
          : 0,
      maxHeartRateBpm: isStrength
          ? (_heartRateSamples.isNotEmpty
                ? HeartRateEngine.maxBpm(_heartRateSamples)
                : _currentHeartRateBpm)
          : 0,
      trainedMuscles: isStrength
          ? _selectedMuscles.map((m) => m.label).toList()
          : const [],
      strengthSets: isStrength
          ? List<StrengthSetLog>.from(_strengthSets)
          : const [],
    );

    final result = await Navigator.of(context).push<SaveActivityBackResult>(
      MaterialPageRoute<SaveActivityBackResult>(
        builder: (_) => SaveActivityPage(
          draft: draft,
          mapOverride: widget.mapOverride,
        ),
      ),
    );

    if (!mounted) return;
    if (result == SaveActivityBackResult.resume) {
      _resumeRecording();
    } else if (result == SaveActivityBackResult.discarded) {
      Navigator.of(context).pop();
    } else {
      setState(_resetTrackingState);
    }
  }

  void _resetTrackingState() {
    _timer?.cancel();
    _timer = null;
    _phase = _TrackingPhase.idle;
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
  }

  Future<void> _handleBleSensorAction() async {
    if (_connectedBleDeviceId != null) {
      final id = _connectedBleDeviceId!;
      await _bleHrSub?.cancel();
      _bleHrSub = null;
      await _bleService.disconnect(id);
      if (!mounted) return;
      setState(() {
        _connectedBleDeviceId = null;
        _connectedBleDeviceName = null;
        if (_heartRateSource == HeartRateSource.bleSensor) {
          _heartRateSource = _heartRateSamples.isEmpty
              ? HeartRateSource.unmeasured
              : HeartRateSource.manual;
        }
      });
      return;
    }

    final result = await showBleHrSensorSheet(context, service: _bleService);
    if (result == null || !mounted) return;

    await _bleHrSub?.cancel();
    setState(() {
      _connectedBleDeviceId = result.deviceId;
      _connectedBleDeviceName = result.deviceName;
      _heartRateSource = HeartRateSource.bleSensor;
    });

    _bleHrSub = result.stream.listen((packet) {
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

    try {
      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
        ),
      );
      if (mounted) {
        _handlePositionUpdate(current);
      }
    } catch (_) {}

    try {
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 2,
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
          deltaMeters = const Distance().as(
            LengthUnit.Meter,
            prev,
            latLng,
          );
          final deltaSeconds =
              now.difference(prevAt).inMilliseconds / 1000.0;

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
            cadenceSpm: GpsTrackingFilter.estimateCadenceSpm(
              speedKmh: _currentSpeedKmh,
              sportName: sportName,
            ),
          ),
        );
        _lastRecordedPoint = latLng;
        _lastRecordedAt = now;
      }
    });

    if (_follow) {
      _fitCameraToCurrentPath();
    }
  }

  void _fitCameraToCurrentPath() {
    if (!_isMapReady || !_follow || !mounted) return;
    final points = <LatLng>[
      for (final p in _routePoints) LatLng(p.lat, p.lng),
    ];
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
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _buildCircleControl(
                      icon: Icons.chevron_left,
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).pop(),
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
                              onPressed: () => showMapDataSourcesSheet(context),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildCircleControl(
                                  icon: Icons.layers_outlined,
                                  tooltip: 'Map layers',
                                  onPressed: () => showMapLayersSheet(context),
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

  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: const LatLng(-6.2088, 106.8456),
        initialZoom: 16,
        maxZoom: 19,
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
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.kelompok_strava_uas_moprog',
          maxNativeZoom: 19,
        ),
        if (_routePoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [
                  for (final p in _routePoints) LatLng(p.lat, p.lng),
                ],
                strokeWidth: 4.5,
                color: Styles.primaryLight,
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
                      const _MenuOptionTile(
                        icon: Icons.share_location_outlined,
                        title: 'Share live location',
                        subtitle: 'Off',
                      ),
                      const _MenuOptionTile(
                        icon: Icons.navigation_outlined,
                        title: 'Navigation',
                        subtitle: 'Off',
                      ),
                      _MenuOptionTile(
                        icon: Icons.sensors_outlined,
                        title: 'Add a sensor',
                        subtitle: _connectedBleDeviceName,
                        onTap: _handleBleSensorAction,
                      ),
                      const _MenuOptionTile(
                        icon: Icons.tune_outlined,
                        title: 'Settings',
                        subtitle: 'Audio cues, auto-pause, live segments',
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

  const _TelemetryMetricCell({
    required this.label,
    required this.value,
  });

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
          style: const TextStyle(
            color: Styles.textSecondary,
            fontSize: 11,
          ),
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
