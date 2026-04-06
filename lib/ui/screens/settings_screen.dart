// lib/ui/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/thresholds.dart';
import '../../providers/incubator_provider.dart';
import 'debug_serial_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _tempMinCtrl;
  late final TextEditingController _tempMaxCtrl;
  late final TextEditingController _hrMinCtrl;
  late final TextEditingController _hrMaxCtrl;
  late final TextEditingController _humMinCtrl;
  late final TextEditingController _humMaxCtrl;
  late final TextEditingController _bilMaxCtrl;

  @override
  void initState() {
    super.initState();
    _tempMinCtrl = TextEditingController(text: Thresholds.tempMin.toString());
    _tempMaxCtrl = TextEditingController(text: Thresholds.tempMax.toString());
    _hrMinCtrl = TextEditingController(text: Thresholds.hrMin.toString());
    _hrMaxCtrl = TextEditingController(text: Thresholds.hrMax.toString());
    _humMinCtrl = TextEditingController(text: Thresholds.humMin.toString());
    _humMaxCtrl = TextEditingController(text: Thresholds.humMax.toString());
    _bilMaxCtrl = TextEditingController(text: Thresholds.bilMax.toString());
  }

  @override
  void dispose() {
    for (final c in [
      _tempMinCtrl, _tempMaxCtrl, _hrMinCtrl, _hrMaxCtrl,
      _humMinCtrl, _humMaxCtrl, _bilMaxCtrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Thresholds.tempMin = double.parse(_tempMinCtrl.text);
    Thresholds.tempMax = double.parse(_tempMaxCtrl.text);
    Thresholds.hrMin = double.parse(_hrMinCtrl.text);
    Thresholds.hrMax = double.parse(_hrMaxCtrl.text);
    Thresholds.humMin = double.parse(_humMinCtrl.text);
    Thresholds.humMax = double.parse(_humMaxCtrl.text);
    Thresholds.bilMax = double.parse(_bilMaxCtrl.text);
    context.read<IncubatorProvider>().savePrefs();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Thresholds saved!',
            style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
        backgroundColor: AppColors.safe,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ─── Presentation & Demo Tools ────────────────────────────────────
          const _SectionHeader(title: 'Presentation \u0026 Demo Tools'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simulates a critical condition (Temp: 30\u00b0C, HR: 220 BPM) to '
                    'instantly trigger all visual and audio alarms. Auto-clears after 10 seconds.',
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 1.5,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight),
                  ),
                  const SizedBox(height: 16),
                  if (provider.isTestAlarmActive) ...[  
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.alarm_on,
                              color: AppColors.danger, size: 20),
                          const SizedBox(width: 10),
                          Text(
                            '\u{1F6A8} Test alarm active — clears in ${provider.testAlarmCountdown}s',
                            style: GoogleFonts.inter(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w600,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: provider.isTestAlarmActive
                            ? AppColors.danger.withValues(alpha: 0.6)
                            : AppColors.danger,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: provider.isTestAlarmActive
                          ? null
                          : () {
                              provider.triggerTestAlarm();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '\u{1F6A8} Critical alarm triggered! Auto-clears in 10 seconds.',
                                    style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  backgroundColor: AppColors.danger,
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            },
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: Text(
                          provider.isTestAlarmActive
                              ? 'Alarm Active (${provider.testAlarmCountdown}s)\u2026'
                              : 'Trigger Test Alarm \u{1F6A8}',
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Display settings
          const _SectionHeader(title: 'Display \u0026 Alerts'),
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  value: provider.isDarkMode,
                  onChanged: provider.setDarkMode,
                  activeTrackColor: AppColors.primary,
                  title: Text('Dark Mode',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                  subtitle: Text('Night monitoring mode',
                      style: GoogleFonts.inter(fontSize: 12)),
                  secondary: Icon(
                      provider.isDarkMode
                          ? Icons.dark_mode
                          : Icons.light_mode,
                      color: AppColors.primary),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile.adaptive(
                  value: provider.soundEnabled,
                  onChanged: provider.setSoundEnabled,
                  activeTrackColor: AppColors.primary,
                  title: Text('Sound Alarms',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                  subtitle: Text('Audible alarm on threshold breach',
                      style: GoogleFonts.inter(fontSize: 12)),
                  secondary: Icon(
                      provider.soundEnabled
                          ? Icons.volume_up
                          : Icons.volume_off,
                      color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Debug Serial Monitor
          const _SectionHeader(title: 'Debug & Diagnostics'),
          Card(
            child: ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.terminal, color: AppColors.info, size: 20),
              ),
              title: Text('Serial Monitor',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              subtitle: Text('View raw data from Arduino',
                  style: GoogleFonts.inter(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DebugSerialScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // Temperature thresholds
          const _SectionHeader(title: 'Temperature Thresholds (°C)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _ThresholdField(
                        ctrl: _tempMinCtrl, label: 'Min Temp'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ThresholdField(
                        ctrl: _tempMaxCtrl, label: 'Max Temp'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Heart rate thresholds
          const _SectionHeader(title: 'Heart Rate Thresholds (BPM)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                      child: _ThresholdField(ctrl: _hrMinCtrl, label: 'Min HR')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _ThresholdField(ctrl: _hrMaxCtrl, label: 'Max HR')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Humidity thresholds
          const _SectionHeader(title: 'Humidity Thresholds (%)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                      child: _ThresholdField(
                          ctrl: _humMinCtrl, label: 'Min Humidity')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _ThresholdField(
                          ctrl: _humMaxCtrl, label: 'Max Humidity')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Bilirubin threshold
          const _SectionHeader(title: 'Bilirubin Max (mg/dL)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _ThresholdField(ctrl: _bilMaxCtrl, label: 'Max Bilirubin'),
            ),
          ),
          const SizedBox(height: 24),

          // Save button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: Text('Save Thresholds',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700, fontSize: 15)),
          ),

          const SizedBox(height: 24),
          // App info
          Center(
            child: Text('BabyShield v1.0.0 · Smart Incubator Monitor',
                style: GoogleFonts.inter(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight)),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title.toUpperCase(),
          style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: AppColors.primary)),
    );
  }
}

class _ThresholdField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  const _ThresholdField({required this.ctrl, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: GoogleFonts.inter(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(fontSize: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Required';
        if (double.tryParse(v) == null) return 'Invalid number';
        return null;
      },
    );
  }
}

