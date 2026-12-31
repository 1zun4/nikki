import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/baby_weight_chart.dart';
import 'package:mona/ui/views/body/body_formatting.dart';
import 'package:mona/ui/views/body/body_settings_page.dart';
import 'package:mona/ui/views/body/composition_page.dart';
import 'package:mona/ui/views/body/new_tape_page.dart';
import 'package:mona/ui/views/body/weight_chart_page.dart';
import 'package:mona/ui/views/levels/levels_page/baby_bar_chart_graph.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
enum _SingleMetric {
  weight,
  trendWeight,
  fatPct,
  fatMass,
  leanMass,
  waterPct,
  muscle,
  visceralFat,
  bone,
}

/// @agent gemini-4-neon
class BodyPage extends StatefulWidget {
  const BodyPage({super.key});

  @override
  State<BodyPage> createState() => _BodyPageState();
}

/// @agent gemini-4-neon
class _BodyPageState extends State<BodyPage> {
  int _sectionIndex = 0;
  _SingleMetric _selectedMetric = _SingleMetric.weight;

  @override
  Widget build(BuildContext context) {
    return Consumer2<MeasurementProvider, PreferencesService>(
      builder: (context, provider, prefs, _) {
        final report = buildBodyReport(
          provider.measurements,
          heightCm: prefs.heightCm,
          goalWeightKg: prefs.goalWeightKg,
          weightUnit: prefs.weightUnit,
        );

        return MainPageWrapper(
          isLoading: provider.isLoading,
          isEmpty: provider.measurements.isEmpty,
          emptyMessage: t.bodyEmpty,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: borderPadding,
                  vertical: 8,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: M3EToggleButtonGroup(
                    key: const ValueKey('bodySectionToggle'),
                    type: M3EButtonGroupType.connected,
                    size: M3EButtonSize.xs,
                    selectedIndex: _sectionIndex,
                    onSelectedIndexChanged: (index) {
                      if (index != null) setState(() => _sectionIndex = index);
                    },
                    actions: [
                      M3EToggleButtonGroupAction(label: Text(t.bodyOverview)),
                      M3EToggleButtonGroupAction(label: Text(t.bodyTape)),
                      M3EToggleButtonGroupAction(label: Text(t.bodyProgress)),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: pagePadding,
                  child: switch (_sectionIndex) {
                    0 => _buildOverview(context, report, prefs),
                    1 => _buildTape(context, report, prefs),
                    _ => _buildProgress(context, report, prefs),
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverview(
    BuildContext context,
    BodyReport report,
    PreferencesService prefs,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final unit = prefs.weightUnit;
    final locale = context.intlLanguageTag;
    final scaleRows = _scaleRows(report, unit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (report.trend != null)
          M3ESegmentedColumn(
            padding: const EdgeInsets.only(top: 16),
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: colorScheme.surface,
            onTap: (_) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const WeightChartPage(),
              ),
            ),
            children: [
              _WeightGraphTile(report: report, unit: unit, locale: locale),
            ],
          ),
        if (report.goalProgress case final gp?)
          _GoalProgressCard(progress: gp, unit: unit),
        if (report.latestWeightDay != null) ...[
          _BmiCard(
            bmi: report.bmi,
            heightCm: prefs.heightCm,
            lengthUnit: prefs.lengthUnit,
          ),
          if (report.bmi != null)
            const BodyFactsCard(
              factIds: ['bmi_who_classes', 'bmi_body_fat_accuracy'],
            ),
        ],
        if (scaleRows.isNotEmpty) ...[
          M3ESegmentedColumn(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: colorScheme.surface,
            onTap: (_) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CompositionPage(),
              ),
            ),
            children: [
              for (final row in scaleRows)
                _BodyMetricTile(
                  icon: row.icon,
                  label: row.label,
                  value: row.value,
                  unit: row.unit,
                  dateLabel: formatShortDate(row.date, locale),
                  spots: row.spots,
                ),
            ],
          ),
          const BodyFactsCard(
            factIds: ['bia_single_person', 'bia_over_time'],
          ),
        ],
        if (report.latestWeightDay == null && report.tape.sessions.isNotEmpty)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: colorScheme.surface,
            children: [
              TappableListTile(
                leading: const Icon(Symbols.straighten_rounded),
                title: t.bodyTape,
                subtitle: formatFullDate(report.tape.latest!.date, locale),
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () => setState(() => _sectionIndex = 1),
              ),
            ],
          ),
        const SizedBox(height: 88),
      ],
    );
  }

  Widget _buildTape(
    BuildContext context,
    BodyReport report,
    PreferencesService prefs,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final lengthUnit = prefs.lengthUnit;
    final locale = context.intlLanguageTag;
    final tape = report.tape;

    if (tape.sessions.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: colorScheme.surface,
            children: [
              TappableListTile(
                leading: const Icon(Symbols.straighten_rounded),
                title: t.bodyTapeEmpty,
                subtitle: t.bodyAddTapeSubtitle,
                trailing: const Icon(Symbols.add_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => const NewTapePage(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 88),
        ],
      );
    }

    final latest = tape.latest!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        M3ESegmentedColumn(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: colorScheme.surface,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Symbols.straighten_rounded,
                        color: colorScheme.onSurface),
                    const SizedBox(width: 8),
                    Expanded(
                      child:
                          Text(t.bodyTape, style: theme.textTheme.titleMedium),
                    ),
                    Text(
                      formatFullDate(latest.date, locale),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final kind in MeasurementKind.tapeKinds)
                  if (latest.valuesCm[kind] case final cm?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              kind.localizedName,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          if (tape.deltasCm[kind] case final delta?) ...[
                            Text(
                              formatSignedLength(delta, lengthUnit),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Text(
                            formatLength(cm, lengthUnit),
                            style: theme.textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ],
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: colorScheme.surface,
          children: [
            TappableListTile(
              leading: const Icon(Symbols.percent_rounded),
              title: t.bodyWhr,
              subtitle: tape.whrDate != null
                  ? formatFullDate(tape.whrDate!, locale)
                  : t.bodyWhrMissing,
              trailing: tape.whr != null
                  ? Text(
                      tape.whr!.toStringAsFixed(2),
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(color: colorScheme.tertiary),
                    )
                  : null,
            ),
          ],
        ),
        const BodyFactsCard(
          factIds: [
            'whr_measurement',
            'whr_who_definition',
            'hormones_waist_hip',
          ],
        ),
        _NavyCard(
          navy: tape.navy,
          choice: prefs.navyFormula,
          onChoiceChanged: prefs.setNavyFormula,
          locale: locale,
        ),
        const BodyFactsCard(
          factIds: [
            'navy_body_fat_men',
            'navy_body_fat_women',
            'navy_body_fat_later_studies',
          ],
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: colorScheme.surface,
          children: [
            for (final session in tape.sessions.reversed)
              TappableListTile(
                title: formatFullDate(session.date, locale),
                subtitle: [
                  for (final entry in session.valuesCm.entries)
                    '${entry.key.localizedName}: ${formatLength(entry.value, lengthUnit)}',
                ].join(' · '),
                trailing: const Icon(Symbols.edit_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => NewTapePage(
                      initialDate: session.date,
                      initialValuesCm: session.valuesCm,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 88),
      ],
    );
  }

  Widget _buildProgress(
    BuildContext context,
    BodyReport report,
    PreferencesService prefs,
  ) {
    final unit = prefs.weightUnit;
    final locale = context.intlLanguageTag;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PhasesCard(phases: report.phases, unit: unit, locale: locale),
        _MilestonesCard(
          milestones: report.milestones,
          unit: unit,
          locale: locale,
        ),
        _SingleMetricCard(
          report: report,
          selected: _selectedMetric,
          onChanged: (m) => setState(() => _selectedMetric = m),
          unit: unit,
          locale: locale,
        ),
        if (report.yearlyCoverage.isNotEmpty)
          _YearlyCoverageCard(coverage: report.yearlyCoverage),
        const SizedBox(height: 88),
      ],
    );
  }

  List<
      ({
        IconData icon,
        String label,
        String value,
        String unit,
        Date date,
        List<FlSpot> spots,
      })> _scaleRows(BodyReport report, WeightUnit weightUnit) {
    final rows = <({
      IconData icon,
      String label,
      String value,
      String unit,
      Date date,
      List<FlSpot> spots,
    })>[];

    void addRow({
      required IconData icon,
      required String label,
      required String unitLabel,
      required double? Function(BodyDay) pick,
      int decimals = 1,
    }) {
      final matching = [
        for (final d in report.days)
          if (pick(d) case final v?) (d.date, v),
      ];
      if (matching.isEmpty) return;
      final tail = matching.length > 5
          ? matching.sublist(matching.length - 5)
          : matching;
      final spots = [
        for (var i = 0; i < tail.length; i++) FlSpot(i.toDouble(), tail[i].$2),
      ];
      rows.add((
        icon: icon,
        label: label,
        value: matching.last.$2.toStringAsFixed(decimals),
        unit: unitLabel,
        date: matching.last.$1,
        spots: spots,
      ));
    }

    addRow(
      icon: Symbols.percent_rounded,
      label: t.bodyFatPct,
      unitLabel: '%',
      pick: (d) => d.fatPct,
    );
    addRow(
      icon: Symbols.fitness_center_rounded,
      label: t.bodyLeanMass,
      unitLabel: weightUnit.localizedName,
      pick: (d) =>
          d.leanMassKg != null ? weightUnit.fromKg(d.leanMassKg!) : null,
    );
    addRow(
      icon: Symbols.accessibility_new_rounded,
      label: t.bodyMuscle,
      unitLabel: report.latestScaleDay?.muscleUnit == 'kg'
          ? weightUnit.localizedName
          : (report.latestScaleDay?.muscleUnit ?? ''),
      pick: (d) => d.muscle == null
          ? null
          : (d.muscleUnit == 'kg' ? weightUnit.fromKg(d.muscle!) : d.muscle!),
    );
    addRow(
      icon: Symbols.water_drop_rounded,
      label: t.bodyWaterPct,
      unitLabel: '%',
      pick: (d) => d.waterPct,
    );
    addRow(
      icon: Symbols.vital_signs_rounded,
      label: t.bodyVisceralFat,
      unitLabel: '',
      pick: (d) => d.visceralFat,
      decimals: 0,
    );
    addRow(
      icon: Symbols.skeleton_rounded,
      label: t.bodyBone,
      unitLabel: weightUnit.localizedName,
      pick: (d) => d.boneKg != null ? weightUnit.fromKg(d.boneKg!) : null,
    );

    return rows;
  }
}

/// @agent gemini-4-neon
class _WeightGraphTile extends StatelessWidget {
  final BodyReport report;
  final WeightUnit unit;
  final String locale;

  const _WeightGraphTile({
    required this.report,
    required this.unit,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trend = report.trend!;
    final weighed = [
      for (final d in report.days)
        if (d.weightKg != null) d,
    ];
    final cutoff = trend.date.subtract(const Duration(days: 84));
    final recent = [
      for (final d in weighed)
        if (!d.date.isBefore(cutoff)) d,
    ];
    final origin = recent.isNotEmpty ? recent.first.date : trend.date;
    final trendSpots = [
      for (final d in recent)
        if (d.trendWeightKg != null)
          FlSpot(
            d.date.differenceInDays(origin).toDouble(),
            unit.fromKg(d.trendWeightKg!),
          ),
    ];
    final rawSpots = [
      for (final d in recent)
        FlSpot(
          d.date.differenceInDays(origin).toDouble(),
          unit.fromKg(d.weightKg!),
        ),
    ];
    final goalY = report.goalProgress != null
        ? unit.fromKg(report.goalProgress!.goalKg)
        : null;

    final details = [
      t.bodyScaleRaw(value: formatWeight(trend.rawKg, unit)),
      t.bodyVsTrend(diff: formatSignedWeight(trend.diffRawKg, unit)),
      if (report.changeFromPeakKg != null && report.changeFromPeakKg != 0)
        '${t.bodySincePeak} ${formatSignedWeight(report.changeFromPeakKg!, unit)}',
      if (report.pace8wKgPerWeek != null)
        t.bodyPace8w(
          rate: formatSignedWeight(
            report.pace8wKgPerWeek!,
            unit,
            decimals: 2,
          ),
        ),
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Symbols.monitor_weight_rounded,
                  color: colorScheme.onSurface),
              const SizedBox(width: 8),
              Expanded(
                child:
                    Text(t.bodyTrendWeight, style: theme.textTheme.titleMedium),
              ),
              Text(
                formatShortDate(trend.date, locale),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(width: 8),
              Icon(Symbols.chevron_right_rounded, color: colorScheme.onSurface),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text.rich(
            TextSpan(
              text: unit.fromKg(trend.trendKg).toStringAsFixed(1),
              style: theme.textTheme.headlineMedium
                  ?.copyWith(color: colorScheme.tertiary),
              children: [
                TextSpan(
                  text: ' ${unit.localizedName}',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: colorScheme.tertiary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            details,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Text(
            t.bodyTrendSubtitle,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ),
        if (trendSpots.length >= 2) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 140,
            child: BabyWeightChart(
              trendSpots: trendSpots,
              rawSpots: rawSpots,
              goalY: goalY,
            ),
          ),
        ] else
          const SizedBox(height: 16),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _GoalProgressCard extends StatelessWidget {
  final GoalProgress progress;
  final WeightUnit unit;

  const _GoalProgressCard({required this.progress, required this.unit});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final goalText = progress.bmiAtGoal != null
        ? '${formatWeight(progress.goalKg, unit)} (${t.bodyBmi} ${progress.bmiAtGoal!.toStringAsFixed(1)})'
        : formatWeight(progress.goalKg, unit);

    return M3ESegmentedColumn(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Symbols.flag_rounded, color: colorScheme.onSurface),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${t.bodyGoalWeight}: $goalText',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              t.bodyGoalProgress(
                pct: progress.pctDone.toStringAsFixed(1),
                remaining: formatWeight(progress.remainingKg, unit),
              ),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (progress.pctDone / 100.0).clamp(0.0, 1.0),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  t.bodyGoalStart(value: formatWeight(progress.startKg, unit)),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                Text(
                  t.bodyGoalTrend(
                      value: formatWeight(progress.currentKg, unit)),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                Text(
                  t.bodyGoalTarget(value: formatWeight(progress.goalKg, unit)),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _BmiCard extends StatelessWidget {
  final double? bmi;
  final double? heightCm;
  final LengthUnit lengthUnit;

  const _BmiCard({
    required this.bmi,
    required this.heightCm,
    required this.lengthUnit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        TappableListTile(
          key: const ValueKey('bodyBmiTile'),
          leading: const Icon(Symbols.height_rounded),
          title: t.bodyBmi,
          subtitle: heightCm != null
              ? '${t.bodyHeight}: ${formatLength(heightCm!, lengthUnit)}'
              : t.bodyHeightMissing,
          trailing: bmi != null
              ? Text(
                  bmi!.toStringAsFixed(1),
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(color: colorScheme.tertiary),
                )
              : const Icon(Symbols.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const BodySettingsPage()),
          ),
        ),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _BodyMetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final String dateLabel;
  final List<FlSpot> spots;

  const _BodyMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.dateLabel,
    required this.spots,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: colorScheme.onSurface),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
            Text(dateLabel, style: theme.textTheme.bodyMedium),
            const SizedBox(width: 8),
            Icon(Symbols.chevron_right_rounded, color: colorScheme.onSurface),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text.rich(
              TextSpan(
                text: value,
                style: theme.textTheme.headlineSmall,
                children: [
                  if (unit.isNotEmpty)
                    TextSpan(
                      text: ' $unit',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 96,
              height: 48,
              child: BabyBarChartGraph(spots: spots),
            ),
          ],
        ),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _NavyCard extends StatelessWidget {
  final NavySummary? navy;
  final NavyFormulaChoice choice;
  final ValueChanged<NavyFormulaChoice> onChoiceChanged;
  final String locale;

  const _NavyCard({
    required this.navy,
    required this.choice,
    required this.onChoiceChanged,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final summary = navy;

    return M3ESegmentedColumn(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Symbols.calculate_rounded, color: colorScheme.onSurface),
                const SizedBox(width: 8),
                Expanded(
                  child:
                      Text(t.bodyNavyTitle, style: theme.textTheme.titleMedium),
                ),
                if (summary != null)
                  Text(
                    formatShortDate(summary.date, locale),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: M3EToggleButtonGroup(
                key: const ValueKey('navyFormulaToggle'),
                type: M3EButtonGroupType.connected,
                size: M3EButtonSize.xs,
                selectedIndex: choice.index,
                onSelectedIndexChanged: (i) {
                  if (i != null) onChoiceChanged(NavyFormulaChoice.values[i]);
                },
                actions: [
                  for (final c in NavyFormulaChoice.values)
                    M3EToggleButtonGroupAction(label: Text(c.localizedName)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (summary == null)
              Text(
                t.bodyNavyMissing(
                  fields: [
                    t.bodyHeight,
                    t.bodyNeck,
                    t.bodyWaistNavel,
                    t.bodyWaistNarrowest,
                    t.bodyHip,
                  ].join(', '),
                ),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              )
            else
              _buildEstimates(context, summary),
          ],
        ),
      ],
    );
  }

  Widget _buildEstimates(BuildContext context, NavySummary summary) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final showWomen =
        choice == NavyFormulaChoice.both || choice == NavyFormulaChoice.women;
    final showMen =
        choice == NavyFormulaChoice.both || choice == NavyFormulaChoice.men;

    final bothValid = choice == NavyFormulaChoice.both &&
        summary.women.status == NavyStatus.valid &&
        summary.men.status == NavyStatus.valid;
    final low = bothValid
        ? math.min(summary.women.bodyFatPct!, summary.men.bodyFatPct!)
        : null;
    final high = bothValid
        ? math.max(summary.women.bodyFatPct!, summary.men.bodyFatPct!)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bothValid) ...[
          Text(
            t.bodyNavyRange(
              low: low!.toStringAsFixed(1),
              high: high!.toStringAsFixed(1),
            ),
            style: theme.textTheme.headlineSmall
                ?.copyWith(color: colorScheme.tertiary),
          ),
          const SizedBox(height: 8),
        ],
        if (showWomen)
          _estimateRow(context, t.bodyNavyWomenLabel, summary.women),
        if (showMen) _estimateRow(context, t.bodyNavyMenLabel, summary.men),
      ],
    );
  }

  Widget _estimateRow(
      BuildContext context, String label, NavyEstimate estimate) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: switch (estimate.status) {
        NavyStatus.valid => Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
              Text(
                '${estimate.bodyFatPct!.toStringAsFixed(1)} %',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        NavyStatus.inputError => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Symbols.error_rounded, size: 18, color: colorScheme.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$label: ${t.bodyNavyInputError}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: colorScheme.error),
                ),
              ),
            ],
          ),
        NavyStatus.missingInputs => Text(
            '$label: ${t.bodyNavyMissing(fields: [
              if (estimate.missingHeight) t.bodyHeight,
              for (final k in estimate.missingKinds) k.localizedName,
            ].join(', '))}',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
      },
    );
  }
}

/// @agent gemini-4-neon
class _PhasesCard extends StatelessWidget {
  final LossPhases? phases;
  final WeightUnit unit;
  final String locale;

  const _PhasesCard({
    required this.phases,
    required this.unit,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final data = phases;

    if (data == null) {
      return M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.symmetric(vertical: 8),
        color: colorScheme.surface,
        children: [
          TappableListTile(
            leading: const Icon(Symbols.compare_arrows_rounded),
            title: t.bodyPhases,
            subtitle: t.bodyPhasesEmpty,
          ),
        ],
      );
    }

    final currentSpots = [
      for (final p in data.current.series)
        FlSpot(p.week.toDouble(), unit.fromKg(p.lossKg)),
    ];
    final previousSpots = data.previous == null
        ? const <FlSpot>[]
        : [
            for (final p in data.previous!.series)
              FlSpot(p.week.toDouble(), unit.fromKg(p.lossKg)),
          ];
    final allY = [
      for (final s in currentSpots) s.y,
      for (final s in previousSpots) s.y,
    ];
    final minY = math.min(0.0, allY.reduce(math.min)).floorToDouble();
    final maxY = math.max(1.0, (allY.reduce(math.max) + 1.0).ceilToDouble());
    final maxX = math.max(
      1.0,
      math.max(
        currentSpots.isEmpty ? 0.0 : currentSpots.last.x,
        previousSpots.isEmpty ? 0.0 : previousSpots.last.x,
      ),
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
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.bodyPhaseCurrent,
                          style: theme.textTheme.labelMedium
                              ?.copyWith(color: colorScheme.primary)),
                      Text(
                        formatSignedWeight(-data.current.lossKg, unit),
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        t.bodyPhaseSummary(
                          weeks: data.current.weeks,
                          start: formatShortDate(data.current.start, locale),
                        ),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (data.previous case final prev?)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.bodyPhasePrevious,
                            style: theme.textTheme.labelMedium
                                ?.copyWith(color: colorScheme.tertiary)),
                        Text(
                          formatSignedWeight(-prev.lossKg, unit),
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          t.bodyPhaseRange(
                            weeks: prev.weeks,
                            start: formatShortDate(prev.start, locale),
                            end: formatShortDate(prev.end, locale),
                          ),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 190,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: maxX,
                  minY: minY,
                  maxY: maxY,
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
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        getTitlesWidget: (v, _) => Text(
                          v.toStringAsFixed(0),
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        interval: math.max(1, (maxX / 4).ceilToDouble()),
                        getTitlesWidget: (v, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            'W${v.toInt()}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: currentSpots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: colorScheme.primary,
                      barWidth: 2.5,
                      dotData: const FlDotData(show: false),
                    ),
                    if (previousSpots.isNotEmpty)
                      LineChartBarData(
                        spots: previousSpots,
                        isCurved: true,
                        preventCurveOverShooting: true,
                        color: colorScheme.tertiary,
                        barWidth: 2,
                        dashArray: const [6, 4],
                        dotData: const FlDotData(show: false),
                      ),
                  ],
                ),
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
        MilestoneKind.bmi25 =>
          '${t.bodyBmi25} · ${formatWeight(m.targetKg, unit)}',
        MilestoneKind.goal =>
          '${t.bodyGoalWeight} · ${formatWeight(m.targetKg, unit)}',
        MilestoneKind.step =>
          '${m.stepValueInUnit!.toStringAsFixed(0)} ${unit.localizedName}',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    if (milestones.isEmpty) {
      return M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.symmetric(vertical: 8),
        color: colorScheme.surface,
        children: [
          TappableListTile(
            leading: const Icon(Symbols.flag_rounded),
            title: t.bodyMilestones,
            subtitle: t.bodyMilestonesEmpty,
          ),
        ],
      );
    }

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Text(t.bodyMilestones, style: theme.textTheme.titleMedium),
        ),
        for (final m in milestones)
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
                    date: formatFullDate(m.reachedDate!, locale),
                  )
                : t.bodyMilestoneRemaining(
                    remaining: formatWeight(m.remainingKg, unit),
                  ),
            trailing: Text(
              formatWeight(m.targetKg, unit),
              style: theme.textTheme.titleSmall,
            ),
          ),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _SingleMetricCard extends StatelessWidget {
  final BodyReport report;
  final _SingleMetric selected;
  final ValueChanged<_SingleMetric> onChanged;
  final WeightUnit unit;
  final String locale;

  const _SingleMetricCard({
    required this.report,
    required this.selected,
    required this.onChanged,
    required this.unit,
    required this.locale,
  });

  String _label(_SingleMetric m) => switch (m) {
        _SingleMetric.weight => '${t.bodyWeight} (${unit.localizedName})',
        _SingleMetric.trendWeight =>
          '${t.bodyTrendWeight} (${unit.localizedName})',
        _SingleMetric.fatPct => '${t.bodyFatPct} (%)',
        _SingleMetric.fatMass => '${t.bodyFatMass} (${unit.localizedName})',
        _SingleMetric.leanMass => '${t.bodyLeanMass} (${unit.localizedName})',
        _SingleMetric.waterPct => '${t.bodyWaterPct} (%)',
        _SingleMetric.muscle => t.bodyMuscle,
        _SingleMetric.visceralFat => t.bodyVisceralFat,
        _SingleMetric.bone => '${t.bodyBone} (${unit.localizedName})',
      };

  double? _pick(BodyDay d, _SingleMetric m) => switch (m) {
        _SingleMetric.weight =>
          d.weightKg != null ? unit.fromKg(d.weightKg!) : null,
        _SingleMetric.trendWeight =>
          d.trendWeightKg != null ? unit.fromKg(d.trendWeightKg!) : null,
        _SingleMetric.fatPct => d.fatPct,
        _SingleMetric.fatMass =>
          d.fatMassKg != null ? unit.fromKg(d.fatMassKg!) : null,
        _SingleMetric.leanMass =>
          d.leanMassKg != null ? unit.fromKg(d.leanMassKg!) : null,
        _SingleMetric.waterPct => d.waterPct,
        _SingleMetric.muscle => d.muscle == null
            ? null
            : (d.muscleUnit == 'kg' ? unit.fromKg(d.muscle!) : d.muscle!),
        _SingleMetric.visceralFat => d.visceralFat,
        _SingleMetric.bone => d.boneKg != null ? unit.fromKg(d.boneKg!) : null,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final points = <(Date, double)>[];
    final trendOverlay = <(Date, double)>[];
    for (final d in report.days) {
      final v = _pick(d, selected);
      if (v != null) points.add((d.date, v));
      if (selected == _SingleMetric.weight && d.trendWeightKg != null) {
        trendOverlay.add((d.date, unit.fromKg(d.trendWeightKg!)));
      }
    }

    return M3ESegmentedColumn(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(t.bodySingleMetric,
                      style: theme.textTheme.titleMedium),
                ),
                Flexible(
                  child: DropdownButton<_SingleMetric>(
                    key: const ValueKey('singleMetricDropdown'),
                    isExpanded: true,
                    value: selected,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final m in _SingleMetric.values)
                        DropdownMenuItem(
                          value: m,
                          child: Text(
                            _label(m),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (m) {
                      if (m != null) onChanged(m);
                    },
                  ),
                ),
              ],
            ),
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
                child: _buildChart(context, points, trendOverlay),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildChart(
    BuildContext context,
    List<(Date, double)> points,
    List<(Date, double)> trendOverlay,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final origin = points.first.$1;
    final spots = [
      for (final (d, v) in points)
        FlSpot(d.differenceInDays(origin).toDouble(), v),
    ];
    final overlaySpots = [
      for (final (d, v) in trendOverlay)
        FlSpot(d.differenceInDays(origin).toDouble(), v),
    ];
    final allY = [
      for (final s in spots) s.y,
      for (final s in overlaySpots) s.y,
    ];
    final minY = (allY.reduce(math.min) - 1.0).floorToDouble();
    final maxY = (allY.reduce(math.max) + 1.0).ceilToDouble();
    final maxX = math.max(1.0, spots.last.x);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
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
              reservedSize: 40,
              getTitlesWidget: (v, _) => Text(
                v.toStringAsFixed(0),
                style: theme.textTheme.labelSmall,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: math.max(1, maxX / 4),
              getTitlesWidget: (v, meta) => SideTitleWidget(
                meta: meta,
                child: Text(
                  formatShortDate(
                      origin.add(Duration(days: v.round())), locale),
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: spots.length > 2,
            preventCurveOverShooting: true,
            color: colorScheme.primary,
            barWidth: 2,
            dotData: FlDotData(show: spots.length <= 1),
            belowBarData: BarAreaData(
              show: true,
              color: colorScheme.primary.withValues(alpha: 0.14),
            ),
          ),
          if (overlaySpots.isNotEmpty)
            LineChartBarData(
              spots: overlaySpots,
              isCurved: overlaySpots.length > 2,
              preventCurveOverShooting: true,
              color: colorScheme.tertiary,
              barWidth: 2.5,
              dashArray: const [6, 4],
              dotData: const FlDotData(show: false),
            ),
        ],
      ),
    );
  }
}

/// @agent gemini-4-neon
class _YearlyCoverageCard extends StatelessWidget {
  final List<YearlyCoverage> coverage;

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
