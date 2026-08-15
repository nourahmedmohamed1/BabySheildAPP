void ECG() {
    int ecgread = analogRead(ECGPIN);
    Serial.print("E");
    Serial.println(ecgread);

    // ── Update Rolling Min/Max ──
    if (ecgread < sigMin) sigMin = ecgread;
    if (ecgread > sigMax) sigMax = ecgread;

    // Threshold = 60% of the way from min to max
    // sits above baseline, below R-peak
    threshold = sigMin + (int)((sigMax - sigMin) * 0.6);

    // ── R-Peak Detection (only after calibration period) ──
    unsigned long now   = millis();
    bool above = (ecgread > threshold);

    if (now > CALIBRATION_MS) {         // wait for signal to stabilize
      if (above && !lastAbove) {
        long interval = now - lastBeatTime;
        if (interval > REFRACTORY_MS) {
          bpm          = 60000 / interval;
          lastBeatTime = now;
        }
      }
    }
    lastAbove = above;
  

  // ── Non-Blocking 7-Second BPM Print ──
  if (millis() - lastPrintTime >= PRINT_INTERVAL) {
    Serial.print("BPM");
    Serial.println(bpm);
    lcd.setCursor(9,1);
    lcd.print("BPM:");
    lcd.print(bpm);
    lcd.print("  ");
    lastPrintTime = millis();
  }
}
