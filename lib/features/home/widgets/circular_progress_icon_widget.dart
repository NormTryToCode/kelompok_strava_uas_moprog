import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

class CircularProgressIconWidget extends StatelessWidget {
  final double progress;
  final IconData icon;
  final double size;
  final double strokeWidth;
  

  const CircularProgressIconWidget({
    super.key,
    required this.progress,
    required this.icon,
    this.size = 100,
    this.strokeWidth = 9,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: strokeWidth,
              backgroundColor: Styles.border,
              valueColor: const AlwaysStoppedAnimation(
                Styles.primaryLight,
              ),
              strokeCap: StrokeCap.round,
            ),
          ),
          Icon(
            icon,
            size: size * 0.60,
            color: getStatusColor(progress),
          ),
        ],
      ),
    );
  }
}

Color getStatusColor(double progress) {
  if (progress < 0.1) {
    return Colors.grey;
  } else if (progress < 0.3) {
    return Colors.red;
  } else if (progress < 0.5) {
    return Colors.deepOrange;
  } else if (progress < 0.7) {
    return Colors.orange;
  } else if (progress < 0.9) {
    return Colors.yellow;
  } else if (progress < 1.0) {
    return Colors.white;
  } else {
    return Colors.blue;
  }
}
