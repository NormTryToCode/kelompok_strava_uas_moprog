import 'dart:math';

final List<double> distance = [
  1.0,
  2.5,
  5.0,
  10.0,
];


double getTodayDistance() {
  double currentDistance = getRandomDistance();
  return currentDistance;
}

double getRandomDistance() {
  final random = Random();
  int randomIndex = random.nextInt(distance.length);
  return distance[randomIndex];
}


