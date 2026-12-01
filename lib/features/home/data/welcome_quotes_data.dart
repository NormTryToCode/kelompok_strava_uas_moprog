import 'dart:math';

const quotes = [
  'Are You Sonic?',
  'Need For Speed',
  'I Am Fast',
  'I am kid flash',
  'I Am Speed',
  'Gotta Go Fast',
  'Run, Barry, Run!',
  'Catch Me If You Can',
  'Usain Bolt Who?',
  'Breaking Sound Barriers',
  'Leaving Dust Behind',
  'No Brakes Allowed',
  'Built For Speed',
  'Road Runner Energy',
  'Quicksilver Mode',
  'Too Fast To Track',
  'Pace Like A Rocket',
  'Chasing New Records',
  'Unstoppable Momentum',
  'Outrunning Gravity',
];

String getRandomQuote() {
  var random = Random();
  int quoteLen = quotes.length;
  int randomNumber = random.nextInt(quoteLen);
  return quotes[randomNumber];
}
