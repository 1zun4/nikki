import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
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
    final measurements = context.select(
      (MeasurementProvider p) => p.measurements,
    );
    final (heightCm, goalWeightKg, goalStartKg, unit) = context.select(
      (PreferencesService p) =>
          (p.heightCm, p.goalWeightKg, p.goalStartKg, p.weightUnit),
    );
    final locale = context.intlLanguageTag;
    final fullDate = DateFormat.yMMMd(locale);
    final report = cachedBodyReport(
      measurements,
      heightCm: heightCm,
      goalWeightKg: goalWeightKg,
      goalStartKg: goalStartKg,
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

    final filteredDays = filterByBodyRange(weighedDays, _range, (d) => d.date);
    final filteredWeeks =
        filterByBodyRange(weighedWeeks, _range, (w) => w.monday);

    final isTrendMode = _modeIndex == 1;
    final trend = report.trend;

    final chartData = _prepareChart(
      isTrendMode: isTrendMode,
      days: filteredDays,
      weeks: filteredWeeks,
      unit: unit,
      goalKg: goalWeightKg,
      bmi25Kg: report.bmi25Kg,
      locale: locale,
      colorScheme: colorScheme,
    );

    return LiquidGlassBottomClamp(
      child: Scaffold(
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
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: M3EToggleButtonGroup(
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
                ),
              ),
              const SizedBox(height: 8),
              BodyRangeSelector(
                selected: _range,
                onChanged: (r) => setState(() => _range = r),
              ),
              const SizedBox(height: 12),
              if (chartData != null)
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
                        if (isTrendMode) ...[
                          const SizedBox(height: 4),
                          Text(
                            t.bodyTrendSubtitle,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                        if (chartData.legend.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          BodyChartLegend(items: chartData.legend),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 240,
                          child: BodyLineChart(
                            series: chartData.series,
                            referenceLines: chartData.references,
                            origin: chartData.origin,
                            locale: locale,
                            semanticsLabel: chartData.summary,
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
                      subtitle: t.bodyLastWeighed(
                        value: unit.format(trend.rawKg, locale),
                      ),
                      trailing: Text(
                        unit.format(trend.trendKg, locale),
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: colorScheme.tertiary),
                      ),
                    ),
                    TappableListTile(
                      title: t.bodyDiffToTrend,
                      trailing: Text(
                        unit.formatSigned(trend.diffRawKg, locale),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (trend.delta7dKg != null)
                      TappableListTile(
                        title: t.bodyChange7d,
                        trailing: Text(
                          unit.formatSigned(trend.delta7dKg!, locale),
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    if (trend.delta30dKg != null)
                      TappableListTile(
                        title: t.bodyChange30d,
                        trailing: Text(
                          unit.formatSigned(trend.delta30dKg!, locale),
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    if (report.pace8wKgPerWeek != null)
                      TappableListTile(
                        title: t.bodyAvgLast8Weeks(
                          rate: unit.formatSigned(
                            report.pace8wKgPerWeek!,
                            locale,
                            decimals: 2,
                          ),
                        ),
                      ),
                    if (report.peakDay != null)
                      TappableListTile(
                        title: t.bodyHighestWeight,
                        subtitle: report.peakDay!.date.format(fullDate),
                        trailing: Text(
                          unit.format(report.peakDay!.weightKg!, locale),
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                  ],
                ),
              FactsCard(
                factIds: [
                  if (report.bmi25Kg != null) 'bmi_who_classes',
                  'weight_day_to_day',
                  'weight_weekly_rhythm',
                  'weight_short_term_fat_free',
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  ({
    Date origin,
    List<BodyChartSeries> series,
    List<({double y, Color color, ChartLineStyle style})> references,
    List<({String label, Color color, ChartLineStyle style})> legend,
    String summary,
  })? _prepareChart({
    required bool isTrendMode,
    required List<BodyDay> days,
    required List<BodyWeek> weeks,
    required WeightUnit unit,
    required double? goalKg,
    required double? bmi25Kg,
    required String locale,
    required ColorScheme colorScheme,
  }) {
    final series = <BodyChartSeries>[];
    final Date origin;
    final Date endDate;
    final double firstValKg;
    final double lastValKg;

    if (isTrendMode) {
      if (days.isEmpty) return null;
      origin = days.first.date;
      endDate = days.last.date;
      final dotSpots = <FlSpot>[];
      final trendSpots = <FlSpot>[];
      for (final d in days) {
        final x = d.date.differenceInDays(origin).toDouble();
        dotSpots.add(FlSpot(x, unit.fromKg(d.weightKg!)));
        if (d.trendWeightKg != null) {
          trendSpots.add(FlSpot(x, unit.fromKg(d.trendWeightKg!)));
        }
      }
      if (trendSpots.isEmpty) return null;
      firstValKg = days.first.trendWeightKg ?? days.first.weightKg!;
      lastValKg = days.last.trendWeightKg ?? days.last.weightKg!;
      series.add(BodyChartSeries(
        label: t.bodyWeight,
        spots: dotSpots,
        color: colorScheme.tertiary,
        unit: unit.localizedName,
        style: ChartLineStyle.dots,
      ));
      series.add(BodyChartSeries(
        label: t.bodyTrendWeight,
        spots: trendSpots,
        color: colorScheme.primary,
        unit: unit.localizedName,
        style: ChartLineStyle.solid,
      ));
    } else {
      if (weeks.isEmpty) return null;
      origin = weeks.first.monday;
      endDate = weeks.last.monday;
      final weekSpots = [
        for (final w in weeks)
          FlSpot(
            w.monday.differenceInDays(origin).toDouble(),
            unit.fromKg(w.weightKg!),
          ),
      ];
      firstValKg = weeks.first.weightKg!;
      lastValKg = weeks.last.weightKg!;
      series.add(BodyChartSeries(
        label: t.bodyWeeksMode,
        spots: weekSpots,
        color: colorScheme.primary,
        unit: unit.localizedName,
        style: ChartLineStyle.solid,
        fillArea: true,
      ));
    }

    final references = <({double y, Color color, ChartLineStyle style})>[
      if (bmi25Kg != null)
        (
          y: unit.fromKg(bmi25Kg),
          color: colorScheme.secondary,
          style: ChartLineStyle.dashed,
        ),
      if (goalKg != null)
        (
          y: unit.fromKg(goalKg),
          color: colorScheme.tertiary,
          style: ChartLineStyle.dotted,
        ),
    ];

    final legend = <({String label, Color color, ChartLineStyle style})>[
      if (series.length >= 2 || references.isNotEmpty)
        for (final s in series)
          (label: s.label, color: s.color, style: s.style),
      if (bmi25Kg != null)
        (
          label: t.bodyBmi25Legend(value: unit.format(bmi25Kg, locale)),
          color: colorScheme.secondary,
          style: ChartLineStyle.dashed,
        ),
      if (goalKg != null)
        (
          label: t.bodyGoalLegend(value: unit.format(goalKg, locale)),
          color: colorScheme.tertiary,
          style: ChartLineStyle.dotted,
        ),
    ];

    return (
      origin: origin,
      series: series,
      references: references,
      legend: legend,
      summary: chartSummaryText(
        title: t.bodyWeight,
        start: origin,
        end: endDate,
        firstValue: unit.format(firstValKg, locale),
        lastValue: unit.format(lastValKg, locale),
        locale: locale,
      ),
    );
  }
}
