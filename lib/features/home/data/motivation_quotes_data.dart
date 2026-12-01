import 'dart:math';

const recordMotivationTitles = [
  'Time to run!',
  'Chase your dreams.',
  'Keep moving.',
  'Every step.',
  'Push your limits.',
  'Make miles count.',
  'Stay strong today.',
  'Never stop running.',
];

String getRandomRecordMotivation() {
  var random = Random();
  int titleLen = recordMotivationTitles.length;
  int randomNumber = random.nextInt(titleLen);
  return recordMotivationTitles[randomNumber];
}
