import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
enum SingleBodyMetric {
  weight,
  trendWeight,
  fatPct,
  fatMass,
  leanMass,
  waterPct,
  muscleMass,
  musclePct,
  visceralFat,
  bone,
}

/// @agent gemini-4-neon
class BodyProgressSection extends StatefulWidget {
  final BodyReport report;
  final WeightUnit weightUnit;

  const BodyProgressSection({
    super.key,
    required this.report,
    required this.weightUnit,
  });

  @override
  State<BodyProgressSection> createState() => _BodyProgressSectionState();
}

/// @agent gemini-4-neon
class _BodyProgressSectionState extends State<BodyProgressSection> {
  SingleBodyMetric _selectedMetric = SingleBodyMetric.weight;
  BodyChartRange _metricRange = BodyChartRange.sixMonths;

  @override
  Widget build(BuildContext context) {
    final locale = context.intlLanguageTag;
    final report = widget.report;
    final unit = widget.weightUnit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (report.phases case final phases?)
          _PhasesCard(phases: phases, unit: unit, locale: locale),
        if (report.milestones.isNotEmpty)
          _MilestonesCard(
            milestones: report.milestones,
            unit: unit,
            locale: locale,
          ),
        _SingleMetricCard(
          report: report,
          selected: _selectedMetric,
          range: _metricRange,
          onMetricChanged: (m) => setState(() => _selectedMetric = m),
          onRangeChanged: (r) => setState(() => _metricRange = r),
          unit: unit,
          locale: locale,
        ),
        if (report.yearlyCoverage.isNotEmpty)
          _YearlyCoverageCard(coverage: report.yearlyCoverage),
        const SizedBox(height: 88),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _PhasesCard extends StatelessWidget {
  final ({LossPhase current, LossPhase? previous}) phases;
  final WeightUnit unit;
  final String locale;

  const _PhasesCard({
    required this.phases,
    required this.unit,
    required this.locale,
  });

  String _phaseDate(Date date) {
    final nowYear = clock.now().year;
    final fmt = date.year == nowYear
        ? DateFormat.MMMd(locale)
        : DateFormat.yMMMd(locale);
    return date.format(fmt);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final current = phases.current;
    final previous = phases.previous;

    final currentSpots = [
      for (final p in current.series)
        FlSpot(p.week.toDouble(), unit.fromKg(p.lossKg)),
    ];
    final previousSpots = previous == null
        ? const <FlSpot>[]
        : [
            for (final p in previous.series)
              FlSpot(p.week.toDouble(), unit.fromKg(p.lossKg)),
          ];

    final series = [
      BodyChartSeries(
        label: t.bodyPhaseCurrent,
        spots: currentSpots,
        color: colorScheme.primary,
        unit: unit.localizedName,
        style: ChartLineStyle.solid,
      ),
      if (previousSpots.isNotEmpty)
        BodyChartSeries(
          label: t.bodyPhasePrevious,
          spots: previousSpots,
          color: colorScheme.tertiary,
          unit: unit.localizedName,
          style: ChartLineStyle.dashed,
        ),
    ];

    final totalWeeks = math.max(
      current.weeks,
      previous?.weeks ?? 0,
    );
    final summary = t.bodyPhasesChartSummary(
      weeks: totalWeeks,
      loss: unit.formatSigned(-current.lossKg, locale),
    );

    return M3ESegmentedColumn(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.bodyPhases, style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              t.bodyPhasesHint,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.bodyPhaseCurrent,
                        style: theme.textTheme.labelMedium
                            ?.copyWith(color: colorScheme.primary),
                      ),
                      Text(
                        unit.formatSigned(-current.lossKg, locale),
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        t.bodyPhaseSummary(
                          weeks: current.weeks,
                          start: _phaseDate(current.start),
                        ),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (previous != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.bodyPhasePrevious,
                          style: theme.textTheme.labelMedium
                              ?.copyWith(color: colorScheme.tertiary),
                        ),
                        Text(
                          unit.formatSigned(-previous.lossKg, locale),
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          t.bodyPhaseRange(
                            weeks: previous.weeks,
                            start: _phaseDate(previous.start),
                            end: _phaseDate(previous.end),
                          ),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (series.length >= 2) ...[
              const SizedBox(height: 12),
              BodyChartLegend(
                items: [
                  for (final s in series)
                    (label: s.label, color: s.color, style: s.style),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 190,
              child: BodyLineChart(
                series: series,
                locale: locale,
                semanticsLabel: summary,
                clampMinZero: true,
                weekDateOf: (barIndex, week) {
                  final list = barIndex == 0
                      ? current.series
                      : (previous?.series ?? const []);
                  if (week < 0 || week >= list.length) return null;
                  return list[week].date;
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _MilestonesCard extends StatelessWidget {
  final List<BodyMilestone> milestones;
  final WeightUnit unit;
  final String locale;

  const _MilestonesCard({
    required this.milestones,
    required this.unit,
    required this.locale,
  });

  String _title(BodyMilestone m) => switch (m.kind) {
        MilestoneKind.bmi25 => t.bodyBmi25,
        MilestoneKind.goal => t.bodyGoalWeight,
        MilestoneKind.step =>
          '${formatDecimal(m.stepValueInUnit!, locale, decimals: 0)} ${unit.localizedName}',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fullDate = DateFormat.yMMMd(locale);
    final bmiClasses =
        context.watch<FactProvider>().factById('bmi_who_classes');

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Text(t.bodyMilestones, style: theme.textTheme.titleMedium),
        ),
        for (final m in milestones) ...[
          TappableListTile(
            leading: Icon(
              m.reached
                  ? Symbols.check_circle_rounded
                  : Symbols.radio_button_unchecked_rounded,
              color: m.reached
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            title: _title(m),
            subtitle: m.reached && m.reachedDate != null
                ? t.bodyMilestoneReached(
                    date: m.reachedDate!.format(fullDate),
                  )
                : t.bodyMilestoneRemaining(
                    remaining: unit.format(m.remainingKg, locale),
                  ),
            trailing: m.kind == MilestoneKind.step
                ? null
                : Text(
                    unit.format(m.targetKg, locale),
                    style: theme.textTheme.titleSmall,
                  ),
          ),
          if (m.kind == MilestoneKind.bmi25 && bmiClasses != null)
            FactTile(bmiClasses),
        ],
      ],
    );
  }
}

/// @agent gemini-4-neon
class _SingleMetricCard extends StatelessWidget {
  final BodyReport report;
  final SingleBodyMetric selected;
  final BodyChartRange range;
  final ValueChanged<SingleBodyMetric> onMetricChanged;
  final ValueChanged<BodyChartRange> onRangeChanged;
  final WeightUnit unit;
  final String locale;

  const _SingleMetricCard({
    required this.report,
    required this.selected,
    required this.range,
    required this.onMetricChanged,
    required this.onRangeChanged,
    required this.unit,
    required this.locale,
  });

  String _label(SingleBodyMetric m) => switch (m) {
        SingleBodyMetric.weight => '${t.bodyWeight} (${unit.localizedName})',
        SingleBodyMetric.trendWeight =>
          '${t.bodyTrendWeight} (${unit.localizedName})',
        SingleBodyMetric.fatPct => '${t.bodyFatPct} (%)',
        SingleBodyMetric.fatMass => '${t.bodyFatMass} (${unit.localizedName})',
        SingleBodyMetric.leanMass =>
          '${t.bodyLeanMass} (${unit.localizedName})',
        SingleBodyMetric.waterPct => '${t.bodyWaterPct} (%)',
        SingleBodyMetric.muscleMass =>
          '${t.bodyMuscle} (${unit.localizedName})',
        SingleBodyMetric.musclePct => '${t.bodyMuscle} (%)',
        SingleBodyMetric.visceralFat => t.bodyVisceralFat,
        SingleBodyMetric.bone => '${t.bodyBone} (${unit.localizedName})',
      };

  String _seriesName(SingleBodyMetric m) => switch (m) {
        SingleBodyMetric.weight => t.bodyWeight,
        SingleBodyMetric.trendWeight => t.bodyTrendWeight,
        SingleBodyMetric.fatPct => t.bodyFatPct,
        SingleBodyMetric.fatMass => t.bodyFatMass,
        SingleBodyMetric.leanMass => t.bodyLeanMass,
        SingleBodyMetric.waterPct => t.bodyWaterPct,
        SingleBodyMetric.muscleMass ||
        SingleBodyMetric.musclePct =>
          t.bodyMuscle,
        SingleBodyMetric.visceralFat => t.bodyVisceralFat,
        SingleBodyMetric.bone => t.bodyBone,
      };

  String _unitFor(SingleBodyMetric m) => switch (m) {
        SingleBodyMetric.weight ||
        SingleBodyMetric.trendWeight ||
        SingleBodyMetric.fatMass ||
        SingleBodyMetric.leanMass ||
        SingleBodyMetric.muscleMass ||
        SingleBodyMetric.bone =>
          unit.localizedName,
        SingleBodyMetric.fatPct ||
        SingleBodyMetric.waterPct ||
        SingleBodyMetric.musclePct =>
          '%',
        SingleBodyMetric.visceralFat => '',
      };

  int _decimalsFor(SingleBodyMetric m) =>
      m == SingleBodyMetric.visceralFat ? 0 : 1;

  double? _pick(BodyDay d, SingleBodyMetric m) => switch (m) {
        SingleBodyMetric.weight =>
          d.weightKg != null ? unit.fromKg(d.weightKg!) : null,
        SingleBodyMetric.trendWeight =>
          d.trendWeightKg != null ? unit.fromKg(d.trendWeightKg!) : null,
        SingleBodyMetric.fatPct => d.fatPct,
        SingleBodyMetric.fatMass =>
          d.fatMassKg != null ? unit.fromKg(d.fatMassKg!) : null,
        SingleBodyMetric.leanMass =>
          d.leanMassKg != null ? unit.fromKg(d.leanMassKg!) : null,
        SingleBodyMetric.waterPct => d.waterPct,
        SingleBodyMetric.muscleMass => d.muscleIn(unit),
        SingleBodyMetric.musclePct => d.musclePct,
        SingleBodyMetric.visceralFat => d.visceralFat,
        SingleBodyMetric.bone =>
          d.boneKg != null ? unit.fromKg(d.boneKg!) : null,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final allPoints = <(Date, double)>[];
    final allOverlay = <(Date, double)>[];
    for (final d in report.days) {
      final v = _pick(d, selected);
      if (v != null) allPoints.add((d.date, v));
      if (selected == SingleBodyMetric.weight && d.trendWeightKg != null) {
        allOverlay.add((d.date, unit.fromKg(d.trendWeightKg!)));
      }
    }
    final points = filterByBodyRange(allPoints, range, (p) => p.$1);
    final overlay = points.isEmpty
        ? const <(Date, double)>[]
        : [
            for (final o in allOverlay)
              if (!o.$1.isBefore(points.first.$1)) o,
          ];

    final metricUnit = _unitFor(selected);
    final decimals = _decimalsFor(selected);
    final unitSuffix = metricUnit.isEmpty ? '' : ' $metricUnit';

    final origin = points.isNotEmpty ? points.first.$1 : null;
    final series = origin == null
        ? const <BodyChartSeries>[]
        : [
            BodyChartSeries(
              label: _seriesName(selected),
              spots: [
                for (final (d, v) in points)
                  FlSpot(d.differenceInDays(origin).toDouble(), v),
              ],
              color: colorScheme.primary,
              unit: metricUnit,
              style: ChartLineStyle.solid,
              fillArea: true,
              decimals: decimals,
            ),
            if (overlay.isNotEmpty)
              BodyChartSeries(
                label: t.bodyTrendWeight,
                spots: [
                  for (final (d, v) in overlay)
                    FlSpot(d.differenceInDays(origin).toDouble(), v),
                ],
                color: colorScheme.tertiary,
                unit: metricUnit,
                style: ChartLineStyle.dashed,
                decimals: decimals,
              ),
          ];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormDropdownField<SingleBodyMetric>(
            key: const ValueKey('singleMetricDropdown'),
            label: t.bodySingleMetric,
            value: selected,
            items: [
              for (final m in SingleBodyMetric.values)
                DropdownMenuItem(
                  value: m,
                  child: Text(
                    _label(m),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (m) {
              if (m != null) onMetricChanged(m);
            },
          ),
          const SizedBox(height: 8),
          BodyRangeSelector(
            selected: range,
            onChanged: onRangeChanged,
          ),
          if (series.length >= 2) ...[
            const SizedBox(height: 10),
            BodyChartLegend(
              items: [
                for (final s in series)
                  (label: s.label, color: s.color, style: s.style),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (points.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                t.bodyHistoryEmpty,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            )
          else
            SizedBox(
              height: 200,
              child: BodyLineChart(
                series: series,
                origin: origin,
                locale: locale,
                semanticsLabel: chartSummaryText(
                  title: _seriesName(selected),
                  start: points.first.$1,
                  end: points.last.$1,
                  firstValue:
                      '${formatDecimal(points.first.$2, locale, decimals: decimals)}$unitSuffix',
                  lastValue:
                      '${formatDecimal(points.last.$2, locale, decimals: decimals)}$unitSuffix',
                  locale: locale,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// @agent gemini-4-neon
class _YearlyCoverageCard extends StatelessWidget {
  final List<({int year, int weightDays, int scaleDays, int tapeDays})>
      coverage;

  const _YearlyCoverageCard({required this.coverage});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final headerStyle = theme.textTheme.labelMedium
        ?.copyWith(color: colorScheme.onSurfaceVariant);

    return M3ESegmentedColumn(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.bodyCoverage, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text(t.bodyCoverageYear, style: headerStyle)),
                Expanded(
                  child: Text(
                    t.bodyCoverageWeight,
                    textAlign: TextAlign.end,
                    style: headerStyle,
                  ),
                ),
                Expanded(
                  child: Text(
                    t.bodyCoverageScale,
                    textAlign: TextAlign.end,
                    style: headerStyle,
                  ),
                ),
                Expanded(
                  child: Text(
                    t.bodyCoverageTape,
                    textAlign: TextAlign.end,
                    style: headerStyle,
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            for (final row in coverage)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${row.year}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${row.weightDays}',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${row.scaleDays}',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${row.tapeDays}',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
