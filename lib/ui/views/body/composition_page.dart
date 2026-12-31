import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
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
import 'package:mona/ui/views/body/scale_values.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class CompositionPage extends StatefulWidget {
  const CompositionPage({super.key});

  @override
  State<CompositionPage> createState() => _CompositionPageState();
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class _CompositionPageState extends State<CompositionPage> {
  int _tabIndex = 0;
  BodyChartRange _range = BodyChartRange.sixMonths;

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
    final report = cachedBodyReport(
      measurements,
      heightCm: heightCm,
      goalWeightKg: goalWeightKg,
      goalStartKg: goalStartKg,
      weightUnit: unit,
    );

    final scaleDays = [
      for (final d in report.days)
        if (d.hasScaleValues) d,
    ];
    final filtered = filterByBodyRange(scaleDays, _range, (d) => d.date);
    final chartData = _prepareChart(
      days: filtered,
      unit: unit,
      locale: locale,
      colorScheme: colorScheme,
    );

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.bodyComposition),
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
                    key: const ValueKey('compositionTabToggle'),
                    type: M3EButtonGroupType.connected,
                    size: M3EButtonSize.xs,
                    selectedIndex: _tabIndex,
                    onSelectedIndexChanged: (i) {
                      if (i != null) setState(() => _tabIndex = i);
                    },
                    actions: [
                      M3EToggleButtonGroupAction(
                        label: Text(t.bodyCompositionMass),
                      ),
                      M3EToggleButtonGroupAction(
                        label: Text(t.bodyCompositionPercent),
                      ),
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
                        if (chartData.series.length >= 2) ...[
                          BodyChartLegend(
                            items: [
                              for (final s in chartData.series)
                                (
                                  label: s.label,
                                  color: s.color,
                                  style: s.style
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        SizedBox(
                          height: 230,
                          child: BodyLineChart(
                            series: chartData.series,
                            origin: chartData.origin,
                            locale: locale,
                            semanticsLabel: chartData.summary,
                            clampMinZero: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              if (report.latestScaleDay != null)
                ScaleValues(days: report.days, unit: unit, locale: locale),
              const FactsCard(
                factIds: [
                  'body_composition_trans_women',
                  'body_composition_trans_men',
                  'hormones_muscle_volume',
                  'hormones_grip_strength',
                  'hormones_waist_hip',
                  'bia_single_person',
                  'bia_over_time',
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
    String summary,
  })? _prepareChart({
    required List<BodyDay> days,
    required WeightUnit unit,
    required String locale,
    required ColorScheme colorScheme,
  }) {
    if (days.isEmpty) return null;
    final origin = days.first.date;

    List<FlSpot> spotsOf(double? Function(BodyDay) pick) => [
          for (final d in days)
            if (pick(d) case final v?)
              FlSpot(d.date.differenceInDays(origin).toDouble(), v),
        ];

    final series = <BodyChartSeries>[];
    if (_tabIndex == 0) {
      final lean = spotsOf(
          (d) => d.leanMassKg != null ? unit.fromKg(d.leanMassKg!) : null);
      final fat = spotsOf(
          (d) => d.fatMassKg != null ? unit.fromKg(d.fatMassKg!) : null);
      final muscle = spotsOf((d) => d.muscleIn(unit));
      if (lean.isNotEmpty) {
        series.add(BodyChartSeries(
          label: t.bodyLeanMass,
          spots: lean,
          color: colorScheme.primary,
          unit: unit.localizedName,
          style: ChartLineStyle.solid,
          fillArea: true,
        ));
      }
      if (fat.isNotEmpty) {
        series.add(BodyChartSeries(
          label: t.bodyFatMass,
          spots: fat,
          color: colorScheme.tertiary,
          unit: unit.localizedName,
          style: ChartLineStyle.dashed,
          fillArea: true,
        ));
      }
      if (muscle.isNotEmpty) {
        series.add(BodyChartSeries(
          label: t.bodyMuscle,
          spots: muscle,
          color: colorScheme.secondary,
          unit: unit.localizedName,
          style: ChartLineStyle.dotted,
        ));
      }
    } else {
      final fatPct = spotsOf((d) => d.fatPct);
      final waterPct = spotsOf((d) => d.waterPct);
      final musclePct = spotsOf((d) => d.musclePct);
      if (fatPct.isNotEmpty) {
        series.add(BodyChartSeries(
          label: t.bodyFatPct,
          spots: fatPct,
          color: colorScheme.tertiary,
          unit: '%',
          style: ChartLineStyle.solid,
        ));
      }
      if (waterPct.isNotEmpty) {
        series.add(BodyChartSeries(
          label: t.bodyWaterPct,
          spots: waterPct,
          color: colorScheme.primary,
          unit: '%',
          style: ChartLineStyle.dashed,
        ));
      }
      if (musclePct.isNotEmpty) {
        series.add(BodyChartSeries(
          label: t.bodyMuscle,
          spots: musclePct,
          color: colorScheme.secondary,
          unit: '%',
          style: ChartLineStyle.dotted,
        ));
      }
    }

    if (series.isEmpty) return null;
    final primary = series.first;
    final unitSuffix = primary.unit.isEmpty ? '' : ' ${primary.unit}';
    final startDate = origin.add(Duration(days: primary.spots.first.x.round()));
    final endDate = origin.add(Duration(days: primary.spots.last.x.round()));

    return (
      origin: origin,
      series: series,
      summary: chartSummaryText(
        title: primary.label,
        start: startDate,
        end: endDate,
        firstValue:
            '${formatDecimal(primary.spots.first.y, locale)}$unitSuffix',
        lastValue: '${formatDecimal(primary.spots.last.y, locale)}$unitSuffix',
        locale: locale,
      ),
    );
  }
}
