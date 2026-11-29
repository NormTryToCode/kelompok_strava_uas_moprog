import 'dart:math';
import 'package:flutter/material.dart';

final List<Map<String, dynamic>> sports = [
    {'name': 'Running', 'icon': Icons.directions_run},
    {'name': 'Cycling', 'icon': Icons.directions_bike},
    {'name': 'Swimming', 'icon': Icons.pool},
    {'name': 'Hiking', 'icon': Icons.hiking},
    {'name': 'Gym', 'icon': Icons.fitness_center},
];

Map<String, dynamic> getRandomSport(){
  var random = Random();
  int sportLen = sports.length;
  int randomNumber = random.nextInt(sportLen);
  return sports[randomNumber];

}


