// lib/ui/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/alarm_event.dart';
import '../../providers/incubator_provider.dart';
import '../widgets/alarm_banner.dart';
import '../widgets/ecg_waveform.dart';
import '../widgets/relay_control_panel.dart';
import '../widgets/vitals_card.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'connection_choice_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  final _pages = const [_DashboardBody(), HistoryScreen(), SettingsScreen()];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('BabyShield',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w800, fontSize: 18)),
            Text('Smart Incubator Monitor',
                style: GoogleFonts.inter(
                    fontSize: 10,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight)),
          ],
        ),
        actions: [
          // BT status chip
          GestureDetector(
            onTap: () {
              if (provider.isConnected) {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Disconnect?'),
                    content: Text(
                        'Disconnect from ${provider.connectedDeviceName}?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel')),
                      TextButton(
                          onPressed: () async {
                            Navigator.pop(context);
                            if (provider.demoMode) {
                              provider.disableDemoMode();
                            } else {
                              await provider.disconnect();
                            }
                            if (mounted) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                    builder: (_) =>
                                        const ConnectionChoiceScreen()),
                              );
                            }
                          },
                          child: const Text('Disconnect',
                              style: TextStyle(color: AppColors.danger))),
                    ],
                  ),
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: provider.isConnected
                    ? AppColors.safe.withValues(alpha: 0.15)
                    : AppColors.danger.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: provider.isConnected
                        ? AppColors.safe
                        : AppColors.danger,
                    width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    provider.connectionMode == ConnectionMode.wifi
                        ? (provider.isConnected
                            ? Icons.wifi
                            : Icons.wifi_off)
                        : (provider.isConnected
                            ? Icons.bluetooth_connected
                            : Icons.bluetooth_disabled),
                    size: 14,
                    color: provider.isConnected
                        ? AppColors.safe
                        : AppColors.danger,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    provider.isConnected
                        ? provider.connectedDeviceName
                        : 'Disconnected',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: provider.isConnected
                            ? AppColors.safe
                            : AppColors.danger),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        backgroundColor:
            isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'History'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings'),
        ],
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody();

  Color _statusColor(bool isAlarm, bool isCritical) {
    if (!isAlarm) return AppColors.safe;
    return isCritical ? AppColors.danger : AppColors.warning;
  }

  String _statusText(bool isAlarm, bool isCritical) {
    if (!isAlarm) return 'NORMAL';
    return isCritical ? 'CRITICAL' : 'WARNING';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();
    final d = provider.latestData;
    final alarms = provider.alarms;

    bool paramHasAlarm(AlarmParameter p) =>
        alarms.any((a) => a.parameter == p);
    bool paramIsCritical(AlarmParameter p) =>
        alarms.any((a) => a.parameter == p && a.isCritical);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Alarm banner
        AlarmBanner(alarms: alarms),
        const SizedBox(height: 12),

        // Time stamp
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Last updated: ${_formatTime(d.timestamp)}',
            style: GoogleFonts.inter(
                fontSize: 11,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight),
          ),
        ),
        const SizedBox(height: 12),

        // Vitals grid — Temperature, Humidity, Heart Rate, Bilirubin (Jaundice)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.1,
            children: [
              // --- Temperature card ---
              VitalsCard(
                label: 'Temperature',
                value: d.temperature.toStringAsFixed(1),
                unit: '°C',
                icon: Icons.thermostat,
                color: AppColors.tempColor,
                statusColor: _statusColor(paramHasAlarm(AlarmParameter.temperature),
                    paramIsCritical(AlarmParameter.temperature)),
                statusText: _tempStatusText(d.temperature,
                    paramHasAlarm(AlarmParameter.temperature),
                    paramIsCritical(AlarmParameter.temperature)),
              ),
              // --- Humidity card ---
              VitalsCard(
                label: 'Humidity',
                value: d.humidity.toStringAsFixed(1),
                unit: '%',
                icon: Icons.water_drop_outlined,
                color: AppColors.humColor,
                statusColor: _statusColor(paramHasAlarm(AlarmParameter.humidity),
                    paramIsCritical(AlarmParameter.humidity)),
                statusText: _statusText(paramHasAlarm(AlarmParameter.humidity),
                    paramIsCritical(AlarmParameter.humidity)),
              ),
              // --- Heart Rate card ---
              VitalsCard(
                label: 'Heart Rate',
                value: d.heartRate.toStringAsFixed(0),
                unit: 'BPM',
                icon: Icons.favorite_outline,
                color: AppColors.heartColor,
                statusColor: _statusColor(paramHasAlarm(AlarmParameter.heartRate),
                    paramIsCritical(AlarmParameter.heartRate)),
                statusText: _statusText(paramHasAlarm(AlarmParameter.heartRate),
                    paramIsCritical(AlarmParameter.heartRate)),
              ),
              // --- Bilirubin / Jaundice Detection card ---
              VitalsCard(
                label: 'Bilirubin (Jaundice)',
                value: _jaundiceStatus(d.bilirubin),
                unit: d.bilirubin > 0 ? '${d.bilirubin.toStringAsFixed(1)} mg/dL' : '',
                icon: Icons.wb_sunny_outlined,
                color: _jaundiceColor(d.bilirubin),
                statusColor: _jaundiceStatusColor(d.bilirubin,
                    paramHasAlarm(AlarmParameter.bilirubin),
                    paramIsCritical(AlarmParameter.bilirubin)),
                statusText: _jaundiceStatusText(d.bilirubin,
                    paramHasAlarm(AlarmParameter.bilirubin),
                    paramIsCritical(AlarmParameter.bilirubin)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ECG waveform
        ECGWaveformWidget(buffer: provider.ecgBuffer.toList()),
        const SizedBox(height: 16),

        // Relay control
        const RelayControlPanel(),
      ],
    );
  }

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    final s = t.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  /// Temperature status text with Low/Normal/High
  String _tempStatusText(double temp, bool hasAlarm, bool isCritical) {
    if (!hasAlarm) return 'NORMAL';
    if (temp <= 21.0) return isCritical ? 'CRITICAL LOW' : 'LOW';
    if (temp >= 23.0) return isCritical ? 'CRITICAL HIGH' : 'HIGH';
    return isCritical ? 'CRITICAL' : 'WARNING';
  }

  /// Jaundice status text based on bilirubin level
  String _jaundiceStatus(double bilirubin) {
    if (bilirubin <= 0) return 'N/A';
    if (bilirubin > 15.0) return 'Danger';
    if (bilirubin > 12.0) return 'Warning';
    return 'Normal';
  }

  /// Jaundice card color based on bilirubin level
  Color _jaundiceColor(double bilirubin) {
    if (bilirubin > 15.0) return AppColors.danger;
    if (bilirubin > 12.0) return AppColors.warning;
    return AppColors.bilColor;
  }

  /// Jaundice status indicator color (Normal / Warning / Danger)
  Color _jaundiceStatusColor(double bilirubin, bool hasAlarm, bool isCritical) {
    if (bilirubin > 15.0) return AppColors.danger;
    if (bilirubin > 12.0) return AppColors.warning;
    if (hasAlarm) return isCritical ? AppColors.danger : AppColors.warning;
    return AppColors.safe;
  }

  /// Jaundice status badge text
  String _jaundiceStatusText(double bilirubin, bool hasAlarm, bool isCritical) {
    if (bilirubin > 15.0) return 'DANGER';
    if (bilirubin > 12.0) return 'WARNING';
    if (hasAlarm) return isCritical ? 'CRITICAL' : 'WARNING';
    return 'NORMAL';
  }
}
