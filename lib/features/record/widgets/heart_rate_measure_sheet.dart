import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/heart_rate_telemetry.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/ppg_heart_rate_processor.dart';

/// Opens a modal sheet to measure real pulse via Camera + Torch PPG or Tap-to-Measure.
Future<({int bpm, HeartRateSource source})?> showHeartRateMeasureSheet(
  BuildContext context, {
  bool enableCamera = true,
  DateTime Function()? now,
}) {
  return showModalBottomSheet<({int bpm, HeartRateSource source})>(
    context: context,
    backgroundColor: Styles.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
    ),
    builder: (_) => _HeartRateMeasureSheetBody(
      enableCamera: enableCamera,
      now: now ?? DateTime.now,
    ),
  );
}

class _HeartRateMeasureSheetBody extends StatefulWidget {
  final bool enableCamera;
  final DateTime Function() now;

  const _HeartRateMeasureSheetBody({
    required this.enableCamera,
    required this.now,
  });

  @override
  State<_HeartRateMeasureSheetBody> createState() =>
      _HeartRateMeasureSheetBodyState();
}

class _HeartRateMeasureSheetBodyState
    extends State<_HeartRateMeasureSheetBody> {
  bool _useCameraMode = true;

  // Camera PPG state
  CameraController? _cameraController;
  final PpgHeartRateProcessor _ppgProcessor = PpgHeartRateProcessor();
  PpgReading _ppgReading = const PpgReading(
    quality: PpgSignalQuality.waitingForFinger,
    bpm: null,
    progress: 0,
    statusMessage: 'Initializing rear camera & flash...',
  );
  bool _cameraUnavailable = false;
  int _lastProcessedMs = 0;

  // Tap-to-Measure state
  final TapPulseCalculator _tapCalculator = TapPulseCalculator();
  int? _tapBpm;

  @override
  void initState() {
    super.initState();
    if (widget.enableCamera) {
      _initCameraPpg();
    } else {
      _cameraUnavailable = true;
    }
  }

  @override
  void dispose() {
    unawaited(_disposeCamera());
    super.dispose();
  }

  Future<void> _disposeCamera() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller == null) return;
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } catch (_) {}
    try {
      if (controller.value.isInitialized) {
        await controller.setFlashMode(FlashMode.off);
      }
    } catch (_) {}
    try {
      await controller.dispose();
    } catch (_) {}
  }

  Future<void> _initCameraPpg() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _cameraUnavailable = true;
          _ppgReading = const PpgReading(
            quality: PpgSignalQuality.waitingForFinger,
            bpm: null,
            progress: 0,
            statusMessage: 'Camera unavailable on this device. Use Tap-to-Measure instead.',
          );
        });
        return;
      }

      final rearCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        rearCamera,
        ResolutionPreset.low,
        enableAudio: false,
      );
      _cameraController = controller;
      await controller.initialize();
      try {
        await controller.setFlashMode(FlashMode.torch);
      } catch (_) {}

      await controller.startImageStream(_onCameraFrame);
      if (!mounted) return;
      setState(() {
        _ppgReading = const PpgReading(
          quality: PpgSignalQuality.waitingForFinger,
          bpm: null,
          progress: 0,
          statusMessage: 'Place fingertip gently over rear camera & flash',
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cameraUnavailable = true;
        _ppgReading = const PpgReading(
          quality: PpgSignalQuality.waitingForFinger,
          bpm: null,
          progress: 0,
          statusMessage: 'Camera unavailable or permission denied. Use Tap-to-Measure instead.',
        );
      });
    }
  }

  void _onCameraFrame(CameraImage image) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastProcessedMs < 50) return; // ~20 Hz cap
    _lastProcessedMs = nowMs;

    final ({double redMean, bool fingerDetected}) sample;
    if (image.format.group == ImageFormatGroup.bgra8888 &&
        image.planes.isNotEmpty) {
      sample = _extractBgraCenterMean(image);
    } else if (image.planes.length >= 3) {
      sample = _extractYuvCenterMean(image);
    } else {
      return;
    }

    final reading = _ppgProcessor.addSample(
      timestampMs: nowMs,
      redMean: sample.redMean,
      fingerDetected: sample.fingerDetected,
    );
    if (!mounted) return;
    setState(() => _ppgReading = reading);
  }

  ({double redMean, bool fingerDetected}) _extractYuvCenterMean(
    CameraImage image,
  ) {
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    final width = image.width;
    final height = image.height;

    final xStart = width ~/ 3;
    final xEnd = (width * 2) ~/ 3;
    final yStart = height ~/ 3;
    final yEnd = (height * 2) ~/ 3;

    var ySum = 0.0;
    var uSum = 0.0;
    var vSum = 0.0;
    var count = 0;

    final uvRowStride = uPlane.bytesPerRow;
    final uvPixelStride = uPlane.bytesPerPixel ?? 1;

    for (var y = yStart; y < yEnd; y += 2) {
      final yRowOffset = y * yPlane.bytesPerRow;
      final uvRowOffset = (y ~/ 2) * uvRowStride;
      for (var x = xStart; x < xEnd; x += 2) {
        final yIdx = yRowOffset + x;
        final uvIdx = uvRowOffset + (x ~/ 2) * uvPixelStride;
        if (yIdx < yPlane.bytes.length &&
            uvIdx < uPlane.bytes.length &&
            uvIdx < vPlane.bytes.length) {
          ySum += yPlane.bytes[yIdx];
          uSum += uPlane.bytes[uvIdx];
          vSum += vPlane.bytes[uvIdx];
          count++;
        }
      }
    }

    if (count == 0) {
      return (redMean: 0.0, fingerDetected: false);
    }
    return PpgHeartRateProcessor.analyzeYuvCenterMeans(
      yMean: ySum / count,
      uMean: uSum / count,
      vMean: vSum / count,
    );
  }

  ({double redMean, bool fingerDetected}) _extractBgraCenterMean(
    CameraImage image,
  ) {
    final plane = image.planes[0];
    final bytes = plane.bytes;
    final rowStride = plane.bytesPerRow;
    final width = image.width;
    final height = image.height;

    final xStart = width ~/ 3;
    final xEnd = (width * 2) ~/ 3;
    final yStart = height ~/ 3;
    final yEnd = (height * 2) ~/ 3;

    var rSum = 0.0;
    var gSum = 0.0;
    var bSum = 0.0;
    var count = 0;

    for (var y = yStart; y < yEnd; y += 2) {
      final rowOffset = y * rowStride;
      for (var x = xStart; x < xEnd; x += 2) {
        final idx = rowOffset + x * 4;
        if (idx + 2 < bytes.length) {
          bSum += bytes[idx];
          gSum += bytes[idx + 1];
          rSum += bytes[idx + 2];
          count++;
        }
      }
    }

    if (count == 0) {
      return (redMean: 0.0, fingerDetected: false);
    }
    return PpgHeartRateProcessor.analyzeRgbMeans(
      redMean: rSum / count,
      greenMean: gSum / count,
      blueMean: bSum / count,
    );
  }

  void _recordTapBeat() {
    final nowMs = widget.now().millisecondsSinceEpoch;
    final result = _tapCalculator.recordTap(nowMs);
    setState(() => _tapBpm = result.bpm);
  }

  void _resetTap() {
    _tapCalculator.reset();
    setState(() => _tapBpm = null);
  }

  @override
  Widget build(BuildContext context) {
    final activeBpm = _useCameraMode ? _ppgReading.bpm : _tapBpm;
    final activeSource = _useCameraMode
        ? HeartRateSource.cameraPpg
        : HeartRateSource.tapPulse;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
            const Text(
              'Measure Real Pulse',
              style: TextStyle(
                color: Styles.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ModeTabButton(
                    key: const Key('hr_tab_camera'),
                    label: 'Camera PPG',
                    icon: Icons.camera_alt_outlined,
                    selected: _useCameraMode,
                    onTap: () => setState(() => _useCameraMode = true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ModeTabButton(
                    key: const Key('hr_tab_tap'),
                    label: 'Tap Pulse',
                    icon: Icons.touch_app_rounded,
                    selected: !_useCameraMode,
                    onTap: () => setState(() => _useCameraMode = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_useCameraMode) _buildCameraPpgBody() else _buildTapPulseBody(),
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('confirm_measured_bpm_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Styles.primary,
                foregroundColor: Styles.textPrimary,
                disabledBackgroundColor: Styles.surfaceElevated,
                disabledForegroundColor: Styles.textMuted,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.button),
                ),
              ),
              onPressed: activeBpm == null
                  ? null
                  : () =>
                        Navigator.of(context)
                            .pop((bpm: activeBpm, source: activeSource)),
              child: Text(
                activeBpm == null
                    ? 'Measure pulse to continue'
                    : 'Use $activeBpm BPM',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraPpgBody() {
    if (_cameraUnavailable) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: Styles.cardDecoration(radius: Radii.field),
        child: Column(
          children: [
            const Icon(
              Icons.videocam_off_outlined,
              color: Styles.textSecondary,
              size: 36,
            ),
            const SizedBox(height: 10),
            const Text(
              'Camera unavailable on this device. Use Tap-to-Measure instead.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Styles.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => setState(() => _useCameraMode = false),
              child: const Text(
                'Switch to Tap Pulse',
                style: TextStyle(
                  color: Styles.primaryLight,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final bpm = _ppgReading.bpm;
    final zone = bpm != null ? HeartRateEngine.zoneForBpm(bpm) : null;
    final controller = _cameraController;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: Styles.cardDecoration(radius: Radii.field),
      child: Column(
        children: [
          if (controller != null && controller.value.isInitialized)
            ClipOval(
              child: SizedBox(
                width: 72,
                height: 72,
                child: CameraPreview(controller),
              ),
            )
          else
            const CircleAvatar(
              radius: 32,
              backgroundColor: Styles.surfaceHighlight,
              child: Icon(
                Icons.fingerprint_rounded,
                color: Styles.primaryLight,
                size: 32,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            bpm != null ? '$bpm BPM' : '-- BPM',
            style: TextStyle(
              color: zone?.color ?? Styles.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _ppgReading.statusMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Styles.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _ppgReading.progress,
              minHeight: 7,
              backgroundColor: Styles.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(
                zone?.color ?? Styles.primaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTapPulseBody() {
    final zone = _tapBpm != null ? HeartRateEngine.zoneForBpm(_tapBpm!) : null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: Styles.cardDecoration(radius: Radii.field),
      child: Column(
        children: [
          Text(
            _tapBpm != null ? '$_tapBpm BPM' : '-- BPM',
            key: const Key('tap_pulse_bpm_readout'),
            style: TextStyle(
              color: zone?.color ?? Styles.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _tapBpm != null
                ? '${_tapCalculator.beatCount} beats · ${zone!.label}'
                : 'Feel your wrist/neck pulse and tap below (${_tapCalculator.beatCount}/3+ beats)',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Styles.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          Material(
            color: Styles.danger.withValues(alpha: 0.16),
            shape: const CircleBorder(
              side: BorderSide(color: Styles.danger, width: 2),
            ),
            child: InkWell(
              key: const Key('tap_pulse_button'),
              customBorder: const CircleBorder(),
              onTap: _recordTapBeat,
              child: const SizedBox(
                width: 96,
                height: 96,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.favorite_rounded,
                      color: Styles.danger,
                      size: 32,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'TAP',
                      style: TextStyle(
                        color: Styles.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _resetTap,
            child: const Text(
              'Reset',
              style: TextStyle(color: Styles.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.chip),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected
              ? Styles.primary.withValues(alpha: 0.22)
              : Styles.surfaceElevated,
          borderRadius: BorderRadius.circular(Radii.chip),
          border: Border.all(
            color: selected ? Styles.primaryLight : Styles.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Styles.primaryLight : Styles.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Styles.textPrimary : Styles.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
