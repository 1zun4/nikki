// SPDX-FileCopyrightText: 2026 Alice Lorido "yakissa" <alice@lori.do>
// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class BabyMainChartGraph extends StatelessWidget {
  final List<FlSpot> spots;
  final List<FlSpot> rawSpots;

  final double? nowX;
  final double? nowY;
  final double? referenceY;
  final double? minY;
  final double? maxY;
  final double? maxX;
  final bool showNowLine;
  final double nowDotRadius;
  final String? semanticsLabel;

  BabyMainChartGraph({
    required this.spots,
    this.rawSpots = const [],
    this.nowX,
    this.nowY,
    this.referenceY,
    this.minY,
    this.maxY,
    this.maxX,
    this.showNowLine = true,
    this.nowDotRadius = 8,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (spots.isEmpty) {
      return const SizedBox.shrink();
    }

    final effectiveMinY =
        minY ?? spots.map((e) => e.y).reduce((a, b) => a < b ? a : b) * 0.75;

    final area = BarAreaData(
      show: true,
      color: theme.colorScheme.primary.withValues(alpha: 0.3),
    );
    final chart = LineChart(
      LineChartData(
        minY: effectiveMinY,
        maxY: maxY,
        maxX: maxX,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: _titlesData(),
        lineTouchData: LineTouchData(enabled: false),
        extraLinesData: _extraLines(theme),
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
                  color: theme.colorScheme.tertiary.withValues(alpha: 0.55),
                  strokeWidth: 0,
                ),
              ),
            ),
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: rawSpots.isNotEmpty,
            color: theme.colorScheme.primary,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: area,
          ),
          if (maxX case final end? when end > spots.last.x)
            LineChartBarData(
              spots: [spots.last, FlSpot(end, spots.last.y)],
              color: Colors.transparent,
              barWidth: 0,
              dotData: const FlDotData(show: false),
              belowBarData: area,
            ),
          if (nowX != null) _nowDotBar(theme),
        ],
      ),
    );
    if (semanticsLabel == null) return chart;
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: chart,
    );
  }

  ExtraLinesData? _extraLines(ThemeData theme) {
    final hasVertical = showNowLine && nowX != null;
    final hasHorizontal = referenceY != null;
    if (!hasVertical && !hasHorizontal) return null;

    return ExtraLinesData(
      verticalLines: [
        if (hasVertical)
          VerticalLine(
            x: nowX!,
            color: theme.colorScheme.tertiary,
            strokeWidth: 2,
            dashArray: [6, 4],
          ),
      ],
      horizontalLines: [
        if (hasHorizontal)
          HorizontalLine(
            y: referenceY!,
            color: theme.colorScheme.outline,
            strokeWidth: 1.5,
            dashArray: const [6, 4],
          ),
      ],
    );
  }

  LineChartBarData _nowDotBar(ThemeData theme) {
    return LineChartBarData(
      spots: [FlSpot(nowX!, nowY ?? 0)],
      barWidth: 0,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
          radius: nowDotRadius,
          color: theme.colorScheme.tertiary,
        ),
      ),
    );
  }

  FlTitlesData _titlesData() => FlTitlesData(
        show: true,
        bottomTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      );
}
