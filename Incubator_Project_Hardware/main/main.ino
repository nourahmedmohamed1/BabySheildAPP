#include "mp3tf16p.h"
#define sound A3
MP3Player mp3(10,11);


float sound_level=0;
unsigned long counter=0;
bool speaker_on=false;
int threshold=450;
int volume=25;
unsigned long time4=0;

void setup(){
   mp3.initialize();

Serial.begin(115200);

pinMode(sound,INPUT);
delay(5000);

}
void loop(){
if (millis()-time4>=100){
  time4=millis();
  sound_sensor();
}
}



