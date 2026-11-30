import 'dart:math';

const motivationTitles = [
  'Time to run today!',
  'It\'s now or never!',
  'One day, or day one.',
  'Lace up and go!',
  'Make today count!',
  'No excuses, just miles.',
  'Beat yesterday\'s best.',
  'The road is calling.',
  'Keep the streak alive!',
  'Start strong, finish stronger.',
  'Ready to hit the track?',
  'Chase your next milestone.',
  'Your pace, your race.',
  'Push past your limits.',
  'Turn sweat into progress.',
  'Every step counts today.',
  'Outrun your excuses.',
  'Own the distance today.',
];

String getRandomMotivationTitle() {
  var random = Random();
  int titleLen = motivationTitles.length;
  int randomNumber = random.nextInt(titleLen);
  return motivationTitles[randomNumber];
}
