// lib/ui/widgets/relay_control_panel.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/incubator_provider.dart';

class RelayControlPanel extends StatelessWidget {
  const RelayControlPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();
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
              const Icon(Icons.settings_remote, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('Relay Control',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              const Spacer(),
              // Auto mode toggle
              Row(
                children: [
                  Text('Auto',
                      style: GoogleFonts.inter(
                          fontSize: 12, fontWeight: FontWeight.w600,
                          color: provider.autoRelay
                              ? AppColors.primary
                              : (isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight))),
                  const SizedBox(width: 6),
                  Switch.adaptive(
                    value: provider.autoRelay,
                    activeTrackColor: AppColors.primary,
                    onChanged: provider.setAutoRelay,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _RelayButton(
                  label: 'Heating Lamp',
                  icon: Icons.lightbulb_outline,
                  isOn: provider.lampOn,
                  activeColor: AppColors.bilColor,
                  disabled: provider.autoRelay,
                  onChanged: provider.setLamp,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RelayButton(
                  label: 'Fan / Cooler',
                  icon: Icons.air,
                  isOn: provider.fanOn,
                  activeColor: AppColors.humColor,
                  disabled: provider.autoRelay,
                  onChanged: provider.setFan,
                ),
              ),
            ],
          ),
          if (provider.autoRelay) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_mode,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Auto mode: Lamp activates below ${36.0}°C · turns off above ${37.5}°C',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RelayButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isOn;
  final Color activeColor;
  final bool disabled;
  final ValueChanged<bool> onChanged;

  const _RelayButton({
    required this.label,
    required this.icon,
    required this.isOn,
    required this.activeColor,
    required this.disabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: isOn ? activeColor.withValues(alpha: 0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOn ? activeColor : Colors.grey.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: disabled ? null : () => onChanged(!isOn),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            child: Column(
              children: [
                Icon(icon,
                    color: isOn ? activeColor : Colors.grey, size: 28),
                const SizedBox(height: 6),
                Text(label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isOn ? activeColor : Colors.grey)),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isOn
                        ? activeColor.withValues(alpha: 0.2)
                        : Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(isOn ? 'ON' : 'OFF',
                      style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isOn ? activeColor : Colors.grey)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

