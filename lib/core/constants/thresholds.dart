// lib/core/constants/thresholds.dart
//
// Thresholds matching the Arduino relay logic:
//   Fan ON when T >= 23°C   →  HIGH temp alarm
//   Bulb ON when T <= 21°C  →  LOW temp alarm
//   LDR == 1                →  Intrusion / door opened
//   ECG == 512              →  Leads off / sensor disconnected
//   Humidity outside 40-70% →  Environment alert

class Thresholds {
  // Temperature °C (matches Arduino: fan at 23, bulb at 21)
  static double tempHighAlarm = 30.0; // >= this → HIGH temp alarm
  static double tempLowAlarm = 20.0; // <= this → LOW temp alarm

  // Humidity %
  static double humMin = 20.0;
  static double humMax = 90.0;

  // ECG flatline (Arduino sends 512 when leads-off detected)
  static double ecgFlatline = 512.0;

  // LDR intrusion (Arduino sends L1 when light change detected)
  static double ldrIntrusion = 1.0;

  // Heart Rate BPM (kept for future pulse-ox integration)
  static double hrMin = 20.0;
  static double hrMax = 200.0;

  // Bilirubin mg/dL (kept for future use)
  static double bilMax = 12.0;
  static double bilCritical = 15.0;

  // --- Legacy fields kept for Settings screen backward-compat ---
  static double tempMin = 20.0;
  static double tempMax = 30.0;
  static double hrCriticalMin = 80.0;
  static double hrCriticalMax = 180.0;
}
