import 'dart:math';

const recordMotivationTitles = [
  'Time to run!',
  'Every run makes you stronger.',
  'Your journey starts with one step.',
  'Run today, feel stronger tomorrow.',
  'Find your pace and keep going.',
  'One more run, one step closer.',
  'The best time to run is now.',
  'Leave your limits behind.',
  'Small steps lead to big progress.',
  'Make every mile count.',
];

String getRandomRecordMotivation() {
  var random = Random();
  int titleLen = recordMotivationTitles.length;
  int randomNumber = random.nextInt(titleLen);
  return recordMotivationTitles[randomNumber];
}
