import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:kelompok_strava_uas_moprog/core/theme/styles.dart';
import 'package:kelompok_strava_uas_moprog/features/record/models/recorded_activity_model.dart';

/// Formats a pace in minutes/km as `M:SS /km`.
String formatPaceMinPerKm(double pace) {
  if (pace <= 0 || pace.isNaN || pace.isInfinite) return '--:-- /km';
  final totalSeconds = (pace * 60).round();
  final mins = totalSeconds ~/ 60;
  final secs = totalSeconds % 60;
  return '$mins:${secs.toString().padLeft(2, '0')} /km';
}

/// Formats a [Duration] as `MM:SS` or `H:MM:SS`.
String formatDurationClock(Duration d) {
  final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

/// Renders Workout Analysis (laps) and interactive Pace, Power, Cadence & Elevation charts.
class ActivityAnalysisChartsSection extends StatelessWidget {
  static const double minDetailedChartDistanceKm = 0.05;

  final RecordedActivityModel activity;

  const ActivityAnalysisChartsSection({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final points = activity.routePoints;
    final hasLaps = activity.laps.isNotEmpty;
    final hasPoints = points.length >= 2;
    final hasEnoughDistanceForCharts =
        activity.distanceKm >= minDetailedChartDistanceKm;

    if (!hasLaps && !hasPoints) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasLaps) ...[
          _WorkoutAnalysisCard(activity: activity),
          const SizedBox(height: 16),
        ],
        if (hasPoints && !hasEnoughDistanceForCharts) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: Styles.cardDecoration(radius: Radii.card),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Styles.primaryLight,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'More distance needed for detailed charts',
                        style: TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Walk or run at least 50 m to unlock detailed Pace, Power, and Cadence charts.',
                        style: TextStyle(
                          color: Styles.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (hasPoints && hasEnoughDistanceForCharts && !activity.hidePace) ...[
          _InteractiveTelemetryChartCard(
            title: 'Pace',
            unitLabel: 'min/km',
            lineColor: Styles.primaryLight,
            points: points,
            valueExtractor: (p) => p.paceMinPerKm,
            tooltipFormatter: (p) =>
                '${p.distanceKm.toStringAsFixed(2)} km • ${formatPaceMinPerKm(p.paceMinPerKm)}',
            metrics: [
              _ChartMetricRow(
                label: 'Avg pace',
                value: formatPaceMinPerKm(activity.avgPaceMinPerKm),
              ),
              _ChartMetricRow(
                label: 'Moving time',
                value: formatDurationClock(activity.movingTime),
              ),
              _ChartMetricRow(
                label: 'Avg elapsed pace',
                value: formatPaceMinPerKm(activity.avgElapsedPaceMinPerKm),
              ),
              _ChartMetricRow(
                label: 'Elapsed time',
                value: formatDurationClock(activity.elapsedTime),
              ),
              _ChartMetricRow(
                label: 'Fastest split',
                value: formatPaceMinPerKm(activity.fastestSplitMinPerKm),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (hasPoints && hasEnoughDistanceForCharts) ...[
          _InteractiveTelemetryChartCard(
            title: 'Power',
            unitLabel: 'W',
            lineColor: Styles.secondary,
            points: points,
            valueExtractor: (p) => p.powerWatts,
            tooltipFormatter: (p) =>
                '${p.distanceKm.toStringAsFixed(2)} km • ${p.powerWatts.round()} W',
            metrics: [
              _ChartMetricRow(
                label: 'Avg power',
                value: '${activity.avgPowerWatts} W',
              ),
              _ChartMetricRow(
                label: 'Total work',
                value: '${activity.totalWorkKj} kJ',
              ),
              _ChartMetricRow(
                label: 'Max power',
                value: '${activity.maxPowerWatts} W',
              ),
              _ChartMetricRow(
                label: 'Weighted avg power',
                value: '${activity.weightedAvgPowerWatts} W',
              ),
              _ChartMetricRow(
                label: 'Training load',
                value: '${activity.trainingLoad}',
              ),
              _ChartMetricRow(
                label: 'Intensity',
                value: '${activity.intensityPercent}%',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InteractiveTelemetryChartCard(
            title: 'Cadence',
            unitLabel: 'spm',
            lineColor: Styles.accent,
            points: points,
            valueExtractor: (p) => p.cadenceSpm.toDouble(),
            tooltipFormatter: (p) =>
                '${p.distanceKm.toStringAsFixed(2)} km • ${p.cadenceSpm} spm',
            metrics: [
              _ChartMetricRow(
                label: 'Avg Cadence',
                value: '${activity.avgCadenceSpm} spm',
              ),
              _ChartMetricRow(
                label: 'Max Cadence',
                value: '${activity.maxCadenceSpm} spm',
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (hasPoints) ...[
          _InteractiveTelemetryChartCard(
            title: 'Elevation',
            unitLabel: 'm',
            lineColor: Styles.success,
            points: points,
            valueExtractor: (p) => p.elevationM,
            tooltipFormatter: (p) =>
                '${p.distanceKm.toStringAsFixed(2)} km • ${p.elevationM.round()} m',
            metrics: [
              _ChartMetricRow(
                label: 'Elevation gain',
                value: '${activity.elevationGainM.round()} m',
              ),
              _ChartMetricRow(
                label: 'Max elevation',
                value: '${activity.maxElevationM.round()} m',
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _WorkoutAnalysisCard extends StatelessWidget {
  final RecordedActivityModel activity;

  const _WorkoutAnalysisCard({required this.activity});

  @override
  Widget build(BuildContext context) {
    final laps = activity.laps;
    return Container(
      decoration: Styles.cardDecoration(radius: Radii.card),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          onTap: () => _showLapBreakdownSheet(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Workout Analysis',
                        style: TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${laps.length} laps',
                      style: const TextStyle(
                        color: Styles.primaryLight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Styles.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 130,
                  child: BarChart(
                    BarChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) =>
                            const FlLine(color: Styles.divider, strokeWidth: 1),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) => Text(
                              'L${val.toInt() + 1}',
                              style: const TextStyle(
                                color: Styles.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < laps.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: laps[i].distanceKm,
                                color: Styles.primaryLight,
                                width: 18,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tap to inspect full lap distances and split times',
                  style: TextStyle(color: Styles.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLapBreakdownSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Styles.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Workout Analysis • Laps',
                        style: TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Styles.textSecondary,
                      ),
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final lap in activity.laps)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: Styles.surfaceHighlight,
                      child: Text(
                        '${lap.lapNumber}',
                        style: const TextStyle(
                          color: Styles.primaryLight,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      '${lap.distanceKm.toStringAsFixed(2)} km',
                      style: const TextStyle(
                        color: Styles.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Pace ${formatPaceMinPerKm(lap.avgPaceMinPerKm)}',
                      style: const TextStyle(
                        color: Styles.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Text(
                      formatDurationClock(lap.duration),
                      style: const TextStyle(
                        color: Styles.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InteractiveTelemetryChartCard extends StatefulWidget {
  final String title;
  final String unitLabel;
  final Color lineColor;
  final List<TrackPoint> points;
  final double Function(TrackPoint) valueExtractor;
  final String Function(TrackPoint) tooltipFormatter;
  final List<_ChartMetricRow> metrics;

  const _InteractiveTelemetryChartCard({
    required this.title,
    required this.unitLabel,
    required this.lineColor,
    required this.points,
    required this.valueExtractor,
    required this.tooltipFormatter,
    required this.metrics,
  });

  @override
  State<_InteractiveTelemetryChartCard> createState() =>
      _InteractiveTelemetryChartCardState();
}

class _InteractiveTelemetryChartCardState
    extends State<_InteractiveTelemetryChartCard> {
  String? _touchedInfo;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (final p in widget.points)
        FlSpot(p.distanceKm, widget.valueExtractor(p)),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: Styles.cardDecoration(radius: Radii.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  color: Styles.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                _touchedInfo ?? 'Drag chart to inspect (${widget.unitLabel})',
                style: const TextStyle(
                  color: Styles.primaryLight,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: Styles.divider, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 38,
                      getTitlesWidget: (val, _) => Text(
                        val.toStringAsFixed(0),
                        style: const TextStyle(
                          color: Styles.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) => Text(
                        '${val.toStringAsFixed(1)} km',
                        style: const TextStyle(
                          color: Styles.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  enabled: true,
                  handleBuiltInTouches: true,
                  touchCallback: (event, response) {
                    final spot = response?.lineBarSpots?.firstOrNull;
                    if (spot != null &&
                        spot.spotIndex >= 0 &&
                        spot.spotIndex < widget.points.length) {
                      final point = widget.points[spot.spotIndex];
                      setState(() {
                        _touchedInfo = widget.tooltipFormatter(point);
                      });
                    }
                  },
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => Styles.surfaceElevated,
                    getTooltipItems: (touchedSpots) => touchedSpots.map((s) {
                      final idx = s.spotIndex.clamp(
                        0,
                        widget.points.length - 1,
                      );
                      return LineTooltipItem(
                        widget.tooltipFormatter(widget.points[idx]),
                        const TextStyle(
                          color: Styles.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: widget.lineColor,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: widget.lineColor.withValues(alpha: 0.16),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: Styles.divider),
          for (final metric in widget.metrics)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    metric.label,
                    style: const TextStyle(
                      color: Styles.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    metric.value,
                    style: const TextStyle(
                      color: Styles.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ChartMetricRow {
  final String label;
  final String value;
  const _ChartMetricRow({required this.label, required this.value});
}
