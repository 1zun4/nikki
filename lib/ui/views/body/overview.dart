import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/body_settings_page.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/composition_page.dart';
import 'package:mona/ui/views/body/forecast_page.dart';
import 'package:mona/ui/views/body/scale_values.dart';
import 'package:mona/ui/views/body/weight_chart_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class BodyOverviewSection extends StatelessWidget {
  final BodyReport report;
  final WeightUnit weightUnit;
  final LengthUnit lengthUnit;
  final double? heightCm;
  final VoidCallback onOpenTape;

  const BodyOverviewSection({
    super.key,
    required this.report,
    required this.weightUnit,
    required this.lengthUnit,
    required this.heightCm,
    required this.onOpenTape,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = context.intlLanguageTag;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (report.trend != null)
          MergeSemantics(
            child: Semantics(
              button: true,
              child: M3ESegmentedColumn(
                padding: const EdgeInsets.only(top: 16),
                margin: const EdgeInsets.symmetric(vertical: 8),
                color: colorScheme.surface,
                onTap: (_) => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WeightChartPage(),
                  ),
                ),
                children: [
                  _WeightGraphTile(
                    report: report,
                    unit: weightUnit,
                    locale: locale,
                  ),
                ],
              ),
            ),
          ),
        if (report.goalProgress case final gp?)
          _GoalProgressCard(progress: gp, unit: weightUnit, locale: locale),
        if (report.latestWeightDay != null) ...[
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: colorScheme.surface,
            children: [
              TappableListTile(
                key: const ValueKey('forecastTile'),
                leading: const Icon(Symbols.timeline_rounded),
                title: t.forecast,
                subtitle: t.forecastSubtitle,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ForecastPage(),
                  ),
                ),
              ),
            ],
          ),
          _BmiCard(
            bmi: report.bmi,
            heightCm: heightCm,
            lengthUnit: lengthUnit,
            locale: locale,
          ),
          if (report.bmi != null)
            const FactsCard(
              factIds: ['bmi_who_classes', 'bmi_body_fat_accuracy'],
            ),
        ],
        if (report.latestScaleDay != null) ...[
          ScaleValues(
            days: report.days,
            unit: weightUnit,
            locale: locale,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CompositionPage(),
              ),
            ),
          ),
          const FactsCard(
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
                subtitle: report.tape.sessions.last.date
                    .format(DateFormat.yMMMd(locale)),
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: onOpenTape,
              ),
            ],
          ),
        const SizedBox(height: 88),
      ],
    );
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
    final belowPeakKg =
        report.changeFromPeakKg != null && report.changeFromPeakKg! < -0.05
            ? -report.changeFromPeakKg!
            : null;

    final firstTrendKg = recent.isNotEmpty
        ? (recent.first.trendWeightKg ?? recent.first.weightKg!)
        : trend.trendKg;
    final sparklineSummary = chartSummaryText(
      title: t.bodyWeight,
      start: origin,
      end: trend.date,
      firstValue: unit.format(firstTrendKg, locale),
      lastValue: unit.format(trend.trendKg, locale),
      locale: locale,
    );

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
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(t.bodyTrendWeight, style: theme.textTheme.titleMedium),
                    Text(
                      trend.date.format(DateFormat.MMMd(locale)),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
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
              text: formatDecimal(unit.fromKg(trend.trendKg), locale),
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
            t.bodyLastWeighed(value: unit.format(trend.rawKg, locale)),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ),
        if (belowPeakKg != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Text(
              t.bodyBelowPeak(diff: unit.format(belowPeakKg, locale)),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        if (trendSpots.length >= 2) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 140,
            child: BodySparkline(
              trendSpots: trendSpots,
              rawSpots: rawSpots,
              goalY: goalY,
              semanticsLabel: sparklineSummary,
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
  final String locale;

  const _GoalProgressCard({
    required this.progress,
    required this.unit,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final goalText = progress.bmiAtGoal != null
        ? '${unit.format(progress.goalKg, locale)} (${t.bodyBmi} ${formatDecimal(progress.bmiAtGoal!, locale)})'
        : unit.format(progress.goalKg, locale);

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
                pct: formatDecimal(progress.pctDone, locale),
                remaining: unit.format(progress.remainingKg, locale),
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
                  t.bodyGoalStart(value: unit.format(progress.startKg, locale)),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                Text(
                  t.bodyGoalTrend(
                      value: unit.format(progress.currentKg, locale)),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                Text(
                  t.bodyGoalTarget(value: unit.format(progress.goalKg, locale)),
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
  final String locale;

  const _BmiCard({
    required this.bmi,
    required this.heightCm,
    required this.lengthUnit,
    required this.locale,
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
              ? '${t.bodyHeight}: ${lengthUnit.format(heightCm!, locale)}'
              : t.bodyHeightMissing,
          trailing: bmi != null
              ? Text(
                  formatDecimal(bmi!, locale),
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
