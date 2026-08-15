// lib/ui/widgets/vitals_card.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';

class VitalsCard extends StatefulWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;
  final Color? statusColor;
  final String? statusText;

  const VitalsCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
    this.statusColor,
    this.statusText,
  });

  @override
  State<VitalsCard> createState() => _VitalsCardState();
}

class _VitalsCardState extends State<VitalsCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _flashController;
  late Animation<double> _flash;

  @override
  void initState() {
    super.initState();
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _flash = CurvedAnimation(parent: _flashController, curve: Curves.easeInOut);
    _updateFlash();
  }

  @override
  void didUpdateWidget(VitalsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateFlash();
  }

  void _updateFlash() {
    final isAlarm = widget.statusColor == AppColors.danger ||
        widget.statusColor == AppColors.warning;
    if (isAlarm && !_flashController.isAnimating) {
      _flashController.repeat(reverse: true);
    } else if (!isAlarm && _flashController.isAnimating) {
      _flashController.stop();
      _flashController.value = 0;
    }
  }

  @override
  void dispose() {
    _flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAlarm = widget.statusColor == AppColors.danger ||
        widget.statusColor == AppColors.warning;
    final isCritical = widget.statusColor == AppColors.danger;

    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) {
        final flashValue = isAlarm ? _flash.value : 0.0;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: isAlarm
                ? Color.lerp(
                    isDark ? AppColors.cardDark : AppColors.cardLight,
                    widget.statusColor!.withValues(alpha: 0.12),
                    flashValue,
                  )
                : (isDark ? AppColors.cardDark : AppColors.cardLight),
            border: isAlarm
                ? Border.all(
                    color: widget.statusColor!
                        .withValues(alpha: 0.6 + flashValue * 0.4),
                    width: 2)
                : Border.all(
                    color:
                        isDark ? AppColors.dividerDark : AppColors.dividerLight,
                    width: 1),
            boxShadow: [
              BoxShadow(
                color: isAlarm
                    ? widget.statusColor!
                        .withValues(alpha: 0.15 + flashValue * 0.2)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: isAlarm ? 16 + flashValue * 8 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding:
              const EdgeInsets.all(12), // Reduced padding string from 18 to 12
          child: child,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // Wrap tightly instead of filling space
        children: [
          // Icon + status row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Icon container — pulses during alarm
              AnimatedBuilder(
                animation: _flash,
                builder: (context, child) {
                  final flashValue = isAlarm ? _flash.value : 0.0;
                  return Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isAlarm
                          ? Color.lerp(
                              widget.color.withValues(alpha: 0.15),
                              widget.statusColor!.withValues(alpha: 0.35),
                              flashValue,
                            )
                          : widget.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isAlarm
                          ? (isCritical
                              ? Icons.warning_rounded
                              : Icons.error_outline)
                          : widget.icon,
                      color: isAlarm
                          ? Color.lerp(
                              widget.color, widget.statusColor!, flashValue)
                          : widget.color,
                      size: 22,
                    ),
                  );
                },
              ),
              if (widget.statusColor != null && widget.statusText != null)
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: widget.statusColor!.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    margin: const EdgeInsets.only(left: 8),
                    child: Text(
                      widget.statusText!,
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: widget.statusColor,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(
              height:
                  8), // Replaced spacer with smaller fixed sizing for compactness
          // Value
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(widget.value,
                    style: GoogleFonts.inter(
                        fontSize: widget.value.length > 4 ? 20 : 28,
                        fontWeight: FontWeight.w800,
                        color: widget.statusColor ??
                            (isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight),
                        height: 1),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(widget.unit,
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight)),
              ),
            ],
          ),
          const SizedBox(height: 2),
          // Label
          Text(widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight)),
        ],
      ),
    );
  }
}
