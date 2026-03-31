// lib/ui/screens/debug_serial_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/incubator_provider.dart';

/// Debug Serial Monitor — shows raw data lines received from the Arduino
/// so the user can verify the format and troubleshoot parsing issues.
class DebugSerialScreen extends StatefulWidget {
  const DebugSerialScreen({super.key});
  @override
  State<DebugSerialScreen> createState() => _DebugSerialScreenState();
}

class _DebugSerialScreenState extends State<DebugSerialScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  bool _autoScroll = true;
  bool _showRawBytes = false;
  final List<String> _rawBytesLog = [];
  StreamSubscription<String>? _rawBytesSub;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    // Listen for raw bytes debug stream
    final provider = context.read<IncubatorProvider>();
    _rawBytesSub = provider.rawBytesStream.listen((data) {
      if (mounted) {
        setState(() {
          _rawBytesLog.add(data);
          if (_rawBytesLog.length > 200) _rawBytesLog.removeAt(0);
        });
        _maybeScroll();
      }
    });

    // Refresh parsed log periodically
    _refreshTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _rawBytesSub?.cancel();
    _refreshTimer?.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _maybeScroll() {
    if (_autoScroll && _scrollCtrl.hasClients) {
      Future.delayed(const Duration(milliseconds: 50), () {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final parsedLog = provider.debugSerialLog;
    final logToShow = _showRawBytes ? _rawBytesLog : parsedLog;

    return Scaffold(
      appBar: AppBar(
        title: Text('Serial Monitor',
            style: GoogleFonts.jetBrainsMono(
                fontWeight: FontWeight.w700, fontSize: 16)),
        actions: [
          // Copy log button
          IconButton(
            icon: const Icon(Icons.copy, size: 20),
            tooltip: 'Copy log to clipboard',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: logToShow.join('\n')));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Log copied to clipboard'),
                    duration: Duration(seconds: 1)),
              );
            },
          ),
          // Auto-scroll toggle
          IconButton(
            icon: Icon(
                _autoScroll ? Icons.vertical_align_bottom : Icons.pause,
                size: 20),
            tooltip: _autoScroll ? 'Auto-scroll ON' : 'Auto-scroll OFF',
            onPressed: () => setState(() => _autoScroll = !_autoScroll),
          ),
        ],
      ),
      body: Column(
        children: [
          // Connection status bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: provider.isConnected
                ? AppColors.safe.withValues(alpha: 0.1)
                : AppColors.danger.withValues(alpha: 0.1),
            child: Row(
              children: [
                Icon(
                  provider.isConnected
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_disabled,
                  size: 16,
                  color:
                      provider.isConnected ? AppColors.safe : AppColors.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    provider.isConnected
                        ? '● Connected: ${provider.connectedDeviceName}'
                        : '○ Disconnected',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 11,
                      color: provider.isConnected
                          ? AppColors.safe
                          : AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (provider.connectionStatus.isNotEmpty)
                  Text(
                    provider.connectionStatus,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
              ],
            ),
          ),

          // Mode toggle: Parsed Lines vs Raw Bytes
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _modeChip('Parsed Lines', !_showRawBytes, isDark, () {
                  setState(() => _showRawBytes = false);
                }),
                const SizedBox(width: 8),
                _modeChip('Raw Bytes', _showRawBytes, isDark, () {
                  setState(() => _showRawBytes = true);
                }),
                const Spacer(),
                Text(
                  '${logToShow.length} lines',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),

          // Current values summary bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _valChip('T', '${provider.latestData.temperature.toStringAsFixed(1)}°C',
                    AppColors.tempColor),
                _valChip('H', '${provider.latestData.humidity.toStringAsFixed(1)}%',
                    AppColors.humColor),
                _valChip('HR', '${provider.latestData.heartRate.toStringAsFixed(0)}',
                    AppColors.heartColor),
                _valChip('ECG', '${provider.latestData.ecgValue.toStringAsFixed(0)}',
                    AppColors.info),
                _valChip('L', '${provider.latestData.bilirubin.toStringAsFixed(0)}',
                    AppColors.bilColor),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Log view
          Expanded(
            child: logToShow.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.terminal,
                            size: 48,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight),
                        const SizedBox(height: 12),
                        Text(
                          'No serial data received yet.\nConnect to HC-05 and data will appear here.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  )
                : Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E1E2E)
                          : const Color(0xFF282A36),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(12),
                      itemCount: logToShow.length,
                      itemBuilder: (context, i) {
                        final line = logToShow[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Line number
                              SizedBox(
                                width: 36,
                                child: Text(
                                  '${i + 1}',
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 11,
                                    color: Colors.white30,
                                  ),
                                ),
                              ),
                              // Line content
                              Expanded(
                                child: Text(
                                  line,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 12,
                                    color: _lineColor(line),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _modeChip(String label, bool active, bool isDark, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.15)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.05)),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? AppColors.primary : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.jetBrainsMono(
            fontSize: 11,
            fontWeight: active ? FontWeight.w700 : FontWeight.w400,
            color: active
                ? AppColors.primary
                : (isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight),
          ),
        ),
      ),
    );
  }

  Widget _valChip(String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 9, color: color, fontWeight: FontWeight.w700)),
        Text(value,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }

  /// Color-code lines based on their prefix for readability.
  Color _lineColor(String line) {
    final upper = line.toUpperCase().trimLeft();
    if (upper.startsWith('T') || upper.startsWith('TEMP')) {
      return const Color(0xFFFF6B6B);
    } else if (upper.startsWith('H') || upper.startsWith('HUM')) {
      return const Color(0xFF4ECDC4);
    } else if (upper.startsWith('E') || upper.startsWith('ECG')) {
      return const Color(0xFFFFE66D);
    } else if (upper.startsWith('R') || upper.startsWith('HR') || upper.startsWith('BPM')) {
      return const Color(0xFFFF6B9D);
    } else if (upper.startsWith('L') || upper.startsWith('LDR')) {
      return const Color(0xFFC9B1FF);
    } else if (upper.startsWith('[')) {
      return const Color(0xFF888888); // Raw bytes
    }
    return const Color(0xFFCCCCCC);
  }
}
