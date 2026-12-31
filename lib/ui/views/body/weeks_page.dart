import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class FoodWeekTile extends StatelessWidget {
  final FoodWeek week;

  const FoodWeekTile(this.week, {super.key});

  static String details(FoodWeek week, WeightUnit unit, String locale) => [
        [
          t.loggedDays(count: week.averages.loggedDays),
          if (week.weightKg case final kg?) unit.format(kg, locale),
        ],
        [
          for (final kind in const [
            MeasurementKind.carbs,
            MeasurementKind.protein,
            MeasurementKind.fat,
          ])
            if (week.averages[kind] case final value?)
              '${kind.localizedName} ${kind.formatTotal(value, locale)}',
        ],
        for (final kind in const [MeasurementKind.water, MeasurementKind.steps])
          [
            if (week.averages[kind] case final value?)
              t.valueOnDays(
                value:
                    '${kind.localizedName} ${kind.formatTotal(value, locale)}',
                count: week.averages.daysWithValue[kind]!,
              ),
          ],
      ]
          .where((line) => line.isNotEmpty)
          .map((line) => line.join(' · '))
          .join('\n');

  @override
  Widget build(BuildContext context) {
    final locale = context.intlLanguageTag;
    final unit = context.select((PreferencesService p) => p.weightUnit);
    final energy = week.averages[MeasurementKind.energy];
    return ValueTile(
      title: formatPeriod(week.monday, week.sunday, locale),
      subtitle: details(week, unit, locale),
      value: energy == null ? null : formatKcal(energy, locale),
    );
  }
}

/// @agent claude-opus-5-6
class WeeksPage extends StatefulWidget {
  const WeeksPage({super.key});

  @override
  State<WeeksPage> createState() => _WeeksPageState();
}

/// @agent claude-opus-5-6
class _WeeksPageState extends State<WeeksPage> {
  BodyChartRange _range = BodyChartRange.sixMonths;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = context.intlLanguageTag;
    final weeks = context.watchFoodReport().weeks;
    final shown = filterByBodyRange(
      [
        for (final week in weeks)
          if (week.averages.loggedDays > 0) week,
      ],
      _range,
      (week) => week.monday,
    );
    final origin = shown.isEmpty ? null : shown.first.monday;
    List<FlSpot> spots(MeasurementKind kind) => [
          for (final week in shown)
            if (week.averages[kind] case final value?)
              FlSpot(week.monday.differenceInDays(origin!).toDouble(), value),
        ];
    final goal = spots(MeasurementKind.energyGoal);
    final series = [
      BodyChartSeries(
        label: t.energyIntake,
        spots: spots(MeasurementKind.energy),
        color: colorScheme.primary,
        unit: 'kcal',
        decimals: 0,
      ),
      if (goal.isNotEmpty)
        BodyChartSeries(
          label: t.energyGoal,
          spots: goal,
          color: colorScheme.tertiary,
          unit: 'kcal',
          style: ChartLineStyle.dashed,
          decimals: 0,
        ),
    ];

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.foodWeeks),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              if (origin != null)
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BodyRangeSelector(
                          selected: _range,
                          onChanged: (range) => setState(() => _range = range),
                        ),
                        TitledCard(
                          title: t.averagePerDay,
                          children: [
                            DatedChart(
                                series: series, origin: origin, locale: locale),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              SliverPadding(
                padding: pagePadding.copyWith(bottom: 24),
                sliver: SliverM3ESegmentedList(
                  padding: EdgeInsets.zero,
                  color: colorScheme.surface,
                  itemCount: weeks.length,
                  itemBuilder: (context, index) =>
                      FoodWeekTile(weeks[weeks.length - 1 - index]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
