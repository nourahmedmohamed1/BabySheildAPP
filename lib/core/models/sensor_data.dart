// lib/core/models/sensor_data.dart
class SensorData {
  final double temperature;
  final double humidity;
  final double heartRate;
  final double ecgValue;
  final double bilirubin;
  final bool lampOn;
  final bool fanOn;
  final DateTime timestamp;

  SensorData({
    required this.temperature,
    required this.humidity,
    required this.heartRate,
    required this.ecgValue,
    required this.bilirubin,
    this.lampOn = false,
    this.fanOn = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  // Demo / mock data
  factory SensorData.demo() => SensorData(
        temperature: 36.8,
        humidity: 58.0,
        heartRate: 138.0,
        ecgValue: 512.0,
        bilirubin: 7.2,
      );

  Map<String, dynamic> toMap() => {
        'temperature': temperature,
        'humidity': humidity,
        'heart_rate': heartRate,
        'ecg_value': ecgValue,
        'bilirubin': bilirubin,
        'lamp_on': lampOn ? 1 : 0,
        'fan_on': fanOn ? 1 : 0,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory SensorData.fromMap(Map<String, dynamic> map) => SensorData(
        temperature: (map['temperature'] as num).toDouble(),
        humidity: (map['humidity'] as num).toDouble(),
        heartRate: (map['heart_rate'] as num).toDouble(),
        ecgValue: (map['ecg_value'] as num).toDouble(),
        bilirubin: (map['bilirubin'] as num).toDouble(),
        lampOn: map['lamp_on'] == 1,
        fanOn: map['fan_on'] == 1,
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      );
}

