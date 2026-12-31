import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/body_formatting.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class WeightChartPage extends StatefulWidget {
  const WeightChartPage({super.key});

  @override
  State<WeightChartPage> createState() => _WeightChartPageState();
}

/// @agent gemini-4-neon
class _WeightChartPageState extends State<WeightChartPage> {
  int _modeIndex = 1;
  BodyChartRange _range = BodyChartRange.twelveWeeks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final measurements = context.watch<MeasurementProvider>().measurements;
    final prefs = context.watch<PreferencesService>();
    final unit = prefs.weightUnit;
    final locale = context.intlLanguageTag;
    final report = buildBodyReport(
      measurements,
      heightCm: prefs.heightCm,
      goalWeightKg: prefs.goalWeightKg,
      weightUnit: unit,
    );

    final weighedDays = [
      for (final d in report.days)
        if (d.weightKg != null) d,
    ];
    final weighedWeeks = [
      for (final w in report.weeks)
        if (w.weightKg != null) w,
    ];

    final filteredDays = _filterByRange(weighedDays, (d) => d.date);
    final filteredWeeks = _filterByRange(weighedWeeks, (w) => w.monday);

    final isTrendMode = _modeIndex == 1;
    final trend = report.trend;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainer,
      appBar: AppBar(
        title: Text(t.bodyWeight),
        backgroundColor: colorScheme.surfaceContainer,
      ),
      body: SafeArea(
        child: ListView(
          padding: pagePadding,
          children: [
            const SizedBox(height: 8),
            M3EToggleButtonGroup(
              key: const ValueKey('weightChartModeToggle'),
              type: M3EButtonGroupType.connected,
              size: M3EButtonSize.xs,
              selectedIndex: _modeIndex,
              onSelectedIndexChanged: (i) {
                if (i != null) setState(() => _modeIndex = i);
              },
              actions: [
                M3EToggleButtonGroupAction(label: Text(t.bodyWeeksMode)),
                M3EToggleButtonGroupAction(label: Text(t.bodyTrendMode)),
              ],
            ),
            const SizedBox(height: 8),
            BodyRangeSelector(
              selected: _range,
              onChanged: (r) => setState(() => _range = r),
            ),
            const SizedBox(height: 12),
            M3ESegmentedColumn(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.symmetric(vertical: 8),
              color: colorScheme.surface,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isTrendMode ? t.bodyTrendWeight : t.bodyWeeksMode,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.bodyTrendSubtitle,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 240,
                      child: _buildChart(
                        context: context,
                        isTrendMode: isTrendMode,
                        days: filteredDays,
                        weeks: filteredWeeks,
                        unit: unit,
                        goalKg: prefs.goalWeightKg,
                        bmi25Kg: report.bmi25Kg,
                        locale: locale,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (trend != null)
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: const EdgeInsets.symmetric(vertical: 8),
                color: colorScheme.surface,
                children: [
                  TappableListTile(
                    title: t.bodyTrendWeight,
                    subtitle: t.bodyScaleRaw(
                      value: formatWeight(trend.rawKg, unit),
                    ),
                    trailing: Text(
                      formatWeight(trend.trendKg, unit),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: colorScheme.tertiary),
                    ),
                  ),
                  TappableListTile(
                    title: t.bodyVsTrend(
                      diff: formatSignedWeight(trend.diffRawKg, unit),
                    ),
                    subtitle: [
                      if (trend.delta7dKg != null)
                        t.bodyLast7Days(
                          diff: formatSignedWeight(trend.delta7dKg!, unit),
                        ),
                      if (trend.delta30dKg != null)
                        t.bodyLast30Days(
                          diff: formatSignedWeight(trend.delta30dKg!, unit),
                        ),
                      if (report.pace8wKgPerWeek != null)
                        t.bodyPace8w(
                          rate: formatSignedWeight(
                            report.pace8wKgPerWeek!,
                            unit,
                            decimals: 2,
                          ),
                        ),
                    ].join(' · '),
                  ),
                  if (report.peakDay != null && report.changeFromPeakKg != null)
                    TappableListTile(
                      title: t.bodySincePeak,
                      subtitle:
                          '${t.bodyPeakValue(value: formatWeight(report.peakDay!.weightKg!, unit))} · ${formatFullDate(report.peakDay!.date, locale)}',
                      trailing: Text(
                        formatSignedWeight(report.changeFromPeakKg!, unit),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                ],
              ),
            const BodyFactsCard(
              factIds: [
                'weight_day_to_day',
                'weight_weekly_rhythm',
                'weight_short_term_fat_free',
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  List<T> _filterByRange<T>(List<T> items, Date Function(T) dateOf) {
    final days = _range.days;
    if (days == null || items.isEmpty) return items;
    final cutoff = dateOf(items.last).subtract(Duration(days: days));
    return [
      for (final item in items)
        if (!dateOf(item).isBefore(cutoff)) item,
    ];
  }

  Widget _buildChart({
    required BuildContext context,
    required bool isTrendMode,
    required List<BodyDay> days,
    required List<BodyWeek> weeks,
    required WeightUnit unit,
    required double? goalKg,
    required double? bmi25Kg,
    required String locale,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dates = <Date>[];
    final primarySpots = <FlSpot>[];
    final dotSpots = <FlSpot>[];

    if (isTrendMode) {
      if (days.isEmpty) return const SizedBox.shrink();
      final origin = days.first.date;
      for (final d in days) {
        final x = d.date.differenceInDays(origin).toDouble();
        dates.add(d.date);
        dotSpots.add(FlSpot(x, unit.fromKg(d.weightKg!)));
        if (d.trendWeightKg != null) {
          primarySpots.add(FlSpot(x, unit.fromKg(d.trendWeightKg!)));
        }
      }
    } else {
      if (weeks.isEmpty) return const SizedBox.shrink();
      final origin = weeks.first.monday;
      for (final w in weeks) {
        final x = w.monday.differenceInDays(origin).toDouble();
        dates.add(w.monday);
        primarySpots.add(FlSpot(x, unit.fromKg(w.weightKg!)));
      }
    }

    if (primarySpots.isEmpty) return const SizedBox.shrink();
    final origin = dates.first;
    final goalY = goalKg != null ? unit.fromKg(goalKg) : null;
    final bmi25Y = bmi25Kg != null ? unit.fromKg(bmi25Kg) : null;

    final allY = [
      for (final s in primarySpots) s.y,
      for (final s in dotSpots) s.y,
      if (goalY != null) goalY,
      if (bmi25Y != null) bmi25Y,
    ];
    final minY = (allY.reduce(math.min) - 1.0).floorToDouble();
    final maxY = (allY.reduce(math.max) + 1.0).ceilToDouble();
    final maxX = math.max(1.0, primarySpots.last.x);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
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
              reservedSize: 42,
              getTitlesWidget: (v, _) => Text(
                v.toStringAsFixed(0),
                style: theme.textTheme.labelSmall,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: math.max(1, maxX / 4),
              getTitlesWidget: (v, meta) {
                final d = origin.add(Duration(days: v.round()));
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    formatShortDate(d, locale),
                    style: theme.textTheme.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (bmi25Y != null)
              HorizontalLine(
                y: bmi25Y,
                color: colorScheme.secondary.withValues(alpha: 0.7),
                strokeWidth: 1.5,
                dashArray: const [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  labelResolver: (_) => t.bodyBmi25,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: colorScheme.secondary),
                ),
              ),
            if (goalY != null)
              HorizontalLine(
                y: goalY,
                color: colorScheme.tertiary.withValues(alpha: 0.7),
                strokeWidth: 1.5,
                dashArray: const [3, 3],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.bottomRight,
                  labelResolver: (_) => t.bodyGoalWeight,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: colorScheme.tertiary),
                ),
              ),
          ],
        ),
        lineBarsData: [
          if (isTrendMode && dotSpots.isNotEmpty)
            LineChartBarData(
              spots: dotSpots,
              barWidth: 0,
              color: colorScheme.tertiary,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                  radius: 3,
                  color: colorScheme.tertiary.withValues(alpha: 0.55),
                  strokeWidth: 0,
                ),
              ),
            ),
          LineChartBarData(
            spots: primarySpots,
            isCurved: primarySpots.length > 2,
            preventCurveOverShooting: true,
            color: colorScheme.primary,
            barWidth: 2.5,
            dotData: FlDotData(show: primarySpots.length <= 1),
            belowBarData: BarAreaData(
              show: !isTrendMode,
              color: colorScheme.primary.withValues(alpha: 0.2),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colorScheme.tertiaryContainer,
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${formatShortDate(origin.add(Duration(days: spot.x.round())), locale)}: ${spot.y.toStringAsFixed(1)} ${unit.localizedName}',
                  theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onTertiaryContainer,
                      ) ??
                      const TextStyle(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
