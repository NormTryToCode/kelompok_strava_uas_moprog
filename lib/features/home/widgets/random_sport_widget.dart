import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/features/home/data/gamble_activity_data.dart';

class RandomSportWidget extends StatefulWidget {
  const RandomSportWidget({super.key});

  @override
  State<RandomSportWidget> createState() => _RandomSportWidgetState();
}

class _RandomSportWidgetState extends State<RandomSportWidget> {
  @override
  Widget build(BuildContext context) {
    return Row(
        children: [
          Text(getRandomSport()),
        ],
      );
  }
}
