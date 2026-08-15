void readTemp() {
  float h = dht.readHumidity();
  float t = dht.readTemperature(); // Celsius

  // Check if any reads failed
  if (isnan(h) || isnan(t)) {
    Serial.println(F("Failed to read from DHT sensor!"));
    return;
  }
  Serial.print("T");
  Serial.println(t,1);
  lcd.setCursor(0,0);
  lcd.print("Temp: ");
  lcd.print(t,1);
  lcd.print(" ");
  lcd.print((char)223);
  lcd.print("C");
  lcd.print("           ");


  Serial.print("H");
  Serial.println(h,0); 
   
  lcd.setCursor(0,1);
  lcd.print("Hum: ");
  lcd.print((int)h);
  lcd.print("%");
  
                     
  // Fan Control Logic (Threshold set to 15C based on your snippet)
  if (t >= 27) {
    digitalWrite(fan, HIGH);
    digitalWrite(bulb,LOW);
  } else if(t<=23){
    digitalWrite(bulb, HIGH);
    digitalWrite(fan,LOW);
  }
  else{
    digitalWrite(fan,LOW);
    digitalWrite(bulb,LOW);
  }


}