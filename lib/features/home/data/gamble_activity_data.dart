import 'dart:math';

const sport = ['Runnning', 'Walking', 'Cycling', 'Swimming'];

String getRandomSport(){
  var random = Random();
  int sportLen = sport.length;
  int randomNumber = random.nextInt(sportLen);
  return sport[randomNumber];

}


