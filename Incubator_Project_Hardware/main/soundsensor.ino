void sound_sensor(){
 float read=0;
  for (int i=0;i<10;i++){
//     delayMicroseconds(10);
read+=analogRead(sound);
  }
  read/=10.0;
Serial.println(read);
sound_level+=read;
counter++;
if (counter%10==0){
  sound_level/=10.0;
  check();
  sound_level=0;
}

}

void check(){
if (sound_level>threshold && !speaker_on){
  mp3.playTrackNumber(1, volume);
  speaker_on=false;
}
}

