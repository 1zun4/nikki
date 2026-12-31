import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// @agent gemini-4-neon
class BabyWeightChart extends StatelessWidget {
  final List<FlSpot> trendSpots;
  final List<FlSpot> rawSpots;
  final double? goalY;

  const BabyWeightChart({
    super.key,
    required this.trendSpots,
    this.rawSpots = const [],
    this.goalY,
  });

  @override
  Widget build(BuildContext context) {
    if (trendSpots.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final allY = [
      for (final s in trendSpots) s.y,
      for (final s in rawSpots) s.y,
      if (goalY != null) goalY!,
    ];
    final minVal = allY.reduce(math.min);
    final maxVal = allY.reduce(math.max);
    final pad = math.max(0.5, (maxVal - minVal) * 0.15);
    final latest = trendSpots.last;

    return LineChart(
      LineChartData(
        minY: minVal - pad,
        maxY: maxVal + pad,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        extraLinesData: goalY == null
            ? null
            : ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: goalY!,
                    color: theme.colorScheme.secondary.withValues(alpha: 0.6),
                    strokeWidth: 1.5,
                    dashArray: const [6, 4],
                  ),
                ],
              ),
        lineBarsData: [
          if (rawSpots.isNotEmpty)
            LineChartBarData(
              spots: rawSpots,
              barWidth: 0,
              color: theme.colorScheme.tertiary,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                  radius: 2.5,
                  color: theme.colorScheme.tertiary.withValues(alpha: 0.45),
                  strokeWidth: 0,
                ),
              ),
            ),
          LineChartBarData(
            spots: trendSpots,
            isCurved: trendSpots.length > 2,
            preventCurveOverShooting: true,
            color: theme.colorScheme.primary,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: theme.colorScheme.primary.withValues(alpha: 0.22),
            ),
          ),
          LineChartBarData(
            spots: [latest],
            barWidth: 0,
            dotData: FlDotData(
              show: true,
              getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                radius: 6,
                color: theme.colorScheme.tertiary,
                strokeWidth: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
