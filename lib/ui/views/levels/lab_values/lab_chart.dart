import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/chart.dart';

/// @agent claude-opus-5-6
class LabChart extends StatelessWidget {
  final List<LabEntry> entries;
  final bool isSmall;

  const LabChart({super.key, required this.entries, this.isSmall = false});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final languageTag = context.intlLanguageTag;
    final textScale =
        math.min(MediaQuery.textScalerOf(context).scale(10) / 10, 1.3);
    final isNarrow = textScale > 1.1 || MediaQuery.sizeOf(context).width < 400;

    final firstDay = entries.first.test.localDate;
    final days = entries.last.test.localDate.differenceInDays(firstDay) + 1;
    final steps = isNarrow ? 2 : 3;
    final step = (days / steps).ceil();
    final origin =
        firstDay.subtract(Duration(days: (step * steps - days) ~/ 2));
    final dateFormat = days > 300
        ? DateFormat.yMMM(languageTag)
        : DateFormat.MMMd(languageTag);

    FlSpot spotOf(LabEntry entry) {
      final time = entry.test.localDateTime;
      return FlSpot(
        entry.test.localDate.differenceInDays(origin) +
            (time.hour * 60 + time.minute) / Duration.minutesPerDay,
        entry.result.number,
      );
    }

    final lines = entries
        .splitBetween((a, b) =>
            a.result.bound != LabBound.exact ||
            b.result.bound != LabBound.exact)
        .toList();
    final numbers = [for (final entry in entries) entry.result.number];
    final axis = roundedAxis(
      numbers.min,
      numbers.max,
      clampMinZero: true,
      minInterval: 0,
    );
    final decimals =
        math.max(0, -(math.log(axis.interval) / math.ln10 + 1e-9).floor());
    String amount(double value) =>
        formatDecimal(value, languageTag, decimals: decimals);
    final style = theme.textTheme.labelSmall;
    final scaler = TextScaler.linear(textScale);
    final amountWidth = [
      for (final value in [axis.minY, axis.maxY])
        _widthOf(amount(value), style, scaler, Directionality.of(context)),
    ].max;
    Text label(String text) =>
        Text(text, style: style, textScaler: scaler, maxLines: 1);
    const hidden = AxisTitles(sideTitles: SideTitles(showTitles: false));

    return Semantics(
      label: [
        for (final entry in entries)
          '${entry.test.localDate.format(DateFormat.yMMMd(languageTag))}: '
              '${[
            entry.result.localizedValue,
            if (entry.result.bound != LabBound.exact)
              entry.result.bound.localizedName,
          ].join(', ')}',
      ].join('\n'),
      excludeSemantics: true,
      child: LineChart(
        duration: Duration.zero,
        LineChartData(
          minX: 0,
          maxX: (step * steps).toDouble(),
          minY: axis.minY,
          maxY: axis.maxY,
          clipData: const FlClipData.none(),
          gridData: FlGridData(
            show: !isSmall,
            drawVerticalLine: false,
            horizontalInterval: axis.interval,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colorScheme.outlineVariant,
              strokeWidth: 0.5,
              dashArray: const [6, 4],
            ),
          ),
          borderData: FlBorderData(
            show: !isSmall,
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          titlesData: isSmall
              ? const FlTitlesData(show: false)
              : FlTitlesData(
                  topTitles: hidden,
                  rightTitles: hidden,
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: amountWidth + 12,
                      interval: axis.interval,
                      getTitlesWidget: (value, meta) =>
                          _isBesideEdge(value, meta)
                              ? const SizedBox.shrink()
                              : SideTitleWidget(
                                  meta: meta,
                                  child: label(amount(value)),
                                ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28 * textScale,
                      interval: step.toDouble(),
                      getTitlesWidget: (value, meta) {
                        final date = origin
                            .add(Duration(days: value.round()))
                            .format(dateFormat);
                        return SideTitleWidget(
                          key: ValueKey((date, textScale)),
                          meta: meta,
                          fitInside: SideTitleFitInsideData.fromTitleMeta(
                            meta,
                            distanceFromEdge: 0,
                          ),
                          child: KeyedSubtree(
                            key: ValueKey('labChartDate_${value.round()}'),
                            child: label(date),
                          ),
                        );
                      },
                    ),
                  ),
                ),
          lineBarsData: [
            for (final line in lines)
              LineChartBarData(
                spots: line.map(spotOf).toList(),
                color: colorScheme.primary,
                barWidth: 2.5,
                dotData: FlDotData(
                  getDotPainter: (_, __, ___, index) =>
                      switch (line[index].result.bound) {
                    LabBound.exact => FlDotCirclePainter(
                        radius: isSmall ? 2.5 : 4,
                        color: colorScheme.primary,
                        strokeWidth: 0,
                      ),
                    final bound => LabBoundPainter(
                        bound: bound,
                        color: colorScheme.tertiary,
                        size: isSmall ? 9 : 13,
                      ),
                  },
                ),
              ),
          ],
          lineTouchData: LineTouchData(
            enabled: !isSmall,
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => colorScheme.tertiaryContainer,
              getTooltipItems: (touched) => [
                for (final spot in touched)
                  LineTooltipItem(
                    _tooltip(lines[spot.barIndex][spot.spotIndex], languageTag),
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

  bool _isBesideEdge(double value, TitleMeta meta) =>
      value != meta.min &&
      value != meta.max &&
      math.min(value - meta.min, meta.max - value) < meta.appliedInterval / 2;

  String _tooltip(LabEntry entry, String languageTag) =>
      '${entry.test.localDate.format(DateFormat.yMMMd(languageTag))}\n'
      '${entry.result.localizedValue}';

  double _widthOf(
    String text,
    TextStyle? style,
    TextScaler scaler,
    TextDirection direction,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textScaler: scaler,
      textDirection: direction,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

/// @agent claude-opus-5-6
class LabBoundPainter extends FlDotPainter {
  final LabBound bound;
  final Color color;
  final double size;

  const LabBoundPainter({
    required this.bound,
    required this.color,
    this.size = 13,
  });

  @override
  void draw(Canvas canvas, FlSpot spot, Offset offsetInCanvas) {
    final half = size / 2;
    final tip = bound == LabBound.below ? half : -half;
    canvas.drawPath(
      Path()
        ..moveTo(offsetInCanvas.dx, offsetInCanvas.dy + tip)
        ..lineTo(offsetInCanvas.dx - half, offsetInCanvas.dy - tip)
        ..lineTo(offsetInCanvas.dx + half, offsetInCanvas.dy - tip)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  Size getSize(FlSpot spot) => Size.square(size);

  @override
  Color get mainColor => color;

  @override
  FlDotPainter lerp(FlDotPainter a, FlDotPainter b, double t) => b;

  @override
  List<Object?> get props => [bound, color, size];
}

/// @agent claude-opus-5-6
class LabChartLegend extends StatelessWidget {
  final Set<LabBound> bounds;

  const LabChartLegend({super.key, required this.bounds});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (bound, text) in [
          (LabBound.below, t.labBelowLegend),
          (LabBound.above, t.labAboveLegend),
        ])
          if (bounds.contains(bound))
            Padding(
              key: ValueKey('labLegend_${bound.name}'),
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  CustomPaint(
                    size: const Size.square(13),
                    painter: _Swatch(
                      LabBoundPainter(
                        bound: bound,
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(text, style: theme.textTheme.labelMedium),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _Swatch extends CustomPainter {
  final LabBoundPainter dot;

  const _Swatch(this.dot);

  @override
  void paint(Canvas canvas, Size size) =>
      dot.draw(canvas, FlSpot.zero, size.center(Offset.zero));

  @override
  bool shouldRepaint(_Swatch oldDelegate) => oldDelegate.dot != dot;
}
