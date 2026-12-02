import 'dart:math';

import 'package:flutter/material.dart';

final List<Map<String, dynamic>> sports = [
  {'name': 'Running', 'icon': Icons.directions_run},
  {'name': 'Cycling', 'icon': Icons.directions_bike},
  {'name': 'Swimming', 'icon': Icons.pool},
  {'name': 'Hiking', 'icon': Icons.hiking},
  {'name': 'Gym', 'icon': Icons.fitness_center},
  {'name': 'Skiing', 'icon': Icons.downhill_skiing},
  {'name': 'Canoeing', 'icon': Icons.kayaking},
  {'name': 'CrossFit', 'icon': Icons.fitness_center},
  {'name': 'E-Biking', 'icon': Icons.electric_bike},
  {'name': 'Elliptical', 'icon': Icons.pedal_bike},
  {'name': 'Football (Soccer)', 'icon': Icons.sports_soccer},
  {'name': 'Golf', 'icon': Icons.golf_course},
  {'name': 'Football', 'icon': Icons.sports_football},
  {'name': 'Ice Skating', 'icon': Icons.ac_unit},
];

Map<String, dynamic> getRandomSport() {
  final random = Random();
  return sports[random.nextInt(sports.length)];
}
