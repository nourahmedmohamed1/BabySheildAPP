// lib/ui/widgets/alarm_banner.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/alarm_event.dart';
import '../../providers/incubator_provider.dart';

class AlarmBanner extends StatefulWidget {
  final List<AlarmEvent> alarms;
  const AlarmBanner({super.key, required this.alarms});
  @override
  State<AlarmBanner> createState() => _AlarmBannerState();
}

class _AlarmBannerState extends State<AlarmBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _blinkController;
  late Animation<double> _blink;

  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _blink = CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _blinkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.alarms.isEmpty) return const SizedBox.shrink();

    final hasCritical = widget.alarms.any((a) => a.isCritical);
    final baseColor = hasCritical ? AppColors.danger : AppColors.warning;

    return AnimatedBuilder(
      animation: _blink,
      builder: (context, child) => Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              baseColor.withValues(alpha: 0.85 + _blink.value * 0.15),
              baseColor.withValues(alpha: 0.7 + _blink.value * 0.15),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: baseColor.withValues(alpha: 0.4 + _blink.value * 0.2),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasCritical ? Icons.emergency : Icons.warning_amber_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                hasCritical ? '🚨 CRITICAL ALARM' : '⚠️  WARNING',
                style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14),
              ),
              const Spacer(),
              // Dismiss / Mute button — stops alarm sound without closing app
              GestureDetector(
                onTap: () {
                  context.read<IncubatorProvider>().acknowledgeAlarms();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.volume_off, color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                      Text('MUTE',
                          style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...widget.alarms.take(3).map((a) => Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('• ${a.message}',
                    style: GoogleFonts.inter(
                        color: Colors.white, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              )),
          if (widget.alarms.length > 3)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                  '+ ${widget.alarms.length - 3} more alert${widget.alarms.length - 3 > 1 ? "s" : ""}',
                  style: GoogleFonts.inter(
                      color: Colors.white70,
                      fontSize: 11,
                      fontStyle: FontStyle.italic)),
            ),
        ],
      ),
    );
  }
}
