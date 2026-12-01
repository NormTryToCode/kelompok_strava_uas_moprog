import 'dart:math';

const recordMotivationTitles = [
  'Time to run!',
  'Chase your dreams.',
  'Keep moving forward.',
  'Own every step.',
  'Push your limits.',
  'Run with purpose.',
  'Make miles count.',
  'Stay strong today.',
  'Beat your yesterday.',
  'Never stop running.',
];

String getRandomRecordMotivation() {
  var random = Random();
  int titleLen = recordMotivationTitles.length;
  int randomNumber = random.nextInt(titleLen);
  return recordMotivationTitles[randomNumber];
}
