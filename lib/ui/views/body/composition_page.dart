import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/data/model/body_units.dart';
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
class CompositionPage extends StatefulWidget {
  const CompositionPage({super.key});

  @override
  State<CompositionPage> createState() => _CompositionPageState();
}

/// @agent gemini-4-neon
class _CompositionPageState extends State<CompositionPage> {
  int _tabIndex = 0;
  BodyChartRange _range = BodyChartRange.sixMonths;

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

    final scaleDays = [
      for (final d in report.days)
        if (d.hasScaleValues) d,
    ];
    final filtered = _filterByRange(scaleDays);
    final latest = report.latestScaleDay;

    return Scaffold(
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
            M3EToggleButtonGroup(
              key: const ValueKey('compositionTabToggle'),
              type: M3EButtonGroupType.connected,
              size: M3EButtonSize.xs,
              selectedIndex: _tabIndex,
              onSelectedIndexChanged: (i) {
                if (i != null) setState(() => _tabIndex = i);
              },
              actions: [
                M3EToggleButtonGroupAction(label: Text(t.bodyCompositionMass)),
                M3EToggleButtonGroupAction(label: Text(t.bodyCompositionRates)),
              ],
            ),
            const SizedBox(height: 8),
            BodyRangeSelector(
              selected: _range,
              onChanged: (r) => setState(() => _range = r),
            ),
            const SizedBox(height: 12),
            if (filtered.isNotEmpty)
              M3ESegmentedColumn(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.symmetric(vertical: 8),
                color: colorScheme.surface,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LegendRow(
                        items: _tabIndex == 0
                            ? [
                                (t.bodyLeanMass, colorScheme.primary, false),
                                (t.bodyFatMass, colorScheme.tertiary, true),
                              ]
                            : [
                                (t.bodyFatPct, colorScheme.tertiary, false),
                                (t.bodyWaterPct, colorScheme.primary, true),
                                (t.bodyMuscle, colorScheme.secondary, false),
                              ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 230,
                        child: _buildChart(
                          context: context,
                          days: filtered,
                          unit: unit,
                          locale: locale,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            if (latest != null)
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: const EdgeInsets.symmetric(vertical: 8),
                color: colorScheme.surface,
                children: [
                  if (latest.fatPct != null)
                    TappableListTile(
                      title: t.bodyFatPct,
                      subtitle: latest.fatMassKg != null
                          ? formatWeight(latest.fatMassKg!, unit)
                          : null,
                      trailing: Text(
                        '${latest.fatPct!.toStringAsFixed(1)} %',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  if (latest.leanMassKg != null)
                    TappableListTile(
                      title: t.bodyLeanMass,
                      trailing: Text(
                        formatWeight(latest.leanMassKg!, unit),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  if (latest.muscle != null)
                    TappableListTile(
                      title: t.bodyMuscle,
                      trailing: Text(
                        latest.muscleUnit == 'kg'
                            ? formatWeight(latest.muscle!, unit)
                            : '${latest.muscle!.toStringAsFixed(1)}${latest.muscleUnit?.isNotEmpty == true ? ' ${latest.muscleUnit}' : ''}',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  if (latest.waterPct != null)
                    TappableListTile(
                      title: t.bodyWaterPct,
                      trailing: Text(
                        '${latest.waterPct!.toStringAsFixed(1)} %',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  if (latest.visceralFat != null)
                    TappableListTile(
                      title: t.bodyVisceralFat,
                      trailing: Text(
                        latest.visceralFat!.toStringAsFixed(0),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  if (latest.boneKg != null)
                    TappableListTile(
                      title: t.bodyBone,
                      trailing: Text(
                        formatWeight(latest.boneKg!, unit),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                ],
              ),
            const BodyFactsCard(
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
    );
  }

  List<BodyDay> _filterByRange(List<BodyDay> items) {
    final days = _range.days;
    if (days == null || items.isEmpty) return items;
    final cutoff = items.last.date.subtract(Duration(days: days));
    return [
      for (final d in items)
        if (!d.date.isBefore(cutoff)) d,
    ];
  }

  Widget _buildChart({
    required BuildContext context,
    required List<BodyDay> days,
    required WeightUnit unit,
    required String locale,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final origin = days.first.date;
    final bars = <LineChartBarData>[];
    final allY = <double>[];

    List<FlSpot> spotsOf(double? Function(BodyDay) pick) {
      final list = <FlSpot>[];
      for (final d in days) {
        final v = pick(d);
        if (v != null) {
          final x = d.date.differenceInDays(origin).toDouble();
          list.add(FlSpot(x, v));
          allY.add(v);
        }
      }
      return list;
    }

    if (_tabIndex == 0) {
      final lean = spotsOf(
          (d) => d.leanMassKg != null ? unit.fromKg(d.leanMassKg!) : null);
      final fat = spotsOf(
          (d) => d.fatMassKg != null ? unit.fromKg(d.fatMassKg!) : null);
      if (lean.isNotEmpty) {
        bars.add(LineChartBarData(
          spots: lean,
          isCurved: lean.length > 2,
          preventCurveOverShooting: true,
          color: colorScheme.primary,
          barWidth: 2.5,
          dotData: FlDotData(show: lean.length <= 1),
          belowBarData: BarAreaData(
            show: true,
            color: colorScheme.primary.withValues(alpha: 0.14),
          ),
        ));
      }
      if (fat.isNotEmpty) {
        bars.add(LineChartBarData(
          spots: fat,
          isCurved: fat.length > 2,
          preventCurveOverShooting: true,
          color: colorScheme.tertiary,
          barWidth: 2.5,
          dashArray: const [6, 4],
          dotData: FlDotData(show: fat.length <= 1),
          belowBarData: BarAreaData(
            show: true,
            color: colorScheme.tertiary.withValues(alpha: 0.14),
          ),
        ));
      }
    } else {
      final fatPct = spotsOf((d) => d.fatPct);
      final waterPct = spotsOf((d) => d.waterPct);
      final muscle = spotsOf((d) => d.muscle);
      if (fatPct.isNotEmpty) {
        bars.add(LineChartBarData(
          spots: fatPct,
          isCurved: fatPct.length > 2,
          preventCurveOverShooting: true,
          color: colorScheme.tertiary,
          barWidth: 2.5,
          dotData: FlDotData(show: fatPct.length <= 1),
        ));
      }
      if (waterPct.isNotEmpty) {
        bars.add(LineChartBarData(
          spots: waterPct,
          isCurved: waterPct.length > 2,
          preventCurveOverShooting: true,
          color: colorScheme.primary,
          barWidth: 2.5,
          dashArray: const [6, 4],
          dotData: FlDotData(show: waterPct.length <= 1),
        ));
      }
      if (muscle.isNotEmpty) {
        bars.add(LineChartBarData(
          spots: muscle,
          isCurved: muscle.length > 2,
          preventCurveOverShooting: true,
          color: colorScheme.secondary,
          barWidth: 2,
          dotData: FlDotData(show: muscle.length <= 1),
        ));
      }
    }

    if (bars.isEmpty || allY.isEmpty) return const SizedBox.shrink();
    final minY = math.max(0.0, (allY.reduce(math.min) - 2.0).floorToDouble());
    final maxY = (allY.reduce(math.max) + 2.0).ceilToDouble();
    final maxX =
        math.max(1.0, days.last.date.differenceInDays(origin).toDouble());
    final suffix = _tabIndex == 0 ? ' ${unit.localizedName}' : '';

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
              reservedSize: 28,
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
        lineBarsData: bars,
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colorScheme.tertiaryContainer,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${formatShortDate(origin.add(Duration(days: s.x.round())), locale)}: ${s.y.toStringAsFixed(1)}$suffix',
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

/// @agent gemini-4-neon
class _LegendRow extends StatelessWidget {
  final List<(String label, Color color, bool dashed)> items;

  const _LegendRow({required this.items});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        for (final (label, color, dashed) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 18,
                height: 3,
                child: dashed
                    ? Row(
                        children: [
                          Expanded(child: ColoredBox(color: color)),
                          const SizedBox(width: 3),
                          Expanded(child: ColoredBox(color: color)),
                        ],
                      )
                    : ColoredBox(color: color),
              ),
              const SizedBox(width: 6),
              Text(label, style: style),
            ],
          ),
      ],
    );
  }
}
