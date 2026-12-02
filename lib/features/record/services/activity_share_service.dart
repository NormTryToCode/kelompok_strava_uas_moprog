import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Metadata for an installed Android app capable of receiving shared template PNGs.
class ActivityShareTarget {
  final String label;
  final String packageName;
  final String activityName;
  final Uint8List iconBytes;

  const ActivityShareTarget({
    required this.label,
    required this.packageName,
    required this.activityName,
    required this.iconBytes,
  });
}

/// Captures, copies, saves, and shares rendered [ActivityShareTemplateCard] PNGs.
class ActivityShareService {
  static const MethodChannel _channel = MethodChannel(
    'kelompok_strava_uas_moprog/activity_share',
  );

  Future<List<ActivityShareTarget>> getInstalledImageTargets() async {
    try {
      final raw = await _channel.invokeListMethod<dynamic>(
        'getImageShareTargets',
      );
      if (raw == null) return const [];

      return [
        for (final item in raw)
          if (item is Map)
            ActivityShareTarget(
              label: item['label'] as String? ?? '',
              packageName: item['packageName'] as String? ?? '',
              activityName: item['activityName'] as String? ?? '',
              iconBytes: item['icon'] as Uint8List? ?? Uint8List(0),
            ),
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  Future<Uint8List?> captureTemplatePng(
    GlobalKey repaintKey, {
    double pixelRatio = 3.0,
  }) async {
    try {
      final renderObject = repaintKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) return null;
      final image = await renderObject.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<String> writeTemplateToCache({
    required Uint8List pngBytes,
    required String activityId,
    required String variantSlug,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final folder = Directory(
      '${tempDir.path}${Platform.pathSeparator}activity_shares',
    );
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }

    final safeId = activityId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(
      '${folder.path}${Platform.pathSeparator}activity_${safeId}_$variantSlug.png',
    );
    await file.writeAsBytes(pngBytes, flush: true);
    return file.path;
  }

  Future<bool> copyTemplateImageToClipboard({
    required Uint8List pngBytes,
    required String activityId,
    required String variantSlug,
  }) async {
    try {
      final filePath = await writeTemplateToCache(
        pngBytes: pngBytes,
        activityId: activityId,
        variantSlug: variantSlug,
      );
      final ok = await _channel.invokeMethod<bool>('copyImageToClipboard', {
        'imagePath': filePath,
      });
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<String?> saveTemplateToGallery({
    required Uint8List pngBytes,
    required String activityId,
    required String variantSlug,
  }) async {
    final filePath = await writeTemplateToCache(
      pngBytes: pngBytes,
      activityId: activityId,
      variantSlug: variantSlug,
    );
    final fileName = 'stride_${activityId}_$variantSlug.png';

    try {
      final savedUri = await _channel.invokeMethod<String>(
        'saveImageToGallery',
        {
          'imagePath': filePath,
          'fileName': fileName,
        },
      );
      if (savedUri != null && savedUri.isNotEmpty) {
        return savedUri;
      }
    } on PlatformException {
      // Fallback below writes to app documents directory.
    } on MissingPluginException {
      // Fallback below writes to app documents directory.
    }

    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final dest = File('${docsDir.path}${Platform.pathSeparator}$fileName');
      await dest.writeAsBytes(pngBytes, flush: true);
      return dest.path;
    } catch (_) {
      return null;
    }
  }

  Future<bool> shareTemplateImage({
    required Uint8List pngBytes,
    required String activityId,
    required String variantSlug,
    required String caption,
    required String subject,
    String? androidPackageName,
    String? androidActivityName,
  }) async {
    final filePath = await writeTemplateToCache(
      pngBytes: pngBytes,
      activityId: activityId,
      variantSlug: variantSlug,
    );

    if (androidPackageName != null && Platform.isAndroid) {
      try {
        final directOk = await _channel.invokeMethod<bool>(
          'shareImageToPackage',
          {
            'imagePath': filePath,
            'text': caption,
            'packageName': androidPackageName,
            'activityName': androidActivityName,
          },
        );
        if (directOk == true) return true;
      } on PlatformException {
        // Fall through to SharePlus system chooser.
      } on MissingPluginException {
        // Fall through to SharePlus system chooser.
      }
    }

    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath, mimeType: 'image/png')],
          text: caption.isEmpty ? null : caption,
          subject: subject,
        ),
      );
      return result.status != ShareResultStatus.unavailable;
    } catch (_) {
      return false;
    }
  }
}
