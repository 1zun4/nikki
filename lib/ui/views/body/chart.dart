import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/levels/levels_page/baby_main_chart_graph.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_range_selector.dart';

/// @agent gemini-4-neon
enum BodyChartRange {
  fourWeeks(28),
  twelveWeeks(84),
  sixMonths(182),
  oneYear(365),
  all(null);

  final int? days;

  const BodyChartRange(this.days);

  String get label => switch (this) {
        BodyChartRange.fourWeeks => t.bodyRange4w,
        BodyChartRange.twelveWeeks => t.bodyRange12w,
        BodyChartRange.sixMonths => t.bodyRange6m,
        BodyChartRange.oneYear => t.bodyRange1y,
        BodyChartRange.all => t.allItemsFilter,
      };
}

/// @agent gemini-4-neon
List<T> filterByBodyRange<T>(
  List<T> items,
  BodyChartRange range,
  Date Function(T) dateOf,
) {
  final days = range.days;
  if (days == null || items.isEmpty) return items;
  final cutoff = dateOf(items.last).subtract(Duration(days: days));
  return [
    for (final item in items)
      if (!dateOf(item).isBefore(cutoff)) item,
  ];
}

/// @agent gemini-4-neon
class BodyRangeSelector extends StatelessWidget {
  final BodyChartRange selected;
  final ValueChanged<BodyChartRange> onChanged;

  const BodyRangeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ChartRangeSelector(
          index: selected.index,
          labels: [for (final r in BodyChartRange.values) r.label],
          onIndexChanged: (i) => onChanged(BodyChartRange.values[i]),
        ),
      ),
    );
  }
}

/// @agent gemini-4-neon
enum ChartLineStyle { solid, dashed, dotted, dots }

/// @agent gemini-4-neon
class BodyChartLegend extends StatelessWidget {
  final List<({String label, Color color, ChartLineStyle style})> items;

  const BodyChartLegend({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        for (final item in items)
          Text.rich(
            TextSpan(
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: _LegendSwatch(color: item.color, style: item.style),
                ),
                TextSpan(text: '  ${item.label}', style: style),
              ],
            ),
          ),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _LegendSwatch extends StatelessWidget {
  final Color color;
  final ChartLineStyle style;

  const _LegendSwatch({required this.color, required this.style});

  @override
  Widget build(BuildContext context) => switch (style) {
        ChartLineStyle.solid => SizedBox(
            width: 18,
            height: 3,
            child: ColoredBox(color: color),
          ),
        ChartLineStyle.dashed => SizedBox(
            width: 18,
            height: 3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: ColoredBox(color: color)),
                const SizedBox(width: 3),
                Expanded(child: ColoredBox(color: color)),
              ],
            ),
          ),
        ChartLineStyle.dotted => SizedBox(
            width: 18,
            height: 3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: ColoredBox(color: color)),
                const SizedBox(width: 2),
                Expanded(child: ColoredBox(color: color)),
                const SizedBox(width: 2),
                Expanded(child: ColoredBox(color: color)),
              ],
            ),
          ),
        ChartLineStyle.dots => SizedBox(
            width: 14,
            height: 8,
            child: Center(
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
      };
}

/// @agent gemini-4-neon
class BodyChartSeries {
  final String label;
  final List<FlSpot> spots;
  final Color color;
  final String unit;
  final ChartLineStyle style;
  final bool fillArea;
  final int decimals;

  const BodyChartSeries({
    required this.label,
    required this.spots,
    required this.color,
    this.unit = '',
    this.style = ChartLineStyle.solid,
    this.fillArea = false,
    this.decimals = 1,
  });
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class BodyLineChart extends StatelessWidget {
  final List<BodyChartSeries> series;
  final List<({double y, Color color, ChartLineStyle style})> referenceLines;
  final Date? origin;
  final Date? Function(int barIndex, int week)? weekDateOf;
  final String locale;
  final String semanticsLabel;
  final bool clampMinZero;
  final int? longestGapDays;

  const BodyLineChart({
    super.key,
    required this.series,
    this.referenceLines = const [],
    this.origin,
    this.weekDateOf,
    required this.locale,
    required this.semanticsLabel,
    this.clampMinZero = false,
    this.longestGapDays,
  });

  List<List<FlSpot>> _withoutGaps(List<FlSpot> spots) {
    final longest = longestGapDays;
    if (longest == null) return [spots];
    return [
      ...spots.splitBetween((before, after) => after.x - before.x > longest),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final activeSeries = [
      for (final s in series)
        if (s.spots.isNotEmpty) s,
    ];
    if (activeSeries.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final allY = <double>[
      for (final s in activeSeries)
        for (final p in s.spots) p.y,
      for (final ref in referenceLines) ref.y,
    ];
    final maxX = math.max(
      1.0,
      activeSeries.expand((s) => s.spots).map((p) => p.x).reduce(math.max),
    );
    final rawMinY = allY.reduce(math.min);
    final rawMaxY = allY.reduce(math.max);
    final (:minY, :maxY, :interval) = roundedAxis(
      rawMinY,
      rawMaxY,
      clampMinZero: clampMinZero,
    );
    final yDecimals = interval < 1.0 ? 1 : 0;
    final textScale =
        math.min(MediaQuery.textScalerOf(context).scale(10) / 10, 1.3);
    final isNarrow = textScale > 1.1 || MediaQuery.sizeOf(context).width < 400;
    final xInterval = math.max(1.0, (maxX / (isNarrow ? 2 : 3)).ceilToDouble());
    final longSpan = origin != null && maxX > 300;
    final xDateFormat =
        longSpan ? DateFormat.yMMM(locale) : DateFormat.MMMd(locale);
    final tooltipDateFormat = DateFormat.yMMMd(locale);

    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(right: 14),
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: maxX,
            minY: minY,
            maxY: maxY,
            clipData: const FlClipData.none(),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: interval,
              getDrawingHorizontalLine: (_) => FlLine(
                color: colorScheme.outlineVariant,
                strokeWidth: 0.5,
                dashArray: const [6, 4],
              ),
            ),
            borderData: FlBorderData(
              show: true,
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            titlesData: FlTitlesData(
              topTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44 * textScale,
                  interval: interval,
                  getTitlesWidget: (v, meta) {
                    if (!_isAligned(v, minY, interval)) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        formatDecimal(v, locale, decimals: yDecimals),
                        style: theme.textTheme.labelSmall,
                        textScaler: TextScaler.linear(textScale),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28 * textScale,
                  interval: xInterval,
                  getTitlesWidget: (v, meta) {
                    final isEdge = (v - meta.max).abs() < 1e-6;
                    if (isEdge &&
                        meta.max > 0 &&
                        (meta.max % xInterval) > 0 &&
                        (meta.max % xInterval) < xInterval * 0.9) {
                      return const SizedBox.shrink();
                    }
                    final text = origin != null
                        ? origin!
                            .add(Duration(days: v.round()))
                            .format(xDateFormat)
                        : t.bodyWeekTick(week: v.round());
                    return SideTitleWidget(
                      meta: meta,
                      fitInside: SideTitleFitInsideData.fromTitleMeta(
                        meta,
                        distanceFromEdge: 0,
                      ),
                      child: Text(
                        text,
                        style: theme.textTheme.labelSmall,
                        textScaler: TextScaler.linear(textScale),
                      ),
                    );
                  },
                ),
              ),
            ),
            extraLinesData: referenceLines.isEmpty
                ? null
                : ExtraLinesData(
                    horizontalLines: [
                      for (final ref in referenceLines)
                        HorizontalLine(
                          y: ref.y,
                          color: ref.color.withValues(alpha: 0.75),
                          strokeWidth: 1.5,
                          dashArray: _dashFor(ref.style),
                        ),
                    ],
                  ),
            lineBarsData: [
              for (final s in activeSeries) _barData(s),
            ],
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => colorScheme.tertiaryContainer,
                getTooltipItems: (touchedSpots) => [
                  for (final spot in touchedSpots)
                    _tooltipItem(
                      spot: spot,
                      series: activeSeries[spot.barIndex],
                      tooltipDateFormat: tooltipDateFormat,
                      theme: theme,
                      colorScheme: colorScheme,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  LineChartBarData _barData(BodyChartSeries s) {
    if (s.style == ChartLineStyle.dots) {
      return LineChartBarData(
        spots: s.spots,
        barWidth: 0,
        color: s.color,
        dotData: FlDotData(
          show: true,
          getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
            radius: 3,
            color: s.color.withValues(alpha: 0.55),
            strokeWidth: 0,
          ),
        ),
      );
    }
    final parts = _withoutGaps(s.spots);
    final alone = {
      for (final part in parts)
        if (part.length == 1) part.single,
    };
    return LineChartBarData(
      spots: [
        for (final (index, part) in parts.indexed) ...[
          if (index > 0) FlSpot.nullSpot,
          ...part,
        ],
      ],
      isCurved: s.spots.length > 2,
      preventCurveOverShooting: true,
      color: s.color,
      barWidth: s.style == ChartLineStyle.dotted ? 2.2 : 2.5,
      dashArray: _dashFor(s.style),
      dotData: FlDotData(checkToShowDot: (spot, _) => alone.contains(spot)),
      belowBarData: BarAreaData(
        show: s.fillArea,
        color: s.color.withValues(alpha: 0.14),
      ),
    );
  }

  LineTooltipItem _tooltipItem({
    required LineBarSpot spot,
    required BodyChartSeries series,
    required DateFormat tooltipDateFormat,
    required ThemeData theme,
    required ColorScheme colorScheme,
  }) {
    final xLabel = origin != null
        ? origin!.add(Duration(days: spot.x.round())).format(tooltipDateFormat)
        : () {
            final week = spot.x.round();
            final tick = t.bodyWeekTick(week: week);
            final date = weekDateOf?.call(spot.barIndex, week);
            return date == null
                ? tick
                : '$tick (${date.format(tooltipDateFormat)})';
          }();
    final valueText = formatDecimal(spot.y, locale, decimals: series.decimals);
    final unitSuffix = series.unit.isEmpty ? '' : ' ${series.unit}';
    return LineTooltipItem(
      '${series.label} · $xLabel: $valueText$unitSuffix',
      theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onTertiaryContainer,
          ) ??
          const TextStyle(),
    );
  }
}

/// @agent gemini-4-neon
class BodySparkline extends StatelessWidget {
  final List<FlSpot> trendSpots;
  final List<FlSpot> rawSpots;
  final double? goalY;
  final String semanticsLabel;

  const BodySparkline({
    super.key,
    required this.trendSpots,
    this.rawSpots = const [],
    this.goalY,
    required this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (trendSpots.isEmpty) return const SizedBox.shrink();
    final allY = [
      for (final s in trendSpots) s.y,
      for (final s in rawSpots) s.y,
      if (goalY != null) goalY!,
    ];
    final minVal = allY.reduce(math.min);
    final maxVal = allY.reduce(math.max);
    final span = math.max(1.0, maxVal - minVal);
    final xSpan = math.max(1.0, trendSpots.last.x - trendSpots.first.x);
    final last = trendSpots.last;

    return BabyMainChartGraph(
      spots: trendSpots,
      rawSpots: rawSpots,
      nowX: last.x,
      nowY: last.y,
      referenceY: goalY,
      minY: minVal - span * 0.15,
      maxY: maxVal + span * 0.15,
      maxX: last.x + math.max(0.5, xSpan * 0.04),
      showNowLine: false,
      nowDotRadius: 5,
      semanticsLabel: semanticsLabel,
    );
  }
}

/// @agent gemini-4-neon
String chartSummaryText({
  required String title,
  required Date start,
  required Date end,
  required String firstValue,
  required String lastValue,
  required String locale,
}) {
  final longSpan = end.differenceInDays(start) > 300;
  final fmt = longSpan ? DateFormat.yMMMd(locale) : DateFormat.MMMd(locale);
  if (start == end) {
    return t.bodyChartSingleSummary(
      title: title,
      date: start.format(fmt),
      value: lastValue,
    );
  }
  return t.bodyChartSummary(
    title: title,
    start: start.format(fmt),
    end: end.format(fmt),
    first: firstValue,
    last: lastValue,
  );
}

/// @agent gemini-4-neon
List<int>? _dashFor(ChartLineStyle style) => switch (style) {
      ChartLineStyle.solid || ChartLineStyle.dots => null,
      ChartLineStyle.dashed => const [6, 4],
      ChartLineStyle.dotted => const [2, 3],
    };

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
({double minY, double maxY, double interval}) roundedAxis(
  double rawMin,
  double rawMax, {
  required bool clampMinZero,
  double minInterval = 0.5,
}) {
  final rawSpan = (rawMax - rawMin).abs();
  final target = rawSpan < 1e-6 ? 4.0 : rawSpan / 4.0;
  final magnitude = math.pow(10, (math.log(target) / math.ln10).floor());
  final normalized = target / magnitude;
  final niceFactor = normalized <= 1.0
      ? 1.0
      : normalized <= 2.0
          ? 2.0
          : normalized <= 5.0
              ? 5.0
              : 10.0;
  final interval = math.max(minInterval, (niceFactor * magnitude).toDouble());
  var minY = ((rawMin - interval * 0.25) / interval).floor() * interval;
  if (clampMinZero && rawMin >= 0 && minY < 0) minY = 0;
  var maxY = ((rawMax + interval * 0.25) / interval).ceil() * interval;
  if (maxY <= minY) {
    minY -= interval;
    maxY += interval;
  }
  return (minY: minY, maxY: maxY, interval: interval);
}

/// @agent gemini-4-neon
bool _isAligned(double value, double minY, double interval) {
  final steps = (value - minY) / interval;
  return (steps - steps.round()).abs() < 1e-3;
}

/// @agent claude-opus-5-6
class DatedChart extends StatelessWidget {
  final List<BodyChartSeries> series;
  final List<({double y, String label, Color color, ChartLineStyle style})>
      referenceLines;
  final Date origin;
  final String locale;

  const DatedChart({
    super.key,
    required this.series,
    this.referenceLines = const [],
    required this.origin,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    Date dateOf(FlSpot spot) => origin.add(Duration(days: spot.x.round()));
    String valueOf(BodyChartSeries s, FlSpot spot) =>
        '${formatDecimal(spot.y, locale, decimals: s.decimals)} ${s.unit}'
            .trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (series.length + referenceLines.length >= 2) ...[
          BodyChartLegend(
            items: [
              for (final s in series)
                (label: s.label, color: s.color, style: s.style),
              for (final line in referenceLines)
                (label: line.label, color: line.color, style: line.style),
            ],
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          height: 230,
          child: BodyLineChart(
            series: series,
            referenceLines: [
              for (final line in referenceLines)
                (y: line.y, color: line.color, style: line.style),
            ],
            origin: origin,
            locale: locale,
            longestGapDays: 7,
            semanticsLabel: [
              for (final s in series)
                if (s.spots.isNotEmpty)
                  chartSummaryText(
                    title: s.label,
                    start: dateOf(s.spots.first),
                    end: dateOf(s.spots.last),
                    firstValue: valueOf(s, s.spots.first),
                    lastValue: valueOf(s, s.spots.last),
                    locale: locale,
                  ),
              for (final line in referenceLines) line.label,
            ].join('\n'),
          ),
        ),
      ],
    );
  }
}
