// lib/services/threshold_service.dart
import '../core/constants/thresholds.dart';
import '../core/models/alarm_event.dart';
import '../core/models/sensor_data.dart';

/// Checks sensor data against Arduino-matching thresholds.
///
/// Alarm rules (matching Arduino hardware logic):
///   T >= 23°C  → HIGH temperature warning  (Arduino turns fan ON)
///   T <= 21°C  → LOW temperature warning   (Arduino turns bulb ON)
///   H > 70%    → Humidity too HIGH
///   H < 40%    → Humidity too LOW
///   L == 1     → Intrusion / door opened
///   E == 512   → ECG leads off / sensor disconnected
class ThresholdService {
  /// Returns list of active alarms for a given sensor reading.
  List<AlarmEvent> checkAll(SensorData data) {
    final alarms = <AlarmEvent>[];

    // --- Temperature (matches Arduino: fan ON at 23, bulb ON at 21) ---
    if (data.temperature >= Thresholds.tempHighAlarm && data.temperature > 0) {
      alarms.add(AlarmEvent(
        parameter: AlarmParameter.temperature,
        severity: AlarmSeverity.warning,
        message:
            '⚠️ Warning: Temperature rose to ${data.temperature.toStringAsFixed(1)}°C',
      ));
    } else if (data.temperature <= Thresholds.tempLowAlarm &&
        data.temperature > 0) {
      alarms.add(AlarmEvent(
        parameter: AlarmParameter.temperature,
        severity: AlarmSeverity.warning,
        message:
            '⚠️ Warning: Temperature dropped to ${data.temperature.toStringAsFixed(1)}°C',
      ));
    }

    // --- Humidity ---
    if (data.humidity > Thresholds.humMax && data.humidity > 0) {
      alarms.add(AlarmEvent(
        parameter: AlarmParameter.humidity,
        severity: AlarmSeverity.warning,
        message:
            '⚠️ Warning: Humidity too high at ${data.humidity.toStringAsFixed(1)}%',
      ));
    } else if (data.humidity < Thresholds.humMin && data.humidity > 0) {
      alarms.add(AlarmEvent(
        parameter: AlarmParameter.humidity,
        severity: AlarmSeverity.warning,
        message:
            '⚠️ Warning: Humidity too low at ${data.humidity.toStringAsFixed(1)}%',
      ));
    }

    // --- Ultrasound Door Open (U1) ---
    if (data.doorOpen) {
      alarms.add(AlarmEvent(
        parameter:
            AlarmParameter.ldr, // Reusing LDR param for door or create new
        severity: AlarmSeverity.critical,
        message: '🚨 Alert: Door opened! Incubator unsecured.',
      ));
    }

    // --- Bilirubin / Jaundice Detection ---
    if (data.bilirubin > 0) {
      if (data.bilirubin > Thresholds.bilCritical) {
        alarms.add(AlarmEvent(
          parameter: AlarmParameter.bilirubin,
          severity: AlarmSeverity.critical,
          message:
              '🚨 Danger: Bilirubin critically high at ${data.bilirubin.toStringAsFixed(1)} mg/dL',
        ));
      } else if (data.bilirubin > Thresholds.bilMax) {
        alarms.add(AlarmEvent(
          parameter: AlarmParameter.bilirubin,
          severity: AlarmSeverity.warning,
          message:
              '⚠️ Warning: Bilirubin elevated at ${data.bilirubin.toStringAsFixed(1)} mg/dL',
        ));
      } else {
        // L1 is sent for Jaundice now
        alarms.add(AlarmEvent(
          parameter: AlarmParameter.bilirubin,
          severity: AlarmSeverity.warning,
          message: '⚠️ Notice: Jaundice detected, blue light treatment active.',
        ));
      }
    }

    // --- ECG Leads-Off (Arduino sends E512 when leads are disconnected) ---
    if (data.ecgValue == Thresholds.ecgFlatline) {
      alarms.add(AlarmEvent(
        parameter: AlarmParameter.ecg,
        severity: AlarmSeverity.warning,
        message: '⚠️ Warning: ECG sensor disconnected (flatline detected).',
      ));
    }

    // --- Heart Rate (kept for future pulse-ox sensor) ---
    if (data.heartRate > 0) {
      if (data.heartRate < Thresholds.hrMin) {
        alarms.add(AlarmEvent(
          parameter: AlarmParameter.heartRate,
          severity: AlarmSeverity.warning,
          message:
              '⚠️ Warning: Heart rate low at ${data.heartRate.toStringAsFixed(0)} BPM',
        ));
      } else if (data.heartRate > Thresholds.hrMax) {
        alarms.add(AlarmEvent(
          parameter: AlarmParameter.heartRate,
          severity: AlarmSeverity.critical,
          message:
              '🚨 Critical: Heart rate high at ${data.heartRate.toStringAsFixed(0)} BPM',
        ));
      }
    }

    // TEMPORARILY DISABLED: All alarms and notifications are currently turned off.
    // Return an empty list instead of the populated `alarms` array.
    return [];
    // return alarms; // (Uncomment to re-enable alarms)
  }
}
