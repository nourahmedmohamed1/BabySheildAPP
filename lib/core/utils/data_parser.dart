// lib/core/utils/data_parser.dart
import '../models/sensor_data.dart';

/// Result of parsing a single line — includes which field was updated
/// so debug tools can show exactly what happened.
class ParseResult {
  final String tag;
  final String rawLine;
  final SensorData data;
  final Map<String, double> parsedFields; // Which fields were updated

  ParseResult({
    required this.tag,
    required this.rawLine,
    required this.data,
    required this.parsedFields,
  });
}

/// Robust parser for Arduino serial data.
///
/// Handles MANY common Arduino output formats:
///   T36.50              → single-char prefix
///   T:36.50             → prefix + colon
///   T=36.50             → prefix + equals
///   T 36.50             → prefix + space
///   Temp:36.50          → keyword + colon
///   Temperature=36.50   → keyword + equals
///   TP:36.50            → 2-char prefix + colon
///   TEMP:36.5,HUM:55.2  → full CSV line with keys
///   36.5,55.2,140,512,0 → positional CSV (no keys)
///
/// Recognized keywords per field:
///   Temperature: T, TP, TEMP, TEMPERATURE
///   Humidity:    H, HM, HUM, HUMIDITY
///   Heart Rate:  R, HR, HEARTRATE, BPM, PULSE, HEART
///   ECG:         E, ECG
///   LDR/Bili:    L, LDR, LIGHT, BIL, BILIRUBIN
///   Lamp:        LAMP
///   Fan:         FAN
class DataParser {
  double _temperature = 0;
  double _humidity = 0;
  double _heartRate = 0;
  double _ecgValue = 512;
  double _ldrValue = 0;
  bool _lampOn = false;
  bool _fanOn = false;

  /// Track whether we've received at least one value per field
  /// to avoid showing stale/zero values.
  final Set<_SensorField> _receivedFields = {};
  bool get hasReceivedTemperature => _receivedFields.contains(_SensorField.temperature);
  bool get hasReceivedHumidity => _receivedFields.contains(_SensorField.humidity);

  /// All lines received (for debug). Caller should limit buffer size.
  final List<String> _rawLog = [];
  List<String> get rawLog => List.unmodifiable(_rawLog);

  /// Parsed-fields log: shows what each line was interpreted as.
  final List<String> _parsedLog = [];
  List<String> get parsedLog => List.unmodifiable(_parsedLog);

  /// Add raw line to debug log (max 300 lines kept)
  void _log(String line) {
    _rawLog.add(line);
    if (_rawLog.length > 300) _rawLog.removeAt(0);
  }

  /// Add parse result to debug log
  void _logParsed(String msg) {
    _parsedLog.add(msg);
    if (_parsedLog.length > 300) _parsedLog.removeAt(0);
  }

  /// Parse a single Arduino line. Returns a ParseResult with tag + updated
  /// snapshot, or null if the line is unparseable.
  ParseResult? parseLine(String raw) {
    final line = raw.trim();
    if (line.isEmpty) return null;

    _log(line);

    // ── Try CSV format first (has commas) ──
    if (line.contains(',')) {
      final csvResult = _parseCsvLine(line);
      if (csvResult != null) return csvResult;
    }

    // ── Try key:value or key=value or key value format ──
    final kvResult = _parseKeyValue(line);
    if (kvResult != null) return kvResult;

    // ── Try single-char prefix format (T36.50) ──
    final prefixResult = _parseSingleCharPrefix(line);
    if (prefixResult != null) return prefixResult;

    _logParsed('❌ UNPARSED: "$line"');
    return null; // Unparseable
  }

  /// Parse single-character or multi-character prefix: T36.50, H55.20, TP22.7
  ParseResult? _parseSingleCharPrefix(String line) {
    if (line.length < 2) return null;

    // Try to find where the numeric part starts
    int numStart = 0;
    for (int i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '.' || ch == '-' || (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57)) {
        numStart = i;
        break;
      }
      // Skip letters and optional separator after prefix
      if (ch == ':' || ch == '=' || ch == ' ') {
        numStart = i + 1;
        break;
      }
    }

    if (numStart == 0 && line[0].codeUnitAt(0) >= 65) {
      // First char is a letter, second might be digit
      numStart = 1;
    }

    if (numStart <= 0 || numStart >= line.length) return null;

    final prefix = line.substring(0, numStart).trim().toUpperCase();
    String valueStr = line.substring(numStart).trim();

    // Remove optional colon/equals at start of value
    if (valueStr.isNotEmpty && (valueStr[0] == ':' || valueStr[0] == '=')) {
      valueStr = valueStr.substring(1).trim();
    }

    final value = double.tryParse(valueStr);
    if (value == null) return null;

    // Try keyword first (handles multi-char like TP, HM, etc.)
    var field = _keywordToField(prefix);
    // Fall back to single-char
    if (field == null && prefix.length == 1) {
      field = _charToField(prefix);
    }
    if (field == null) return null;

    _setField(field, value);
    final fieldName = _fieldName(field);
    _logParsed('✓ $fieldName = $value (prefix: "$prefix")');
    return ParseResult(
      tag: prefix,
      rawLine: line,
      data: _buildSnapshot(),
      parsedFields: {fieldName: value},
    );
  }

  /// Parse key:value, key=value, or key<space>value format
  /// e.g. "Temp:36.50", "HR=142", "Humidity 55.2"
  ParseResult? _parseKeyValue(String line) {
    String? key;
    String? valueStr;

    // Find ONLY colon or equals as separator (not space, to avoid
    // false-positives on e.g. "Temperature Too High")
    final colonIdx = line.indexOf(':');
    final equalsIdx = line.indexOf('=');

    int sepIdx = -1;
    if (colonIdx > 0) sepIdx = colonIdx;
    if (equalsIdx > 0 && (sepIdx == -1 || equalsIdx < sepIdx)) sepIdx = equalsIdx;

    // If no colon/equals, try space — but ONLY if the part before the space
    // looks like a recognized keyword (1-11 chars, all letters).
    if (sepIdx <= 0) {
      final spaceIdx = line.indexOf(' ');
      if (spaceIdx > 0 && spaceIdx <= 11) {
        final candidate = line.substring(0, spaceIdx).trim();
        if (_isAllLetters(candidate) && _keywordToField(candidate.toUpperCase()) != null) {
          sepIdx = spaceIdx;
        }
      }
    }

    if (sepIdx <= 0) return null;

    key = line.substring(0, sepIdx).trim().toUpperCase();
    valueStr = line.substring(sepIdx + 1).trim();

    // Sometimes there's a unit suffix like "°C" or "%"  — strip it
    valueStr = _stripUnit(valueStr);

    final value = double.tryParse(valueStr);
    if (value == null) return null;

    final field = _keywordToField(key);
    if (field == null) return null;

    _setField(field, value);
    final fieldName = _fieldName(field);
    _logParsed('✓ $fieldName = $value (key: "$key")');
    return ParseResult(
      tag: key,
      rawLine: line,
      data: _buildSnapshot(),
      parsedFields: {fieldName: value},
    );
  }

  /// Parse CSV line with or without keys.
  /// With keys:    TEMP:36.5,HUM:55.2,HR:142,ECG:512,BIL:8.5
  /// Without keys: 36.5,55.2,142,512,8.5 (positional: T,H,HR,ECG,LDR)
  ParseResult? _parseCsvLine(String line) {
    final parts = line.split(',');
    if (parts.length < 2) return null;

    bool anyParsed = false;
    final parsedFields = <String, double>{};

    // Determine if this is keyed CSV or positional CSV
    // Keyed CSV has at least one colon or equals sign
    bool hasKeys = parts.any((p) => p.contains(':') || p.contains('='));

    if (hasKeys) {
      // ── Keyed CSV ──
      for (final part in parts) {
        final trimmed = part.trim();
        if (trimmed.isEmpty) continue;

        String? key;
        String? valueStr;

        final colonIdx = trimmed.indexOf(':');
        final equalsIdx = trimmed.indexOf('=');

        if (colonIdx > 0) {
          key = trimmed.substring(0, colonIdx).trim().toUpperCase();
          valueStr = trimmed.substring(colonIdx + 1).trim();
        } else if (equalsIdx > 0) {
          key = trimmed.substring(0, equalsIdx).trim().toUpperCase();
          valueStr = trimmed.substring(equalsIdx + 1).trim();
        } else {
          // No separator — try single-char prefix within CSV: T36.5,H55.2
          if (trimmed.length >= 2) {
            // Find where the number starts
            int numIdx = 0;
            for (int i = 0; i < trimmed.length; i++) {
              final ch = trimmed[i];
              if (ch == '.' || ch == '-' || (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57)) {
                numIdx = i;
                break;
              }
            }
            if (numIdx > 0) {
              key = trimmed.substring(0, numIdx).trim().toUpperCase();
              valueStr = trimmed.substring(numIdx).trim();
            }
          }
          if (key == null) continue;
        }

        valueStr = _stripUnit(valueStr!);
        final value = double.tryParse(valueStr);
        if (value == null) continue;

        var field = _keywordToField(key);
        if (field == null && key!.length == 1) {
          field = _charToField(key);
        }
        if (field != null) {
          _setField(field, value);
          parsedFields[_fieldName(field)] = value;
          anyParsed = true;
        }
      }
    } else {
      // ── Positional CSV (no keys) ──
      // Order: Temperature, Humidity, HeartRate, ECG, LDR/Bilirubin, Lamp, Fan
      final fields = [
        _SensorField.temperature,
        _SensorField.humidity,
        _SensorField.heartRate,
        _SensorField.ecg,
        _SensorField.ldr,
        _SensorField.lamp,
        _SensorField.fan,
      ];

      for (int i = 0; i < parts.length && i < fields.length; i++) {
        final valueStr = _stripUnit(parts[i].trim());
        final value = double.tryParse(valueStr);
        if (value == null) continue;

        _setField(fields[i], value);
        parsedFields[_fieldName(fields[i])] = value;
        anyParsed = true;
      }
    }

    if (!anyParsed) return null;
    _logParsed('✓ CSV: ${parsedFields.entries.map((e) => "${e.key}=${e.value}").join(", ")}');
    return ParseResult(
      tag: 'CSV',
      rawLine: line,
      data: _buildSnapshot(),
      parsedFields: parsedFields,
    );
  }

  /// Map single character to a sensor field
  _SensorField? _charToField(String ch) {
    return switch (ch) {
      'T' => _SensorField.temperature,
      'H' => _SensorField.humidity,
      'R' => _SensorField.heartRate,
      'B' => _SensorField.heartRate,    // BPM
      'E' => _SensorField.ecg,
      'L' => _SensorField.ldr,
      'F' => _SensorField.fan,
      _ => null,
    };
  }

  /// Map keyword string to a sensor field.
  /// Extended to handle many common Arduino variable naming styles.
  _SensorField? _keywordToField(String key) {
    return switch (key) {
      // Temperature — many common abbreviations
      'T' || 'TP' || 'TMP' || 'TEMP' || 'TEMPERATURE' ||
      'BODY' || 'BODYTEMP' || 'BODY_TEMP' ||
      'CELSIUS' || 'CELCIUS' =>
        _SensorField.temperature,
      // Humidity
      'H' || 'HM' || 'HUM' || 'HUMIDITY' || 'RH' ||
      'RELATIVE_HUMIDITY' || 'MOISTURE' =>
        _SensorField.humidity,
      // Heart Rate
      'R' || 'HR' || 'HEARTRATE' || 'HEART_RATE' || 'BPM' ||
      'PULSE' || 'HEART' || 'RATE' || 'HEARTBEAT' =>
        _SensorField.heartRate,
      // ECG
      'E' || 'ECG' || 'EKG' || 'ECGVALUE' || 'ECG_VALUE' =>
        _SensorField.ecg,
      // LDR / Bilirubin
      'L' || 'LDR' || 'LIGHT' || 'BIL' || 'BILIRUBIN' ||
      'JAUNDICE' || 'PHOTOTHERAPY' =>
        _SensorField.ldr,
      // Relay controls
      'LAMP' || 'HEATER' || 'HEAT' => _SensorField.lamp,
      'FAN' || 'COOL' || 'COOLING' => _SensorField.fan,
      _ => null,
    };
  }

  void _setField(_SensorField field, double value) {
    _receivedFields.add(field);
    switch (field) {
      case _SensorField.temperature:
        _temperature = value;
      case _SensorField.humidity:
        _humidity = value;
      case _SensorField.heartRate:
        _heartRate = value;
      case _SensorField.ecg:
        _ecgValue = value;
      case _SensorField.ldr:
        _ldrValue = value;
      case _SensorField.lamp:
        _lampOn = value > 0;
      case _SensorField.fan:
        _fanOn = value > 0;
    }
  }

  String _fieldName(_SensorField field) {
    return switch (field) {
      _SensorField.temperature => 'Temp',
      _SensorField.humidity => 'Hum',
      _SensorField.heartRate => 'HR',
      _SensorField.ecg => 'ECG',
      _SensorField.ldr => 'LDR',
      _SensorField.lamp => 'Lamp',
      _SensorField.fan => 'Fan',
    };
  }

  SensorData _buildSnapshot() {
    return SensorData(
      temperature: _temperature,
      humidity: _humidity,
      heartRate: _heartRate,
      ecgValue: _ecgValue,
      bilirubin: _ldrValue,
      lampOn: _lampOn,
      fanOn: _fanOn,
    );
  }

  /// Reset all accumulated state (e.g. on disconnect).
  void reset() {
    _temperature = 0;
    _humidity = 0;
    _heartRate = 0;
    _ecgValue = 512;
    _ldrValue = 0;
    _lampOn = false;
    _fanOn = false;
    _receivedFields.clear();
  }

  /// Clear the raw debug log.
  void clearLog() {
    _rawLog.clear();
    _parsedLog.clear();
  }

  /// Check if a string contains only letters
  bool _isAllLetters(String s) {
    if (s.isEmpty) return false;
    for (int i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (!((c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 95)) {
        return false; // Not a letter or underscore
      }
    }
    return true;
  }

  /// Strip common unit suffixes from a value string.
  /// E.g. "36.5°C" → "36.5", "55.2%" → "55.2"
  String _stripUnit(String s) {
    // Remove °C, °F, %, BPM, mg/dL, etc.
    return s
        .replaceAll('°C', '')
        .replaceAll('°F', '')
        .replaceAll('°', '')
        .replaceAll('%', '')
        .replaceAll('BPM', '')
        .replaceAll('bpm', '')
        .replaceAll('mg/dL', '')
        .replaceAll('mg/dl', '')
        .trim();
  }

  // ── Legacy CSV parser (kept for backward-compat) ──

  /// Parses a CSV string like:
  /// TEMP:36.5,HUM:55.2,HR:142,ECG:512,BIL:8.5,LAMP:0,FAN:0
  static SensorData? parseCsv(String raw) {
    try {
      final parts = raw.trim().split(',');
      final map = <String, String>{};
      for (final part in parts) {
        final kv = part.split(':');
        if (kv.length == 2) {
          map[kv[0].trim().toUpperCase()] = kv[1].trim();
        }
      }

      return SensorData(
        temperature: double.parse(map['TEMP'] ?? '0'),
        humidity: double.parse(map['HUM'] ?? '0'),
        heartRate: double.parse(map['HR'] ?? '0'),
        ecgValue: double.parse(map['ECG'] ?? '0'),
        bilirubin: double.parse(map['BIL'] ?? '0'),
        lampOn: map['LAMP'] == '1',
        fanOn: map['FAN'] == '1',
      );
    } catch (_) {
      return null;
    }
  }
}

enum _SensorField {
  temperature,
  humidity,
  heartRate,
  ecg,
  ldr,
  lamp,
  fan,
}
