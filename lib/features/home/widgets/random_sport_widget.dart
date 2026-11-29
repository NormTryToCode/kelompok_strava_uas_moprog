import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/home/data/daily_challenge_target_data.dart';
import 'package:kelompok_strava_uas_moprog/features/home/data/gamble_activity_data.dart';

class RandomSportWidget extends StatefulWidget {
  const RandomSportWidget({super.key});

  @override
  State<RandomSportWidget> createState() => _RandomSportWidgetState();
}

class _RandomSportWidgetState extends State<RandomSportWidget> {

  late Map<String, dynamic> currentSport;

  @override
  void initState() {
    super.initState();
    currentSport = getRandomSport(); // Pick random sport on load
  }

  @override
  Widget build(BuildContext context) {
    return Center(child : Container(
      width: 300,
      height: 300,
      decoration: Styles.cardDecoration(
        withGlow: true,
        borderColor: Styles.borderStrong,
      ),
      child: Center(
        child: Column( 
          mainAxisSize: MainAxisSize.min,
          children:[
            Text("Get a Random Sport to do today", 
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 18),
            Icon(
              currentSport['icon'], 
              size: 64,             
              color: Styles.primary,  
            ),
            SizedBox(height: 2,),
            Text(currentSport['name']),
            SizedBox(height: 4,),
            ElevatedButton(onPressed: (){
                setState(() {
                  currentSport = getRandomSport();
                });
              }, 
              style: ElevatedButton.styleFrom(
                  backgroundColor: Styles.canvas,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),                   
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              child: Text("Choose For Me", 
                  style: TextStyle(fontWeight: FontWeight.bold)))
            ]
          )
        ),
      )
    );
  }
}
