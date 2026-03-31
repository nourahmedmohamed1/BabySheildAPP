// lib/providers/incubator_provider.dart
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart' as fbs;
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/thresholds.dart';
import '../core/models/alarm_event.dart';
import '../core/models/sensor_data.dart';
import '../core/utils/data_parser.dart';
import '../services/bluetooth_service.dart' as ble_svc;
import '../services/classic_bluetooth_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/threshold_service.dart';
import '../services/wifi_service.dart';
import '../core/utils/tone_generator.dart';

enum ConnectionMode { none, classicBluetooth, bluetooth, wifi, demo }

class IncubatorProvider extends ChangeNotifier {
  // --- Services ---
  final ble_svc.BluetoothService _btService = ble_svc.BluetoothService();
  final ClassicBluetoothService _classicBtService = ClassicBluetoothService();
  final ThresholdService _thresholdService = ThresholdService();
  final DatabaseService _dbService = DatabaseService();
  final NotificationService _notifService = NotificationService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final WifiService _wifiService = WifiService();

  // --- Line-by-line parser for Arduino protocol ---
  final DataParser _dataParser = DataParser();

  // --- State ---
  SensorData _latestData = SensorData.demo();
  SensorData get latestData => _latestData;

  // Debug serial log
  List<String> get debugSerialLog => _dataParser.rawLog;
  List<String> get debugParsedLog => _dataParser.parsedLog;
  String _connectionStatus = '';
  String get connectionStatus => _connectionStatus;

  // Raw bytes stream (for debug serial monitor)
  Stream<String> get rawBytesStream => _classicBtService.rawBytesStream;

  List<AlarmEvent> _alarms = [];
  List<AlarmEvent> get alarms => _alarms;
  bool get hasAlarms => _alarms.isNotEmpty;
  bool get hasCritical => _alarms.any((a) => a.isCritical);

  // ─── Spam Control: track which alarm types are currently active ──────────
  // A notification is sent only when a NEW alarm type appears.
  // When an alarm type returns to safe zone, its notification is cancelled.
  Set<AlarmParameter> _previousAlarmParams = {};

  // ECG ring buffer (max 200 samples for the waveform painter)
  final List<double> _ecgBuffer = List.filled(200, 0.0);
  List<double> get ecgBuffer => List.unmodifiable(_ecgBuffer);
  int _ecgHead = 0;

  // ─── UI Throttle (Issue #3: ECG sends 50Hz, don't rebuild UI every 20ms) ──
  Timer? _uiThrottleTimer;
  bool _uiDirty = false; // True when data changed but UI hasn't refreshed yet

  // BT connection
  bool _isConnected = false;
  bool get isConnected => _isConnected;
  String _connectedDeviceName = '';
  String get connectedDeviceName => _connectedDeviceName;
  bool _isScanning = false;
  bool get isScanning => _isScanning;

  // BLE scan results stream
  Stream<List<fbp.ScanResult>> get scanResults => _btService.scanResults;

  // Track last received line for debug
  String _lastParsedLine = '';
  String get lastParsedLine => _lastParsedLine;

  // Classic BT discovered devices
  List<fbs.BluetoothDevice> _classicDevices = [];
  List<fbs.BluetoothDevice> get classicDevices => _classicDevices;
  StreamSubscription? _discoverySubscription;

  // Connection mode
  ConnectionMode _connectionMode = ConnectionMode.none;
  ConnectionMode get connectionMode => _connectionMode;

  // Relay states
  bool _lampOn = false;
  bool _fanOn = false;
  bool get lampOn => _lampOn;
  bool get fanOn => _fanOn;
  bool _autoRelay = true;
  bool get autoRelay => _autoRelay;

  // Dark mode
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  // Sound enabled
  bool _soundEnabled = true;
  bool get soundEnabled => _soundEnabled;

  // Demo mode (no real BT device)
  Timer? _demoTimer;
  bool _demoMode = false;
  bool get demoMode => _demoMode;

  // Test alarm countdown
  Timer? _testAlarmTimer;
  int _testAlarmCountdown = 0;
  int get testAlarmCountdown => _testAlarmCountdown;
  bool get isTestAlarmActive => _testAlarmCountdown > 0;

  StreamSubscription<String>? _dataSubscription;
  final _random = Random();

  // Track whether alarm sound is currently playing
  bool _alarmSoundPlaying = false;
  Timer? _notifCheckTimer;

  IncubatorProvider() {
    _notifService.init();
    _notifService.onNotificationTapped = _onNotificationTapped;
    _loadPrefs();
    _initAlarmFiles();
    _setupClassicBtCallbacks();
    // Periodically check if user swiped away all notifications → stop sound
    _notifCheckTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _checkNotificationsDismissed();
    });
  }

  /// Check if all alarm notifications were swiped away by the user.
  /// If so, stop the alarm sound automatically.
  Future<void> _checkNotificationsDismissed() async {
    if (!_alarmSoundPlaying || _alarms.isEmpty) return;
    try {
      final pending = await _notifService.getActiveNotifications();
      // If no alarm notifications are showing but sound is still playing,
      // the user must have swiped them away → stop sound.
      if (pending.isEmpty && _alarmSoundPlaying) {
        _stopAlarmSound();
      }
    } catch (_) {}
  }

  /// Called when user taps/dismisses a notification — stops alarm sound
  /// without closing the app.
  void _onNotificationTapped(int id) {
    _stopAlarmSound();
  }

  /// Public method: acknowledge/dismiss all alarms (stop sound only,
  /// alarms stay in list until sensor values normalize).
  void acknowledgeAlarms() {
    _stopAlarmSound();
    _notifService.cancelAll();
    notifyListeners();
  }

  void _stopAlarmSound() {
    _alarmSoundPlaying = false;
    try {
      FlutterRingtonePlayer().stop();
    } catch (_) {}
    try {
      _audioPlayer.stop();
    } catch (_) {}
  }

  void _setupClassicBtCallbacks() {
    _classicBtService.onConnectionStateChanged = (connected, reason) {
      _connectionStatus = reason;
      if (!connected && _connectionMode == ConnectionMode.classicBluetooth) {
        _isConnected = false;
        _connectedDeviceName = 'Reconnecting...';
      } else if (connected) {
        _isConnected = true;
        _connectedDeviceName = _classicBtService.connectedDeviceName;
        // Re-subscribe to data stream after reconnect
        _dataSubscription?.cancel();
        _dataParser.reset();
        _latestData = SensorData(
          temperature: 0,
          humidity: 0,
          heartRate: 0,
          ecgValue: 512,
          bilirubin: 0,
        );
        _dataSubscription = _classicBtService.dataStream.listen(_onRawLine);
      }
      notifyListeners();
    };
  }

  // Pre-write WAV alarm files to temp dir so just_audio can read them reliably
  final _audioReady = Completer<void>();

  Future<void> _initAlarmFiles() async {
    try {
      final dir = await getTemporaryDirectory();
      final cp = '${dir.path}/alarm_critical.wav';
      final wp = '${dir.path}/alarm_warning.wav';
      await File(cp).writeAsBytes(ToneGenerator.criticalAlarm());
      await File(wp).writeAsBytes(ToneGenerator.warningAlarm());
    } catch (_) {}
    if (!_audioReady.isCompleted) _audioReady.complete();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('dark_mode') ?? false;
    _soundEnabled = prefs.getBool('sound_enabled') ?? true;
    Thresholds.tempMin = prefs.getDouble('temp_min') ?? Thresholds.tempMin;
    Thresholds.tempMax = prefs.getDouble('temp_max') ?? Thresholds.tempMax;
    Thresholds.hrMin = prefs.getDouble('hr_min') ?? Thresholds.hrMin;
    Thresholds.hrMax = prefs.getDouble('hr_max') ?? Thresholds.hrMax;
    Thresholds.humMin = prefs.getDouble('hum_min') ?? Thresholds.humMin;
    Thresholds.humMax = prefs.getDouble('hum_max') ?? Thresholds.humMax;
    Thresholds.bilMax = prefs.getDouble('bil_max') ?? Thresholds.bilMax;
    notifyListeners();
  }

  Future<void> savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _isDarkMode);
    await prefs.setBool('sound_enabled', _soundEnabled);
    await prefs.setDouble('temp_min', Thresholds.tempMin);
    await prefs.setDouble('temp_max', Thresholds.tempMax);
    await prefs.setDouble('hr_min', Thresholds.hrMin);
    await prefs.setDouble('hr_max', Thresholds.hrMax);
    await prefs.setDouble('hum_min', Thresholds.humMin);
    await prefs.setDouble('hum_max', Thresholds.humMax);
    await prefs.setDouble('bil_max', Thresholds.bilMax);
  }

  // ─── Classic Bluetooth (HC-05/HC-06) ──────────────────────────────────────

  /// Start Classic Bluetooth discovery and fetch bonded devices.
  Future<void> startClassicScan() async {
    _isScanning = true;
    _classicDevices = [];
    notifyListeners();

    // First add already-paired devices
    try {
      final bonded = await _classicBtService.getBondedDevices();
      _classicDevices = List.from(bonded);
      notifyListeners();
    } catch (_) {}

    // Then discover nearby devices
    _discoverySubscription =
        _classicBtService.startDiscovery().listen((result) {
      // Avoid duplicates
      final exists =
          _classicDevices.any((d) => d.address == result.device.address);
      if (!exists) {
        _classicDevices.add(result.device);
        notifyListeners();
      }
    }, onDone: () {
      _isScanning = false;
      notifyListeners();
    }, onError: (_) {
      _isScanning = false;
      notifyListeners();
    });
  }

  /// Stop Classic Bluetooth discovery.
  Future<void> stopClassicScan() async {
    await _discoverySubscription?.cancel();
    await _classicBtService.cancelDiscovery();
    _isScanning = false;
    notifyListeners();
  }

  /// Connect to an HC-05/HC-06 Classic Bluetooth device.
  Future<bool> connectClassicBt(fbs.BluetoothDevice device) async {
    _connectionStatus = 'Connecting to ${device.name ?? device.address}...';
    notifyListeners();

    final success = await _classicBtService.connectToDevice(device);
    if (success) {
      _isConnected = true;
      _connectedDeviceName = device.name ?? 'HC-05';
      _demoMode = false;
      _connectionMode = ConnectionMode.classicBluetooth;
      _demoTimer?.cancel();
      _dataParser.reset();
      // Reset latest data to zeros so stale demo values don't show
      _latestData = SensorData(
        temperature: 0,
        humidity: 0,
        heartRate: 0,
        ecgValue: 512,
        bilirubin: 0,
      );
      await _dataSubscription?.cancel();
      _dataSubscription = _classicBtService.dataStream.listen(_onRawLine);
      _connectionStatus = 'Connected';
    } else {
      _connectionStatus = 'Connection failed';
    }
    notifyListeners();
    return success;
  }

  // ─── BLE Bluetooth ────────────────────────────────────────────────────────

  Future<void> startScan() async {
    _isScanning = true;
    notifyListeners();
    await _btService.startScan();
    _isScanning = false;
    notifyListeners();
  }

  Future<void> stopScan() async {
    await _btService.stopScan();
    _isScanning = false;
    notifyListeners();
  }

  Future<bool> connectToDevice(fbp.BluetoothDevice device) async {
    _connectionStatus = 'Connecting to ${device.platformName}...';
    notifyListeners();

    final success = await _btService.connectToDevice(device);
    if (success) {
      _isConnected = true;
      _connectedDeviceName = device.platformName;
      _demoMode = false;
      _connectionMode = ConnectionMode.bluetooth;
      _demoTimer?.cancel();
      _dataParser.reset();
      _latestData = SensorData(
        temperature: 0,
        humidity: 0,
        heartRate: 0,
        ecgValue: 512,
        bilirubin: 0,
      );
      await _dataSubscription?.cancel();
      _dataSubscription = _btService.dataStream.listen(_onRawLine);
      _connectionStatus = 'Connected';
    } else {
      _connectionStatus = 'Connection failed';
    }
    notifyListeners();
    return success;
  }

  Future<void> disconnect() async {
    await _dataSubscription?.cancel();
    _dataSubscription = null;

    if (_connectionMode == ConnectionMode.classicBluetooth) {
      await _classicBtService.disconnect();
    } else if (_connectionMode == ConnectionMode.bluetooth) {
      await _btService.disconnect();
    } else if (_connectionMode == ConnectionMode.wifi) {
      _wifiService.dispose();
    }

    _isConnected = false;
    _connectedDeviceName = '';
    _connectionMode = ConnectionMode.none;
    _dataParser.reset();
    notifyListeners();
  }

  // ─── Wi-Fi ────────────────────────────────────────────────────────────────

  Future<bool> connectViaWifi(String ipAddress, int port) async {
    final success = await _wifiService.connectToArduino(ipAddress, port);
    if (success) {
      _isConnected = true;
      _connectedDeviceName = 'Wi-Fi ($ipAddress)';
      _demoMode = false;
      _connectionMode = ConnectionMode.wifi;
      _demoTimer?.cancel();
      await _dataSubscription?.cancel();
      _dataSubscription = _wifiService.dataStream.listen(_onRawLine);
    }
    notifyListeners();
    return success;
  }

  // ─── Demo Mode ────────────────────────────────────────────────────────────

  void enableDemoMode() {
    _demoMode = true;
    _isConnected = true;
    _connectedDeviceName = 'Demo Device';
    _connectionMode = ConnectionMode.demo;
    _demoTimer?.cancel();
    _demoTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final temp = 36.5 + _random.nextDouble() * 1.5 - 0.5;
      final hr = 135 + _random.nextInt(20) - 10;
      final ecg = 512 + (_random.nextDouble() * 400 - 200) *
          sin(_random.nextDouble() * pi);
      final data = SensorData(
        temperature: temp,
        humidity: 55 + _random.nextDouble() * 10,
        heartRate: hr.toDouble(),
        ecgValue: ecg,
        bilirubin: 7.5 + _random.nextDouble() * 2,
      );
      _processData(data: data);
    });
    notifyListeners();
  }

  void disableDemoMode() {
    _demoTimer?.cancel();
    _demoMode = false;
    _isConnected = false;
    _connectedDeviceName = '';
    _connectionMode = ConnectionMode.none;
    notifyListeners();
  }

  // ─── Test / Demo Alarm ────────────────────────────────────────────────────

  /// Injects critical sensor data (Temp: 30°C, HR: 220 BPM) to trigger alarms
  /// immediately. Auto-clears after 10 s with a live countdown exposed via
  /// [testAlarmCountdown]. Safe to call at any time.
  void triggerTestAlarm() {
    _testAlarmTimer?.cancel();

    // Temporarily mark as connected so _processData threshold checks fire
    final prevConnected = _isConnected;
    final prevName = _connectedDeviceName;
    final prevMode = _connectionMode;
    if (!_isConnected) {
      _isConnected = true;
      _connectedDeviceName = 'Test Alarm';
      _connectionMode = ConnectionMode.demo;
    }

    // Inject critical values
    _processData(data: SensorData(
      temperature: 30.0,  // Below tempMin → critical
      humidity: 55.0,
      heartRate: 220.0,   // Above hrMax → critical
      ecgValue: 512.0,
      bilirubin: 7.5,
    ));

    _testAlarmCountdown = 10;
    notifyListeners();

    _testAlarmTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      _testAlarmCountdown--;
      if (_testAlarmCountdown <= 0) {
        t.cancel();
        _testAlarmCountdown = 0;
        // Restore normal data to clear alarms
        _processData(data: SensorData(
          temperature: 36.8,
          humidity: 55.0,
          heartRate: 138.0,
          ecgValue: 512.0,
          bilirubin: 7.5,
        ));
        // Restore connection state if we forced it
        if (!prevConnected) {
          _isConnected = false;
          _connectedDeviceName = prevName;
          _connectionMode = prevMode;
        }
      }
      notifyListeners();
    });
  }

  // ─── Core Data Pipeline ───────────────────────────────────────────────────

  /// Known garbage strings the Arduino sends (Issue #2: DHT errors, etc.)
  static final _garbagePattern = RegExp(
    r'^(Failed|Error|nan|inf|---)',
    caseSensitive: false,
  );

  /// Called for each line from Bluetooth/Wi-Fi. Uses the robust DataParser
  /// which handles many Arduino serial formats automatically.
  void _onRawLine(String raw) {
    final line = raw.trim();

    // Issue #2: Reject empty lines and known Arduino error strings
    // e.g. "Failed to read from DHT sensor!"
    if (line.isEmpty || _garbagePattern.hasMatch(line)) {
      return;
    }

    // Issue #2 (extra safety): Only accept lines starting with known prefixes
    // T=Temperature, H=Humidity, L=LDR, E=ECG
    if (!RegExp(r'^[THLE]').hasMatch(line)) {
      // Log for debug but don't process
      _dataParser.parseLine(line); // logs to rawLog
      return;
    }

    final result = _dataParser.parseLine(line);
    if (result != null) {
      _lastParsedLine = '${result.tag}: ${result.parsedFields.entries.map((e) => "${e.key}=${e.value}").join(", ")}';
      _processData(data: result.data, fromEcg: result.tag == 'E');
    }
    // If null, the line was unparseable — it's still logged in dataParser.rawLog
    // for debug viewing.
  }

  /// THE CORE LOGIC:
  /// 1. Update latest data silently (no UI rebuild)
  /// 2. Append ECG sample to ring buffer
  /// 3. Check thresholds → generate alarms
  /// 4. If alarms → show notification + play sound
  /// 5. Auto-relay: send BT command if temp out of range
  /// 6. Persist to SQLite
  /// 7. THROTTLE: only notifyListeners() every 500ms (Issue #3)
  void _processData({required SensorData data, bool fromEcg = false}) {
    _latestData = data;

    // ECG ring buffer
    _ecgBuffer[_ecgHead] = data.ecgValue;
    _ecgHead = (_ecgHead + 1) % 200;

    // Relay state from hardware feedback
    _lampOn = data.lampOn;
    _fanOn = data.fanOn;

    // Threshold check
    final newAlarms = _thresholdService.checkAll(data);
    _alarms = newAlarms;

    // Build set of currently alarming parameters
    final currentAlarmParams = newAlarms.map((a) => a.parameter).toSet();

    // ─── SPAM CONTROL ─────────────────────────────────────────────────────
    // Only send notification for NEW alarm types (not previously active)
    for (final alarm in newAlarms) {
      if (!_previousAlarmParams.contains(alarm.parameter)) {
        // This is a NEW alarm — notify once!
        _notifService.showAlarm(
          id: alarm.notificationId,
          title: alarm.isCritical ? '🚨 CRITICAL ALERT' : '⚠️ WARNING',
          body: alarm.message,
          isCritical: alarm.isCritical,
        );
        // Play sound for the first new alarm only
        if (_soundEnabled) _playAlarmSound(critical: alarm.isCritical);
      }
    }

    // Cancel notifications for alarms that returned to safe zone
    for (final prevParam in _previousAlarmParams) {
      if (!currentAlarmParams.contains(prevParam)) {
        // This alarm cleared — cancel its notification
        final dummyAlarm = AlarmEvent(
          parameter: prevParam,
          severity: AlarmSeverity.warning,
          message: '',
        );
        _notifService.cancel(dummyAlarm.notificationId);
      }
    }

    // Stop alarm sound when ALL alarms clear
    if (currentAlarmParams.isEmpty && _previousAlarmParams.isNotEmpty) {
      _stopAlarmSound();
    }

    // Update tracking set for next cycle
    _previousAlarmParams = currentAlarmParams;

    // Auto relay command
    if (_autoRelay) {
      final cmd = _thresholdService.relayCommand(data);
      if (cmd != null && _isConnected && !_demoMode) {
        if (_connectionMode == ConnectionMode.classicBluetooth) {
          _classicBtService.sendCommand(cmd);
        } else if (_connectionMode == ConnectionMode.bluetooth) {
          _btService.sendCommand(cmd);
        } else if (_connectionMode == ConnectionMode.wifi) {
          _wifiService.sendCommand(cmd);
        }
      }
    }

    // Persist (every 5 seconds in real use — throttled by caller rate)
    _dbService.insertReading(data);

    // ─── Issue #3 FIX: Throttle UI updates to every 500ms ─────────────────
    // ECG comes in at 50Hz. Calling notifyListeners() every 20ms destroys
    // the UI frame budget. Instead we mark dirty and use a periodic timer.
    _uiDirty = true;
    _uiThrottleTimer ??= Timer.periodic(
      const Duration(milliseconds: 500),
      (_) {
        if (_uiDirty) {
          _uiDirty = false;
          notifyListeners();
        }
      },
    );
  }

  void _playAlarmSound({bool critical = false}) {
    _alarmSoundPlaying = true;
    try {
      if (critical) {
        FlutterRingtonePlayer().playAlarm(looping: true, volume: 1.0);
      } else {
        FlutterRingtonePlayer().playNotification(looping: true, volume: 0.8);
      }
    } catch (_) {}
  }


  // ─── Manual Relay Control ─────────────────────────────────────────────────

  Future<void> setLamp(bool on) async {
    _lampOn = on;
    final cmd = on ? 'RELAY:LAMP_ON' : 'RELAY:LAMP_OFF';
    if (_isConnected && !_demoMode) {
      if (_connectionMode == ConnectionMode.classicBluetooth) {
        await _classicBtService.sendCommand(cmd);
      } else if (_connectionMode == ConnectionMode.bluetooth) {
        await _btService.sendCommand(cmd);
      } else if (_connectionMode == ConnectionMode.wifi) {
        await _wifiService.sendCommand(cmd);
      }
    }
    notifyListeners();
  }

  Future<void> setFan(bool on) async {
    _fanOn = on;
    final cmd = on ? 'RELAY:FAN_ON' : 'RELAY:FAN_OFF';
    if (_isConnected && !_demoMode) {
      if (_connectionMode == ConnectionMode.classicBluetooth) {
        await _classicBtService.sendCommand(cmd);
      } else if (_connectionMode == ConnectionMode.bluetooth) {
        await _btService.sendCommand(cmd);
      } else if (_connectionMode == ConnectionMode.wifi) {
        await _wifiService.sendCommand(cmd);
      }
    }
    notifyListeners();
  }

  void setAutoRelay(bool auto) {
    _autoRelay = auto;
    notifyListeners();
  }

  // ─── Settings ─────────────────────────────────────────────────────────────

  void setDarkMode(bool value) {
    _isDarkMode = value;
    notifyListeners();
    savePrefs();
  }

  void setSoundEnabled(bool value) {
    _soundEnabled = value;
    if (!value) _audioPlayer.stop();
    notifyListeners();
    savePrefs();
  }

  // ─── Historical Data ──────────────────────────────────────────────────────

  Future<List<SensorData>> getHistory(DateTime from, DateTime to) {
    return _dbService.getReadings(from: from, to: to);
  }

  @override
  void dispose() {
    _demoTimer?.cancel();
    _testAlarmTimer?.cancel();
    _uiThrottleTimer?.cancel();
    _notifCheckTimer?.cancel();
    _dataSubscription?.cancel();
    _discoverySubscription?.cancel();
    _audioPlayer.dispose();
    _btService.dispose();
    _classicBtService.dispose();
    _wifiService.dispose();
    super.dispose();
  }
}
