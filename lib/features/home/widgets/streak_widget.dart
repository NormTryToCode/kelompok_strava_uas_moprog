import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

class StreakWidget extends StatefulWidget {
  const StreakWidget({super.key});

  @override
  State<StreakWidget> createState() => _StreakWidgetState();
}

class _StreakWidgetState extends State<StreakWidget> {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 200,
            decoration: Styles.cardDecoration(
              withGlow: true,
              borderColor: Styles.borderStrong,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 200,
            decoration: Styles.cardDecoration(
              withGlow: true,
              borderColor: Styles.borderStrong,
            ),
          ),
        ),
      ],
    );
  }
}

