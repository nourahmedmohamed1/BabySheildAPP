// lib/ui/screens/connection_choice_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/incubator_provider.dart';
import 'bluetooth_scan_screen.dart';
import 'dashboard_screen.dart';
import 'wifi_connect_screen.dart';

class ConnectionChoiceScreen extends StatefulWidget {
  const ConnectionChoiceScreen({super.key});
  @override
  State<ConnectionChoiceScreen> createState() => _ConnectionChoiceScreenState();
}

class _ConnectionChoiceScreenState extends State<ConnectionChoiceScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late AnimationController _slideCtrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..forward();
    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..forward();
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _slideCtrl.dispose();
    super.dispose();
  }

  void _goToBluetooth() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BluetoothScanScreen()),
    );
  }

  void _goToWifi() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const WifiConnectScreen()),
    );
  }

  void _startDemo() {
    context.read<IncubatorProvider>().enableDemoMode();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A1628), Color(0xFF0A2040), Color(0xFF0A3060)],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),
                    // Header
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColors.primary, width: 1.5),
                          ),
                          child: const Icon(Icons.monitor_heart,
                              color: AppColors.primary, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('BabyShield',
                                style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5)),
                            Text('Smart Incubator Monitor',
                                style: GoogleFonts.inter(
                                    color: Colors.white54,
                                    fontSize: 12,
                                    letterSpacing: 1.2)),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),
                    Text('Choose Connection',
                        style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5)),
                    const SizedBox(height: 6),
                    Text(
                        'Select how this device will communicate with\nthe incubator hardware.',
                        style: GoogleFonts.inter(
                            color: Colors.white54, fontSize: 13, height: 1.5)),

                    const SizedBox(height: 36),

                    // Option A — Bluetooth
                    _ConnectionCard(
                      icon: Icons.bluetooth_searching_rounded,
                      iconColor: const Color(0xFF4FC3F7),
                      gradientColors: const [
                        Color(0xFF1A2C4A),
                        Color(0xFF152238)
                      ],
                      borderColor: const Color(0xFF4FC3F7),
                      badge: 'OPTION A',
                      title: 'Connect via Bluetooth',
                      description:
                          'Pair with HC-05 (Classic BT) or BLE modules. No network required — works anywhere.',
                      onTap: _goToBluetooth,
                    ),

                    const SizedBox(height: 16),

                    // Option B — Wi-Fi
                    _ConnectionCard(
                      icon: Icons.wifi_rounded,
                      iconColor: const Color(0xFF69F0AE),
                      gradientColors: const [
                        Color(0xFF1A3030),
                        Color(0xFF152628)
                      ],
                      borderColor: const Color(0xFF69F0AE),
                      badge: 'OPTION B',
                      title: 'Connect via Local Wi-Fi',
                      description:
                          'Connect over a shared local network using the incubator\'s IP address. No internet needed.',
                      onTap: _goToWifi,
                    ),

                    const Spacer(),

                    // Demo Mode divider
                    Row(
                      children: [
                        Expanded(
                            child: Divider(
                                color: Colors.white.withValues(alpha: 0.12))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text('or',
                              style: GoogleFonts.inter(
                                  color: Colors.white38, fontSize: 12)),
                        ),
                        Expanded(
                            child: Divider(
                                color: Colors.white.withValues(alpha: 0.12))),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Demo Mode button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFFCC80),
                          side: BorderSide(
                              color: const Color(0xFFFFCC80)
                                  .withValues(alpha: 0.5)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _startDemo,
                        icon: const Icon(Icons.science_outlined),
                        label: Text('Demo Mode  ·  No Hardware Required',
                            style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Reusable Connection Card ──────────────────────────────────────────────────

class _ConnectionCard extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final List<Color> gradientColors;
  final Color borderColor;
  final String badge;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _ConnectionCard({
    required this.icon,
    required this.iconColor,
    required this.gradientColors,
    required this.borderColor,
    required this.badge,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  State<_ConnectionCard> createState() => _ConnectionCardState();
}

class _ConnectionCardState extends State<_ConnectionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: widget.borderColor.withValues(alpha: 0.35), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: widget.iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: widget.iconColor.withValues(alpha: 0.3),
                      width: 1.5),
                ),
                child: Icon(widget.icon, color: widget.iconColor, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: widget.iconColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(widget.badge,
                          style: GoogleFonts.inter(
                              color: widget.iconColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2)),
                    ),
                    const SizedBox(height: 6),
                    Text(widget.title,
                        style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(widget.description,
                        style: GoogleFonts.inter(
                            color: Colors.white54,
                            fontSize: 12,
                            height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded,
                  color: widget.borderColor.withValues(alpha: 0.6), size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
