// lib/ui/screens/history_screen.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/sensor_data.dart';
import '../../providers/incubator_provider.dart';

enum _TimeRange { h24, d7, d30 }
enum _Param { temp, hr, humidity, bilirubin }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _TimeRange _range = _TimeRange.h24;
  _Param _param = _Param.temp;
  List<SensorData> _data = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final provider = context.read<IncubatorProvider>();
    final now = DateTime.now();
    final from = switch (_range) {
      _TimeRange.h24 => now.subtract(const Duration(hours: 24)),
      _TimeRange.d7 => now.subtract(const Duration(days: 7)),
      _TimeRange.d30 => now.subtract(const Duration(days: 30)),
    };
    _data = await provider.getHistory(from, now);
    setState(() => _loading = false);
  }

  String get _paramLabel => switch (_param) {
        _Param.temp => 'Temperature (°C)',
        _Param.hr => 'Heart Rate (BPM)',
        _Param.humidity => 'Humidity (%)',
        _Param.bilirubin => 'Bilirubin (mg/dL)',
      };

  Color get _paramColor => switch (_param) {
        _Param.temp => AppColors.tempColor,
        _Param.hr => AppColors.heartColor,
        _Param.humidity => AppColors.humColor,
        _Param.bilirubin => AppColors.bilColor,
      };

  double _getValue(SensorData d) => switch (_param) {
        _Param.temp => d.temperature,
        _Param.hr => d.heartRate,
        _Param.humidity => d.humidity,
        _Param.bilirubin => d.bilirubin,
      };

  List<FlSpot> get _spots {
    if (_data.isEmpty) return [];
    final first = _data.first.timestamp.millisecondsSinceEpoch.toDouble();
    return _data
        .map((d) => FlSpot(
              (d.timestamp.millisecondsSinceEpoch - first) / 60000,
              _getValue(d),
            ))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Time range selector
        _buildChips(
          items: {
            _TimeRange.h24: '24h',
            _TimeRange.d7: '7 days',
            _TimeRange.d30: '30 days',
          },
          selected: _range,
          onSelect: (v) {
            setState(() => _range = v);
            _loadData();
          },
        ),
        const SizedBox(height: 12),

        // Parameter selector
        _buildChips(
          items: {
            _Param.temp: '🌡 Temp',
            _Param.hr: '❤️ HR',
            _Param.humidity: '💧 Humidity',
            _Param.bilirubin: '☀️ Bilirubin',
          },
          selected: _param,
          onSelect: (v) => setState(() => _param = v),
        ),
        const SizedBox(height: 16),

        // Chart card
        Container(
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
              Text(_paramLabel,
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _data.isEmpty
                        ? Center(
                            child: Text('No data for this period',
                                style: GoogleFonts.inter(
                                    color: isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondaryLight)))
                        : LineChart(
                            LineChartData(
                              gridData: FlGridData(
                                show: true,
                                getDrawingHorizontalLine: (_) => FlLine(
                                    color: isDark
                                        ? Colors.white10
                                        : Colors.black.withValues(alpha: 0.07),
                                    strokeWidth: 1),
                                getDrawingVerticalLine: (_) => FlLine(
                                    color: isDark
                                        ? Colors.white10
                                        : Colors.black.withValues(alpha: 0.07),
                                    strokeWidth: 1),
                              ),
                              titlesData: FlTitlesData(
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 30,
                                    getTitlesWidget: (v, _) => Text(
                                        '${v.toInt()}m',
                                        style: GoogleFonts.inter(
                                            fontSize: 9,
                                            color: isDark
                                                ? AppColors.textSecondaryDark
                                                : AppColors.textSecondaryLight)),
                                  ),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 40,
                                    getTitlesWidget: (v, _) => Text(
                                        v.toStringAsFixed(1),
                                        style: GoogleFonts.inter(
                                            fontSize: 9,
                                            color: isDark
                                                ? AppColors.textSecondaryDark
                                                : AppColors.textSecondaryLight)),
                                  ),
                                ),
                                topTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(
                                    sideTitles:
                                        SideTitles(showTitles: false)),
                              ),
                              borderData: FlBorderData(show: false),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: _spots,
                                  isCurved: true,
                                  color: _paramColor,
                                  barWidth: 2,
                                  dotData: const FlDotData(show: false),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    color: _paramColor.withValues(alpha: 0.1),
                                  ),
                                ),
                              ],
                            ),
                          ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Data table
        if (_data.isNotEmpty) ...[
          Text('Reading Log',
              style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 8),
          ..._data.reversed.take(50).map(
                (d) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: isDark
                            ? AppColors.dividerDark
                            : AppColors.dividerLight),
                  ),
                  child: Row(
                    children: [
                      Text(
                          DateFormat('HH:mm:ss').format(d.timestamp),
                          style: GoogleFonts.inter(
                              fontSize: 11,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight)),
                      const Spacer(),
                      Text(
                          '${_getValue(d).toStringAsFixed(1)} ${_unitFor(_param)}',
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: _paramColor)),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }

  String _unitFor(_Param p) => switch (p) {
        _Param.temp => '°C',
        _Param.hr => 'BPM',
        _Param.humidity => '%',
        _Param.bilirubin => 'mg/dL',
      };

  Widget _buildChips<T>({
    required Map<T, String> items,
    required T selected,
    required ValueChanged<T> onSelect,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.entries
            .map(
              (e) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(e.value,
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600, fontSize: 12)),
                  selected: selected == e.key,
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  checkmarkColor: AppColors.primary,
                  labelStyle: TextStyle(
                      color: selected == e.key
                          ? AppColors.primary
                          : null),
                  onSelected: (_) => onSelect(e.key),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

