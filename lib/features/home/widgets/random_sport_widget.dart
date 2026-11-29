import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/home/data/gamble_activity_data.dart';

class RandomSportWidget extends StatefulWidget {
  const RandomSportWidget({super.key});

  @override
  State<RandomSportWidget> createState() => _RandomSportWidgetState();
}

class _RandomSportWidgetState extends State<RandomSportWidget> {
  @override
  Widget build(BuildContext context) {
    return Center(child : Container(
      width: 300,
      height: 200,
      decoration: Styles.cardDecoration(
        withGlow: true,
        borderColor: Styles.borderStrong,
      ),
      child: Center(
        child: Column( 
          mainAxisSize: MainAxisSize.min,
          children:[
            Text("Get a Random Sport", 
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 18),

            Text(getRandomSport())
            ]
          )
        ),
      )
    );
  }
}
