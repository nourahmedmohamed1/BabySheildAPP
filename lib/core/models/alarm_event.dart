// lib/core/models/alarm_event.dart
enum AlarmSeverity { warning, critical }

enum AlarmParameter {
  temperature,
  humidity,
  heartRate,
  bilirubin,
  ldr,       // Intrusion / door opened
  ecg,       // Leads-off / sensor disconnected
}

class AlarmEvent {
  final AlarmParameter parameter;
  final AlarmSeverity severity;
  final String message;
  final DateTime timestamp;

  AlarmEvent({
    required this.parameter,
    required this.severity,
    required this.message,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  String get parameterLabel {
    switch (parameter) {
      case AlarmParameter.temperature:
        return 'Temperature';
      case AlarmParameter.humidity:
        return 'Humidity';
      case AlarmParameter.heartRate:
        return 'Heart Rate';
      case AlarmParameter.bilirubin:
        return 'Bilirubin';
      case AlarmParameter.ldr:
        return 'Intrusion';
      case AlarmParameter.ecg:
        return 'ECG Sensor';
    }
  }

  bool get isCritical => severity == AlarmSeverity.critical;

  /// Unique notification ID for this alarm type (prevents spam)
  int get notificationId {
    switch (parameter) {
      case AlarmParameter.temperature:
        return 100;
      case AlarmParameter.humidity:
        return 101;
      case AlarmParameter.heartRate:
        return 102;
      case AlarmParameter.bilirubin:
        return 103;
      case AlarmParameter.ldr:
        return 104;
      case AlarmParameter.ecg:
        return 105;
    }
  }
}
