// lib/ui/widgets/ecg_waveform.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';

class ECGWaveformWidget extends StatefulWidget {
  final List<double> buffer;
  const ECGWaveformWidget({super.key, required this.buffer});
  @override
  State<ECGWaveformWidget> createState() => _ECGWaveformWidgetState();
}

class _ECGWaveformWidgetState extends State<ECGWaveformWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.ecgColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.monitor_heart_outlined,
                    color: AppColors.ecgColor, size: 20),
              ),
              const SizedBox(width: 10),
              Text('ECG Waveform',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.ecgColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('LIVE',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ecgColor)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: AnimatedBuilder(
              animation: _scanController,
              builder: (context, _) => CustomPaint(
                painter: _ECGPainter(
                  samples: widget.buffer,
                  progress: _scanController.value,
                  lineColor: AppColors.ecgColor,
                  gridColor:
                      isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                  scanColor: AppColors.ecgColor.withValues(alpha: 0.4),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ECGPainter extends CustomPainter {
  final List<double> samples;
  final double progress;
  final Color lineColor;
  final Color gridColor;
  final Color scanColor;

  _ECGPainter({
    required this.samples,
    required this.progress,
    required this.lineColor,
    required this.gridColor,
    required this.scanColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Grid
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.5;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var i = 0; i <= 8; i++) {
      final x = size.width * i / 8;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    if (samples.isEmpty) return;

    // Normalize samples (0–1023 → height)
    final minVal = samples.reduce(min);
    final maxVal = samples.reduce(max);
    final range = (maxVal - minVal).abs();
    double norm(double v) =>
        range == 0 ? 0.5 : 1 - ((v - minVal) / range).clamp(0.0, 1.0);

    // Scan-line gradient erase for moving effect
    final scanX = size.width * progress;
    final scanPaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.transparent, scanColor],
        stops: const [0.6, 1.0],
      ).createShader(Rect.fromLTWH(scanX - 40, 0, 40, size.height));
    canvas.drawRect(
        Rect.fromLTWH(max(0, scanX - 40), 0, 40, size.height), scanPaint);

    // ECG line
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final n = samples.length;
    for (var i = 0; i < n; i++) {
      final x = size.width * i / n;
      final y = norm(samples[i]) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, linePaint);

    // Glowing dot at scan head
    final dotPaint = Paint()..color = lineColor;
    final headIdx = (progress * n).toInt().clamp(0, n - 1);
    final headY = norm(samples[headIdx]) * size.height;
    canvas.drawCircle(Offset(scanX, headY), 4, dotPaint);
    canvas.drawCircle(
        Offset(scanX, headY), 8, dotPaint..color = lineColor.withValues(alpha: 0.3));
  }

  @override
  bool shouldRepaint(_ECGPainter old) =>
      old.progress != progress || old.samples != samples;
}

