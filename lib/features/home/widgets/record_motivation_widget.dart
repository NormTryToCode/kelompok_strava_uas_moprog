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
          Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 5,
            children: [
              Image.asset('asset/images/running_man.webp'),
              Text("Time to run today!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),),
            ],
          ),
        )
      )
    );
  }
}

