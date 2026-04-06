// lib/ui/screens/bluetooth_scan_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart' as fbs;
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/incubator_provider.dart';
import 'dashboard_screen.dart';

class BluetoothScanScreen extends StatefulWidget {
  const BluetoothScanScreen({super.key});
  @override
  State<BluetoothScanScreen> createState() => _BluetoothScanScreenState();
}

class _BluetoothScanScreenState extends State<BluetoothScanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  bool _connecting = false;
  IncubatorProvider? _provider;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _provider = context.read<IncubatorProvider>();
  }

  @override
  void dispose() {
    _provider?.stopScan();
    _provider?.stopClassicScan();
    _tabCtrl.dispose();
    super.dispose();
  }

  void _navigateToDashboard() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Connect Device',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        actions: [
          TextButton.icon(
            onPressed: () {
              provider.enableDemoMode();
              _navigateToDashboard();
            },
            icon: const Icon(Icons.science_outlined),
            label: const Text('Demo Mode'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.bluetooth_searching,
                    color: Colors.white, size: 32),
                const SizedBox(height: 12),
                Text('Bluetooth Device Search',
                    style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                    'Scan for Classic BT (HC-05) or BLE incubator modules.',
                    style: GoogleFonts.inter(
                        color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),

          // ─── Tab Bar ──────────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.black.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabCtrl,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              labelStyle:
                  GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
              unselectedLabelStyle:
                  GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: '⚡ Classic BT'),
                Tab(text: '📶 BLE'),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Scan button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          provider.isScanning ? Colors.red : AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (provider.isScanning) {
                        if (_tabCtrl.index == 0) {
                          provider.stopClassicScan();
                        } else {
                          provider.stopScan();
                        }
                      } else {
                        if (_tabCtrl.index == 0) {
                          provider.startClassicScan();
                        } else {
                          provider.startScan();
                        }
                      }
                    },
                    icon: Icon(
                        provider.isScanning ? Icons.stop : Icons.search),
                    label: Text(
                        provider.isScanning ? 'Stop Scan' : 'Start Scan',
                        style:
                            GoogleFonts.inter(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),

          if (provider.isScanning) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(color: AppColors.primary),
          ],

          if (_connecting) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 10),
                Text('Connecting…',
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight)),
              ],
            ),
          ],

          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('Nearby Devices',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight)),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // ─── Device lists ─────────────────────────────────────────────
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // Tab 0 — Classic Bluetooth
                _buildClassicBtList(provider, isDark),
                // Tab 1 — BLE
                _buildBleList(provider, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Classic Bluetooth device list ──────────────────────────────────────────

  Widget _buildClassicBtList(IncubatorProvider provider, bool isDark) {
    final devices = provider.classicDevices;
    if (devices.isEmpty) {
      return _emptyState(isDark,
          icon: Icons.bluetooth_disabled,
          msg: 'No Classic BT devices found.\nMake sure HC-05 is powered on and paired.');
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: devices.length,
      itemBuilder: (context, i) {
        final d = devices[i];
        final name = (d.name != null && d.name!.isNotEmpty)
            ? d.name!
            : 'Unknown (${d.address})';
        final isPaired = d.isBonded;
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isPaired ? Icons.bluetooth_connected : Icons.bluetooth,
                color: AppColors.primary,
              ),
            ),
            title: Text(name,
                style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
            subtitle: Row(
              children: [
                Text(d.address,
                    style: GoogleFonts.inter(fontSize: 11)),
                if (isPaired) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.safe.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text('Paired',
                        style: GoogleFonts.inter(
                            fontSize: 9,
                            color: AppColors.safe,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ],
            ),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _connectClassic(provider, d),
          ),
        );
      },
    );
  }

  Future<void> _connectClassic(
      IncubatorProvider provider, fbs.BluetoothDevice device) async {
    await provider.stopClassicScan();
    setState(() => _connecting = true);
    final ok = await provider.connectClassicBt(device);
    if (!mounted) return;
    setState(() => _connecting = false);
    if (ok) {
      _navigateToDashboard();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Connection failed. Make sure HC-05 is ready.'),
            backgroundColor: AppColors.danger),
      );
    }
  }

  // ─── BLE device list ────────────────────────────────────────────────────────

  Widget _buildBleList(IncubatorProvider provider, bool isDark) {
    return StreamBuilder<List<fbp.ScanResult>>(
      stream: provider.scanResults,
      builder: (context, snapshot) {
        final results = snapshot.data ?? [];
        if (results.isEmpty) {
          return _emptyState(isDark,
              icon: Icons.bluetooth_disabled,
              msg: 'No BLE devices found');
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: results.length,
          itemBuilder: (context, i) {
            final r = results[i];
            final name = r.device.platformName.isNotEmpty
                ? r.device.platformName
                : 'Unknown (${r.device.remoteId.str})';
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.bluetooth,
                      color: AppColors.primary),
                ),
                title: Text(name,
                    style:
                        GoogleFonts.inter(fontWeight: FontWeight.w600)),
                subtitle: Text(r.device.remoteId.str,
                    style: GoogleFonts.inter(fontSize: 11)),
                trailing: Text('${r.rssi} dBm',
                    style: GoogleFonts.inter(
                        fontSize: 12, color: AppColors.info)),
                onTap: () async {
                  await provider.stopScan();
                  setState(() => _connecting = true);
                  final ok = await provider.connectToDevice(r.device);
                  if (!mounted) return;
                  setState(() => _connecting = false);
                  if (ok) {
                    _navigateToDashboard();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Connection failed. Retry.'),
                          backgroundColor: AppColors.danger),
                    );
                  }
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _emptyState(bool isDark,
      {required IconData icon, required String msg}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,
              size: 64,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight),
          const SizedBox(height: 16),
          Text(msg,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                  fontSize: 13)),
        ],
      ),
    );
  }
}
