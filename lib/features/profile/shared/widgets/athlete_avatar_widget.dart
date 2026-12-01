import 'dart:io';

import 'package:flutter/material.dart';

import 'custom_image_network.dart';

class AthleteAvatarWidget extends StatelessWidget {
  final String avatarPath;
  final double size;

  const AthleteAvatarWidget({
    super.key,
    required this.avatarPath,
    this.size = 68.0,
  });

  static const String _defaultAvatarUrl =
      'https://cdn-icons-png.flaticon.com/512/4140/4140048.png';

  bool get _isNetworkUrl {
    final trimmed = avatarPath.trim().toLowerCase();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  @override
  Widget build(BuildContext context) {
    final String trimmed = avatarPath.trim();
    final bool isRemote = _isNetworkUrl;
    final bool hasLocalFile =
        !isRemote && trimmed.isNotEmpty && File(trimmed).existsSync();

    final fallback = CustomImageNetwork(
      imageUrl: isRemote ? trimmed : _defaultAvatarUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
    );

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: hasLocalFile
            ? Image.file(
                File(trimmed),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}
