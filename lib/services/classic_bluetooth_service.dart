// lib/services/classic_bluetooth_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

/// Callback types for connection state changes.
typedef ConnectionStateCallback = void Function(bool connected, String reason);

/// Service for Classic Bluetooth Serial (SPP) communication with HC-05/HC-06
/// modules connected to an Arduino.
///
/// Features:
/// - Auto-reconnect on connection loss (up to 5 retries with back-off)
/// - Connection health monitoring (stale data detection)
/// - Raw data stream for debug monitoring
/// - Robust buffer handling for fragmented serial data
class ClassicBluetoothService {
  BluetoothConnection? _connection;
  BluetoothDevice? _device;

  final _dataStreamController = StreamController<String>.broadcast();
  Stream<String> get dataStream => _dataStreamController.stream;

  /// Raw bytes stream for debug monitoring
  final _rawBytesController = StreamController<String>.broadcast();
  Stream<String> get rawBytesStream => _rawBytesController.stream;

  StreamSubscription? _inputSubscription;
  String _buffer = '';

  bool get isConnected => _connection?.isConnected ?? false;
  String get connectedDeviceName => _device?.name ?? 'Unknown';
  BluetoothDevice? get connectedDevice => _device;

  // ─── Auto-Reconnect ─────────────────────────────────────────────────────

  bool _autoReconnect = true;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  Timer? _reconnectTimer;
  Timer? _healthCheckTimer;
  DateTime? _lastDataReceived;
  ConnectionStateCallback? onConnectionStateChanged;

  // Track whether we're currently trying to connect (prevent double-connect)
  bool _isConnecting = false;
  bool get isConnecting => _isConnecting;

  /// Enable or disable auto-reconnect.
  void setAutoReconnect(bool enabled) {
    _autoReconnect = enabled;
  }

  // ─── Discovery ────────────────────────────────────────────────────────────

  /// Returns a list of already-paired (bonded) Bluetooth devices.
  Future<List<BluetoothDevice>> getBondedDevices() async {
    try {
      return await FlutterBluetoothSerial.instance.getBondedDevices();
    } catch (e) {
      return [];
    }
  }

  /// Start Classic BT discovery. Returns a stream of [BluetoothDiscoveryResult].
  Stream<BluetoothDiscoveryResult> startDiscovery() {
    return FlutterBluetoothSerial.instance.startDiscovery();
  }

  /// Cancel ongoing discovery.
  Future<void> cancelDiscovery() async {
    try {
      await FlutterBluetoothSerial.instance.cancelDiscovery();
    } catch (_) {}
  }

  /// Check if Bluetooth is enabled.
  Future<bool?> get isBluetoothEnabled =>
      FlutterBluetoothSerial.instance.isEnabled;

  /// Request Bluetooth to be enabled (Android only).
  Future<bool?> requestEnable() =>
      FlutterBluetoothSerial.instance.requestEnable();

  // ─── Connection ───────────────────────────────────────────────────────────

  /// Connect to an HC-05/HC-06 device by its address.
  Future<bool> connectToDevice(BluetoothDevice device) async {
    // Prevent double-connect attempts
    if (_isConnecting) return false;
    _isConnecting = true;

    try {
      // Clean up any existing connection first
      await _cleanupConnection();

      _device = device;
      _buffer = ''; // Always clear buffer on new connection
      _reconnectAttempts = 0;

      // Cancel any ongoing discovery before connecting (solves most HC-05 issues)
      try {
        await FlutterBluetoothSerial.instance.cancelDiscovery();
      } catch (_) {}

      // Give a small delay after canceling discovery
      await Future.delayed(const Duration(milliseconds: 300));

      _connection = await BluetoothConnection.toAddress(device.address)
          .timeout(const Duration(seconds: 20));

      if (_connection == null || !_connection!.isConnected) {
        _isConnecting = false;
        return false;
      }

      _inputSubscription = _connection!.input?.listen(
        _onData,
        onDone: () {
          _handleConnectionLost('Connection closed by device');
        },
        onError: (error) {
          _handleConnectionLost('Connection error: $error');
        },
        cancelOnError: false, // Don't cancel on transient errors
      );

      _lastDataReceived = DateTime.now();
      _startHealthCheck();
      _isConnecting = false;
      onConnectionStateChanged?.call(true, 'Connected');

      return true;
    } catch (e) {
      _isConnecting = false;
      await _cleanupConnection();
      return false;
    }
  }

  void _onData(Uint8List bytes) {
    _lastDataReceived = DateTime.now();

    // Emit raw hex + ASCII for debug
    try {
      final hexStr =
          bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
      final asciiStr = utf8.decode(bytes, allowMalformed: true);
      _rawBytesController.add('[$hexStr] $asciiStr');
    } catch (_) {}

    // Decode and buffer
    try {
      _buffer += utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      // If UTF-8 decode fails, try Latin-1
      _buffer += String.fromCharCodes(bytes);
    }

    // Handle both \n and \r\n line endings
    // Process all complete lines
    while (_buffer.contains('\n')) {
      final newlineIdx = _buffer.indexOf('\n');
      final line =
          _buffer.substring(0, newlineIdx).trim(); // trim removes \r too
      _buffer = _buffer.substring(newlineIdx + 1);

      if (line.isNotEmpty) {
        _dataStreamController.add(line);
      }
    }

    // Safety: If buffer gets too large without a newline, flush it
    // (Arduino might not be sending newlines)
    if (_buffer.length > 512) {
      final leftover = _buffer.trim();
      _buffer = '';
      if (leftover.isNotEmpty) {
        _dataStreamController.add(leftover);
      }
    }
  }

  /// Send a command string to the Arduino.
  Future<void> sendCommand(String command) async {
    if (_connection == null || !_connection!.isConnected) return;
    try {
      final bytes = utf8.encode('$command\n');
      _connection!.output.add(Uint8List.fromList(bytes));
      await _connection!.output.allSent;
    } catch (e) {
      _handleConnectionLost('Failed to send command: $e');
    }
  }

  // ─── Connection Health ────────────────────────────────────────────────────

  void _startHealthCheck() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_lastDataReceived != null) {
        final elapsed = DateTime.now().difference(_lastDataReceived!);
        if (elapsed.inSeconds > 30) {
          // No data for 30 seconds — connection might be stale
          // (increased from 15s to 30s to avoid false disconnects)
          _handleConnectionLost('No data received for ${elapsed.inSeconds}s');
        }
      }
    });
  }

  // ─── Auto-Reconnect ──────────────────────────────────────────────────────

  void _handleConnectionLost(String reason) {
    _cleanupConnection();
    onConnectionStateChanged?.call(false, reason);

    if (_autoReconnect &&
        _device != null &&
        _reconnectAttempts < _maxReconnectAttempts) {
      _reconnectAttempts++;
      final delay =
          Duration(seconds: _reconnectAttempts * 3); // 3s, 6s, 9s, 12s, 15s
      onConnectionStateChanged?.call(false,
          'Reconnecting in ${delay.inSeconds}s (attempt $_reconnectAttempts/$_maxReconnectAttempts)...');

      _reconnectTimer?.cancel();
      _reconnectTimer = Timer(delay, () async {
        if (_device != null) {
          final success = await connectToDevice(_device!);
          if (!success && _reconnectAttempts < _maxReconnectAttempts) {
            _handleConnectionLost('Reconnect failed');
          } else if (!success) {
            onConnectionStateChanged?.call(false,
                'All reconnect attempts failed. Please reconnect manually.');
          }
        }
      });
    }
  }

  /// Disconnect from the device.
  Future<void> disconnect() async {
    _autoReconnect = false; // Prevent auto-reconnect on manual disconnect
    _reconnectTimer?.cancel();
    _healthCheckTimer?.cancel();
    await _cleanupConnection();
    _device = null;
    _buffer = '';
    _autoReconnect = true; // Re-enable for next connection
  }

  Future<void> _cleanupConnection() async {
    await _inputSubscription?.cancel();
    _inputSubscription = null;
    _healthCheckTimer?.cancel();

    try {
      // Use a timeout on finish() to prevent hanging
      await _connection?.finish().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          // If finish() hangs, just null out the connection
        },
      );
    } catch (_) {}
    _connection = null;
    _buffer = '';
  }

  void dispose() {
    _reconnectTimer?.cancel();
    _healthCheckTimer?.cancel();
    _isConnecting = false;
    disconnect();
    _dataStreamController.close();
    _rawBytesController.close();
  }
}
