void UltraSound() {
  // put your main code here, to run repeatedly:
  digitalWrite(TRIG,LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG,HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG,LOW);

  dist = pulseIn(ECHO,HIGH,TIMEOUT);
  dist = dist/58;


  if(dist >= 10){
    Serial.print("U");
    Serial.println(1);
  }
  else{
    Serial.print("U");
    Serial.println(0);
  }


}