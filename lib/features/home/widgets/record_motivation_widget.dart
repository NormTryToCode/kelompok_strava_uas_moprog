import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';

class RecordMotivationWidget extends StatelessWidget {
  const RecordMotivationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 350,
        height: 300,
        decoration: Styles.cardDecoration(
          withGlow: true,
          borderColor: Styles.borderStrong,
        ),
        child: 
          Column(
            children: [
              Text("No gym equiment? No problem", 
                style: TextStyle(
                  fontSize: 28, 
                  fontWeight: FontWeight.bold,)),
            ],
          )
        ),
      );
  }
}
