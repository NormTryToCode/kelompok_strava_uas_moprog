import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Future<String?> encodeClubImage(
  XFile file, {
  int maxBytes = 350 * 1024,
}) async {
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty || bytes.length > maxBytes) return null;
  return 'data:image/jpeg;base64,${base64Encode(bytes)}';
}

class ClubImage extends StatelessWidget {
  final String? path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  const ClubImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback = const SizedBox.shrink(),
  });

  static final Map<String, Uint8List> _decodedCache = <String, Uint8List>{};

  static Uint8List? _decodeBase64(String dataUri) {
    final cached = _decodedCache[dataUri];
    if (cached != null) return cached;

    final commaIndex = dataUri.indexOf(',');
    if (commaIndex < 0 || commaIndex + 1 >= dataUri.length) return null;

    try {
      final bytes = base64Decode(dataUri.substring(commaIndex + 1));
      if (_decodedCache.length >= 60) {
        _decodedCache.remove(_decodedCache.keys.first);
      }
      _decodedCache[dataUri] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final raw = path?.trim();
    if (raw == null || raw.isEmpty) return fallback;

    if (raw.startsWith('data:image/')) {
      final bytes = _decodeBase64(raw);
      if (bytes == null) return fallback;
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return Image.network(
        raw,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return Image.file(
      File(raw),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}