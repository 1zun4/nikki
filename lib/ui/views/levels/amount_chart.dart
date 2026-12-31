import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/chart.dart';

/// @agent claude-opus-5-6
class AmountLine {
  final List<FlSpot> low;
  final List<FlSpot> high;
  final bool isDashed;

  const AmountLine({
    required this.low,
    required this.high,
    this.isDashed = false,
  });

  const AmountLine.single(List<FlSpot> spots)
      : low = const [],
        high = spots,
        isDashed = false;

  bool get isBand => low.isNotEmpty;
}

/// @agent claude-opus-5-6
class AmountChart extends StatelessWidget {
  final List<AmountLine> lines;
  final double maxX;
  final double? nowX;
  final String Function(double x)? dateOf;
  final String Function(double x)? momentOf;
  final String Function(double low, double high)? amountOf;
  final String semanticsLabel;

  const AmountChart({
    super.key,
    required this.lines,
    required this.maxX,
    this.nowX,
    this.dateOf,
    this.momentOf,
    this.amountOf,
    required this.semanticsLabel,
  });

  bool get _isSmall => dateOf == null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final highest = [
      for (final line in lines)
        for (final spot in line.high) spot.y,
    ].fold(0.0, math.max);
    final axis = roundedAxis(
      0,
      highest > 0 ? highest : 1,
      clampMinZero: true,
      minInterval: 0,
    );
    final textScale =
        math.min(MediaQuery.textScalerOf(context).scale(10) / 10, 1.3);
    final isNarrow = textScale > 1.1 || MediaQuery.sizeOf(context).width < 400;
    final bars = <(AmountLine, bool)>[
      for (final line in lines) ...[
        if (line.isBand) (line, false),
        (line, true),
      ],
    ];

    Text label(String text) => Text(
          text,
          style: theme.textTheme.labelSmall,
          textScaler: TextScaler.linear(textScale),
        );
    const hidden = AxisTitles(sideTitles: SideTitles(showTitles: false));

    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: LineChart(
        duration: Duration.zero,
        LineChartData(
          minX: 0,
          maxX: maxX,
          minY: 0,
          maxY: axis.maxY,
          clipData: const FlClipData.all(),
          gridData: FlGridData(
            show: !_isSmall,
            drawVerticalLine: false,
            horizontalInterval: axis.interval,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colorScheme.outlineVariant,
              strokeWidth: 0.5,
              dashArray: const [6, 4],
            ),
          ),
          borderData: FlBorderData(
            show: !_isSmall,
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          titlesData: _isSmall
              ? const FlTitlesData(show: false)
              : FlTitlesData(
                  topTitles: hidden,
                  rightTitles: hidden,
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44 * textScale,
                      interval: axis.interval,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        child: label(localizedNumber(value)),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28 * textScale,
                      interval: maxX / (isNarrow ? 2 : 3),
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        key: ValueKey(dateOf!(value)),
                        meta: meta,
                        fitInside: SideTitleFitInsideData.fromTitleMeta(
                          meta,
                          distanceFromEdge: 0,
                        ),
                        child: label(dateOf!(value)),
                      ),
                    ),
                  ),
                ),
          extraLinesData: nowX == null
              ? null
              : ExtraLinesData(
                  verticalLines: [
                    VerticalLine(
                      x: nowX!,
                      color: colorScheme.tertiary,
                      strokeWidth: 2,
                      dashArray: const [6, 4],
                      label: VerticalLineLabel(
                        show: !_isSmall,
                        alignment: nowX! > maxX / 2
                            ? Alignment.topLeft
                            : Alignment.topRight,
                        labelResolver: (_) => t.curveNow,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: colorScheme.tertiary),
                      ),
                    ),
                  ],
                ),
          lineBarsData: [
            for (final (line, isHigh) in bars)
              LineChartBarData(
                spots: isHigh ? line.high : line.low,
                color: colorScheme.primary,
                barWidth: line.isBand ? 1.5 : 2.5,
                dashArray: line.isDashed ? const [6, 4] : null,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: !line.isBand && !line.isDashed,
                  color: colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
          ],
          betweenBarsData: [
            for (final (index, (line, isHigh)) in bars.indexed)
              if (isHigh && line.isBand)
                BetweenBarsData(
                  fromIndex: index - 1,
                  toIndex: index,
                  color: colorScheme.primary
                      .withValues(alpha: line.isDashed ? 0.12 : 0.3),
                ),
          ],
          lineTouchData: LineTouchData(
            enabled: momentOf != null,
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => colorScheme.tertiaryContainer,
              getTooltipItems: (touched) => [
                for (final (index, spot) in touched.indexed)
                  index > 0
                      ? null
                      : LineTooltipItem(
                          _tooltip(touched, bars[spot.barIndex].$1, bars),
                          (theme.textTheme.bodySmall ?? const TextStyle())
                              .copyWith(color: colorScheme.onTertiaryContainer),
                        ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _tooltip(
    List<LineBarSpot> touched,
    AmountLine line,
    List<(AmountLine, bool)> bars,
  ) {
    final amounts = [
      for (final spot in touched)
        if (bars[spot.barIndex].$1 == line) spot.y,
    ];
    return '${momentOf!(touched.first.x)}\n'
        '${amountOf!(amounts.min, amounts.max)}';
  }
}
