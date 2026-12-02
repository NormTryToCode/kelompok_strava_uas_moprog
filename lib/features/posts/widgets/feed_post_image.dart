import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

const int _maxBase64Bytes = 450 * 1024;
const String _base64Prefix = 'data:image/jpeg;base64,';

Future<String> encodeFeedPhoto(XFile file) async {
  try {
    final bytes = await file.readAsBytes();
    if (bytes.isNotEmpty && bytes.length <= _maxBase64Bytes) {
      return '$_base64Prefix${base64Encode(bytes)}';
    }
  } catch (_) {}
  return file.path;
}

class FeedPostImage extends StatelessWidget {
  final String imageSource;
  final double height;
  final Widget? fallback;

  const FeedPostImage({
    super.key,
    required this.imageSource,
    this.height = 190,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final empty = fallback ?? const SizedBox.shrink();
    final src = imageSource.trim();
    if (src.isEmpty) return empty;

    if (src.startsWith('data:image/') && src.contains(',')) {
      try {
        final raw = src.substring(src.indexOf(',') + 1);
        final bytes = base64Decode(raw);
        return Image.memory(
          bytes,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => empty,
        );
      } catch (_) {
        return empty;
      }
    }

    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => empty,
      );
    }

    if (!File(src).existsSync()) return empty;
    return Image.file(
      File(src),
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => empty,
    );
  }
}
