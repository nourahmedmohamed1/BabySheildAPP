void readLDR() {
  int currentValue = 0;

  // Take 10 readings and average them for stability
  for (int i = 0; i < 10; i++) {
    currentValue += analogRead(LDRPIN);
  }
  currentValue /= 10;

  int diff = currentValue - baseline;

  if (diff >= 35 && diff <= 75) {
    hasJaundice = true;
    Serial.print("L");
    Serial.println(1);
  } 
  
  // Update baseline for the next reading
  baseline = currentValue;

  }
  
void wait_then_treat_baby () {
    if (!waiting){
      time5=millis();
      waiting=true;
    }else{
      if (millis()-time5>=WAITING_SECS*1000) treat_baby();
    }
  }


void treat_baby(){
  if (light>=DEACREASING_LIGHT_RATE){
    if (millis()-time4>=DECREASING_LIGHT_TIME){
    time4=millis();
    light-=DEACREASING_LIGHT_RATE;
    analogWrite(yellow_led,light);}
    digitalWrite(Blue_LEDS,HIGH);
  }
  else if(light<DEACREASING_LIGHT_RATE) {

  if(!waiting_before_closing_blue){
    time7=millis();
    waiting_before_closing_blue=true;
  }
  else {
    if(millis()-time7>=2000){
      digitalWrite(Blue_LEDS, LOW);
      Serial.print("L");
      Serial.println(0);
       hasJaundice=false;
    }

  }
  }
  }