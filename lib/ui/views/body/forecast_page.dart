import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/helpers/forecast_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/body_settings_page.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/forecast_formulas.dart';
import 'package:mona/ui/views/body/forecast_plan_page.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/views/body/toggle_row.dart';
import 'package:mona/ui/views/home/settings/time_on_hrt_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class ForecastPage extends StatefulWidget {
  const ForecastPage({super.key});

  @override
  State<ForecastPage> createState() => _ForecastPageState();
}

/// @agent claude-opus-5-6
class _ForecastPageState extends State<ForecastPage> {
  int _mass = 0;
  BodyChartRange _range = BodyChartRange.oneYear;

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Widget _tiles(List<Widget> children) => M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.symmetric(vertical: 8),
        color: Theme.of(context).colorScheme.surface,
        children: children,
      );

  Widget _link(String key, IconData icon, String title, Widget page,
          {String? subtitle}) =>
      TappableListTile(
        key: ValueKey(key),
        leading:
            MediaQuery.textScalerOf(context).scale(10) > 14 ? null : Icon(icon),
        title: title,
        subtitle: subtitle,
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: () => _open(page),
      );

  Widget _text(List<String> lines) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: contentInset, vertical: 8),
        child: Text(lines.join('\n'),
            style: Theme.of(context).textTheme.bodyMedium),
      );

  List<Widget> get _limit => [
        _text([
          t.forecastLimit(
              bmi: formatDecimal(Forecast.lowestBmi, context.intlLanguageTag)),
        ]),
        const FactsCard(factIds: ['bmi_who_classes']),
      ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final forecast = context.watchForecast();
    final hasPlan =
        context.select((PreferencesService p) => p.forecastPlan != null);
    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.forecast),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: ListView(
            padding: pagePadding.copyWith(bottom: 24),
            children: [
              if (forecast.isBelowLimit) ...[
                ..._limit,
                _tiles([
                  _link('forecastSettings', Symbols.tune_rounded,
                      t.bodyGoalWeight, const BodySettingsPage()),
                ]),
              ] else if (forecast.basis == null) ...[
                MissingCard(
                  title: t.forecastMissing,
                  missing:
                      forecast.localizedGaps(context.watchFoodReport().energy),
                ),
                _tiles([
                  if (forecast.gaps.contains(ForecastGap.height))
                    _link('forecastSettings', Symbols.tune_rounded,
                        t.bodyHeight, const BodySettingsPage()),
                  if (forecast.gaps.contains(ForecastGap.hormoneStart))
                    _link('forecastHormoneStart', Symbols.event_rounded,
                        t.hrtStartDate, const TimeOnHrtPage()),
                  if (hasPlan)
                    _link('forecastPlanTile', Symbols.edit_calendar_rounded,
                        t.forecastEditPlan, const ForecastPlanPage()),
                ]),
              ] else
                ..._forecastOf(forecast, forecast.basis!, forecast.course!,
                    hasPlan: hasPlan),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _forecastOf(
    Forecast forecast,
    ForecastBasis basis,
    ForecastCourse course, {
    required bool hasPlan,
  }) {
    final locale = context.intlLanguageTag;
    final unit = context.select((PreferencesService p) => p.weightUnit);
    final goalKg = context.watchBodyReport().goalProgress?.goalKg;
    final today = context.watchFoodReport().today;
    final (mass, valueOf) = switch (_mass) {
      0 => (t.bodyWeight, (ForecastDay day) => day.weightKg),
      1 => (t.bodyFatMass, (ForecastDay day) => day.fatKg),
      _ => (t.bodyLeanMass, (ForecastDay day) => day.leanKg),
    };
    final courses = [
      if (forecast.plan case final plan?) (t.forecastPlan, plan),
      (t.forecastPresent, forecast.present!),
    ];
    final lastDay = course.middle.days.length - 1;
    Date dateOf(int day) => basis.start.add(Duration(days: day));

    return [
      _text([
        t.forecastBasis(
          date: formatFullDate(basis.start, locale),
          weight: unit.format(course.middle.days.first.weightKg, locale),
          kcal: formatKcal(basis.expenditureKcal, locale),
        ),
        t.energyMeaning,
      ]),
      _tiles([
        _link(
          'forecastPlanTile',
          Symbols.edit_calendar_rounded,
          hasPlan ? t.forecastEditPlan : t.forecastMakePlan,
          const ForecastPlanPage(),
          subtitle: hasPlan ? null : t.forecastMakePlanHint,
        ),
      ]),
      const SizedBox(height: 8),
      ToggleRow(
        toggleKey: const ValueKey('forecastMassToggle'),
        labels: [t.bodyWeight, t.bodyFatMass, t.bodyLeanMass],
        selected: _mass,
        onChanged: (index) => setState(() => _mass = index),
      ),
      const SizedBox(height: 8),
      BodyRangeSelector(
        selected: _range,
        onChanged: (range) => setState(() => _range = range),
      ),
      TitledCard(
        title: mass,
        subtitle: t.forecastRangeHint,
        children: [
          DatedChart(
            origin: basis.start,
            locale: locale,
            series: _series(forecast, course, (kg) => unit.fromKg(kg), valueOf,
                unit.localizedName),
            referenceLines: [
              if (goalKg != null && _mass == 0)
                (
                  y: unit.fromKg(goalKg),
                  label: t.bodyGoalLegend(value: unit.format(goalKg, locale)),
                  color: Theme.of(context).colorScheme.outline,
                  style: ChartLineStyle.solid,
                ),
            ],
          ),
        ],
      ),
      if (courses.any((it) => it.$2.endsAtLimit)) ..._limit,
      if (lastDay < Forecast.days)
        _text([
          t.forecastEnds(date: formatFullDate(dateOf(lastDay), locale)),
        ]),
      for (final (name, it) in courses)
        if ([
          for (final ahead in const [28, 84, 182, 365, 730])
            if (today.daysSince(basis.start) + ahead case final day
                when day < it.middle.days.length)
              day,
        ]
            case final days when days.isNotEmpty)
          TitledCard(
            title: '$name: $mass',
            children: [
              for (final day in days)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: ValueRow(
                    formatFullDate(dateOf(day), locale),
                    switch (it.rangeAt(day, valueOf)) {
                      (:final low, :final high) =>
                        unit.formatRange(low, high, locale),
                    },
                  ),
                ),
            ],
          ),
      if (goalKg != null)
        TitledCard(
          title: t.bodyGoalLegend(value: unit.format(goalKg, locale)),
          children: [
            for (final (name, it) in courses)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ValueRow(
                    name, formatGoalDays(it.goalDays, basis.start, locale)),
              ),
          ],
        ),
      if (forecast.plan case final plan?)
        _tiles([
          for (final stage in plan.middle.stages)
            TappableListTile(
              leading: Icon(switch (stage.phase) {
                ForecastPhase.present => Symbols.trending_flat_rounded,
                ForecastPhase.plan => Symbols.edit_calendar_rounded,
                ForecastPhase.transition => Symbols.stairs_rounded,
                ForecastPhase.upkeep => Symbols.balance_rounded,
              }),
              title: stage.phase.localizedName,
              subtitle: [
                '${formatFullDate(dateOf(stage.day), locale)}, '
                    '${t.forecastStageWeight(weight: unit.format(stage.weightKg, locale))}',
                switch (formatKcalRange(stage.fromKcal, stage.toKcal, locale)) {
                  final kcal => switch (stage.phase) {
                      ForecastPhase.present ||
                      ForecastPhase.plan =>
                        t.forecastStageFood(kcal: kcal),
                      ForecastPhase.transition =>
                        t.forecastStageTransition(kcal: kcal),
                      ForecastPhase.upkeep => t.forecastStageUpkeep(kcal: kcal),
                    },
                },
              ].join('\n'),
            ),
        ]),
      ForecastFormulas(basis),
    ];
  }

  List<BodyChartSeries> _series(
    Forecast forecast,
    ForecastCourse course,
    double Function(double kg) inUnit,
    double Function(ForecastDay day) valueOf,
    String unitName,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final end = _range.days ?? Forecast.days;
    final step = end > 84 ? 7 : 1;
    List<FlSpot> spots(int last, double Function(int day) kgOn) => [
          for (var day = 0; day < last; day += step)
            FlSpot(day.toDouble(), inUnit(kgOn(day))),
          FlSpot(last.toDouble(), inUnit(kgOn(last))),
        ];
    int lastOf(ForecastRun run) => math.min(end, run.days.length - 1);
    List<FlSpot> middleOf(ForecastCourse it) =>
        spots(lastOf(it.middle), (day) => valueOf(it.middle.dayAt(day)));

    BodyChartSeries line(
      String label,
      List<FlSpot> spots,
      Color color,
      ChartLineStyle style,
    ) =>
        BodyChartSeries(
          label: label,
          spots: spots,
          color: color,
          style: style,
          unit: unitName,
        );
    return [
      if (forecast.plan case final plan?)
        line(t.forecastPlan, middleOf(plan), colorScheme.primary,
            ChartLineStyle.solid),
      line(t.forecastPresent, middleOf(forecast.present!), colorScheme.tertiary,
          ChartLineStyle.dashed),
      line(
          t.forecastFrom,
          spots(
              lastOf(course.middle), (day) => course.rangeAt(day, valueOf).low),
          colorScheme.secondary,
          ChartLineStyle.dotted),
      line(
          t.forecastTo,
          spots(lastOf(course.middle),
              (day) => course.rangeAt(day, valueOf).high),
          colorScheme.secondary,
          ChartLineStyle.dotted),
    ];
  }
}
