// lib/services/bluetooth_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// BLE UART service + characteristic UUIDs (Nordic UART Service)
const String _kUartServiceUuid = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
const String _kTxCharUuid = '6e400003-b5a3-f393-e0a9-e50e24dcca9e'; // notify
const String _kRxCharUuid = '6e400002-b5a3-f393-e0a9-e50e24dcca9e'; // write

class BluetoothService {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _txChar; // receive from device
  BluetoothCharacteristic? _rxChar; // send to device

  final _dataStreamController = StreamController<String>.broadcast();
  Stream<String> get dataStream => _dataStreamController.stream;

  StreamSubscription? _valueSubscription;
  String _buffer = '';

  bool get isConnected => _device?.isConnected ?? false;
  String get connectedDeviceName => _device?.platformName ?? 'Unknown';

  /// Stream of scan results
  Stream<List<ScanResult>> get scanResults => FlutterBluePlus.scanResults;

  Future<void> startScan({Duration timeout = const Duration(seconds: 10)}) async {
    await FlutterBluePlus.startScan(timeout: timeout);
  }

  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      _device = device;
      await device.connect(timeout: const Duration(seconds: 10));
      final services = await device.discoverServices();

      for (final svc in services) {
        if (svc.serviceUuid.toString().toLowerCase() == _kUartServiceUuid) {
          for (final char in svc.characteristics) {
            final uuid = char.characteristicUuid.toString().toLowerCase();
            if (uuid == _kTxCharUuid) {
              _txChar = char;
              await char.setNotifyValue(true);
              _valueSubscription = char.lastValueStream.listen(_onData);
            } else if (uuid == _kRxCharUuid) {
              _rxChar = char;
            }
          }
        }
      }
      return _txChar != null;
    } catch (e) {
      await disconnect();
      return false;
    }
  }

  void _onData(List<int> bytes) {
    _buffer += utf8.decode(bytes, allowMalformed: true);
    final lines = _buffer.split('\n');
    for (var i = 0; i < lines.length - 1; i++) {
      final line = lines[i].trim();
      if (line.isNotEmpty) {
        _dataStreamController.add(line);
      }
    }
    _buffer = lines.last; // keep incomplete line
  }

  /// Send a relay command to the Arduino (e.g. "RELAY:LAMP_ON,FAN_ON")
  Future<void> sendCommand(String command) async {
    if (_rxChar == null) return;
    final bytes = utf8.encode('$command\n');
    await _rxChar!.write(bytes, withoutResponse: false);
  }

  Future<void> disconnect() async {
    await _valueSubscription?.cancel();
    _valueSubscription = null;
    _txChar = null;
    _rxChar = null;
    try {
      await _device?.disconnect();
    } catch (_) {}
    _device = null;
    _buffer = '';
  }

  void dispose() {
    _dataStreamController.close();
  }
}

