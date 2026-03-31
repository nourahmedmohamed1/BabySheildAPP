// lib/services/wifi_service.dart
import 'dart:async';
import 'package:http/http.dart' as http;

class WifiService {
  Timer? _pollTimer;
  final _controller = StreamController<String>.broadcast();
  String _ip = '';
  int _port = 80;

  Stream<String> get dataStream => _controller.stream;

  /// Attempts a one-shot GET to verify the Arduino is reachable.
  /// Returns true if the server responds with a non-empty body.
  Future<bool> connectToArduino(String ip, int port) async {
    final uri = Uri.parse('http://$ip:$port/data');
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200 && response.body.isNotEmpty) {
        _ip = ip;
        _port = port;
        _startPolling(uri);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }


  void _startPolling(Uri uri) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 500), (_) async {
      try {
        final response =
            await http.get(uri).timeout(const Duration(seconds: 2));
        if (response.statusCode == 200 && response.body.isNotEmpty) {
          _controller.add(response.body.trim());
        }
      } catch (_) {
        // Silently skip failed polls — the UI already shows connection status
      }
    });
  }

  /// Sends a relay command to the Arduino via HTTP POST to /command.
  Future<void> sendCommand(String cmd) async {
    if (_pollTimer == null) return; // not connected
    final uri = Uri(scheme: 'http', host: _ip, port: _port, path: '/command');
    try {
      await http.post(uri, body: cmd).timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  void disconnect() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void dispose() {
    disconnect();
    _controller.close();
  }
}
