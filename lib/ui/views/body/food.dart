import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/body/days_page.dart';
import 'package:mona/ui/views/body/energy_page.dart';
import 'package:mona/ui/views/body/food_day_card.dart';
import 'package:mona/ui/views/body/food_values_page.dart';
import 'package:mona/ui/views/body/foods_page.dart';
import 'package:mona/ui/views/body/macro_bar.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/summary_page.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/views/body/toggle_row.dart';
import 'package:mona/ui/views/body/tracking_calendar.dart';
import 'package:mona/ui/views/body/weeks_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class BodyFoodSection extends StatelessWidget {
  const BodyFoodSection({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = context.intlLanguageTag;
    final report = context.watchFoodReport();
    final latest = report.latestDay;
    void open(Widget page) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    Widget link(String key, IconData icon, String title, Widget page) =>
        TappableListTile(
          key: ValueKey(key),
          leading: Icon(icon),
          title: title,
          trailing: const Icon(Symbols.chevron_right_rounded),
          onTap: () => open(page),
        );
    Widget tiles(List<Widget> children) => M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: colorScheme.surface,
          children: children,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (latest == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(t.foodEmpty, textAlign: TextAlign.center),
          )
        else ...[
          FoodDayCard(
            key: const ValueKey('latestFoodDay'),
            title: latest.date == report.today
                ? t.soFarToday
                : latest.date.format(DateFormat.yMMMEd(locale)),
            day: latest,
            onTap: () => open(DayPage(latest.date)),
          ),
          if (report.averages.loggedDays > 0) _AverageCard(report),
          if (sharesOfTotals((kind) => latest[kind]) != null ||
              sharesOfTotals((kind) => report.averages[kind]) != null)
            const FactsCard(factIds: ['energy_of_macros']),
          tiles([
            TappableListTile(
              key: const ValueKey('energyTile'),
              leading: const Icon(Symbols.local_fire_department_rounded),
              title: t.energyOpen,
              subtitle: switch (report.energy?.balance?.expenditureKcal) {
                final kcal? => '${t.energyExpenditure} '
                    '${t.perDay(value: formatKcal(kcal, locale))}',
                null => null,
              },
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => open(const EnergyPage()),
            ),
          ]),
          if (report.weeks.isNotEmpty)
            tiles([
              for (final week in report.weeks.reversed.take(4))
                FoodWeekTile(week),
              link('allWeeks', Symbols.calendar_view_week_rounded, t.allWeeks,
                  const WeeksPage()),
            ]),
          if (report.mealShares.isNotEmpty) _MealShares(report),
          if (report.patternWindow.any((day) => day.isLogged))
            _WeekdayPattern(report),
          if (report.topFoods.isNotEmpty) _TopFoods(report),
        ],
        if (report.calendar.any((day) =>
            day.state == TrackedDay.food || day.state == TrackedDay.weightOnly))
          TrackingCalendar(report.calendar),
        tiles([
          if (latest != null) ...[
            link('searchFoods', Symbols.search_rounded, t.searchFoods,
                const FoodsPage()),
            link('foodValues', Symbols.show_chart_rounded, t.foodValues,
                const FoodValuesPage()),
          ],
          link(
              'allDays', Symbols.list_alt_rounded, t.allDays, const DaysPage()),
          link('shareSummary', Symbols.share_rounded, t.shareSummary,
              const SummaryPage()),
        ]),
        const SizedBox(height: 88),
      ],
    );
  }
}

/// @agent claude-opus-5-6
String _periodOf(List<FoodDay> window, String locale) =>
    formatPeriod(window.first.date, window.last.date, locale);

/// @agent claude-opus-5-6
class _AverageCard extends StatelessWidget {
  final FoodReport report;

  const _AverageCard(this.report);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.intlLanguageTag;
    final averages = report.averages;
    final energy = averages[MeasurementKind.energy];
    return TitledCard(
      title: t.averageOfDays(count: averages.loggedDays),
      subtitle: _periodOf(report.averageWindow, locale),
      children: [
        if (energy != null)
          Text(
            formatKcal(energy, locale),
            style: theme.textTheme.headlineMedium
                ?.copyWith(color: theme.colorScheme.tertiary),
          ),
        const SizedBox(height: 8),
        MacroBar((kind) => averages[kind]),
        for (final (name, value) in [
          if (averages[MeasurementKind.energyGoal] case final goal?)
            (t.energyGoal, formatKcal(goal, locale)),
          if (report.goalDays case (:final within, :final days))
            (t.upToGoal, t.upToGoalDays(within: within, days: days)),
          if (report.goalRuns case (:final longest, :final current)) ...[
            if (longest > 0) (t.longestGoalRun, t.enteredDays(count: longest)),
            if (current > 0) (t.currentGoalRun, t.enteredDays(count: current)),
          ],
          for (final kind in const [
            MeasurementKind.water,
            MeasurementKind.steps,
          ])
            if (averages[kind] case final value?)
              (
                t.averageOfValues(
                    name: kind.localizedName,
                    count: averages.daysWithValue[kind]!),
                kind.formatTotal(value, locale),
              ),
        ])
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ValueRow(name, value),
          ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _WithoutEnergy extends StatelessWidget {
  final List<FoodDay> days;

  const _WithoutEnergy(this.days);

  @override
  Widget build(BuildContext context) {
    final (value: _, :without) =
        sumOf(days.expand((day) => day.meals), 'energy_kcal');
    if (without == 0) return const SizedBox.shrink();
    return Text(
      t.foodWithoutValue(count: without),
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}

/// @agent claude-opus-5-6
class _MealShares extends StatelessWidget {
  final FoodReport report;

  const _MealShares(this.report);

  @override
  Widget build(BuildContext context) {
    final locale = context.intlLanguageTag;
    return TitledCard(
      title: t.mealShares,
      subtitle: _periodOf(report.patternWindow, locale),
      children: [
        for (final it in report.mealShares)
          ShareRow(
            label: it.daytime.localizedName,
            value: formatPercent(it.sharePct, locale),
            detail: t.mealAverage(
                count: it.days, kcal: formatKcal(it.averageKcal, locale)),
            fraction: it.sharePct / 100,
          ),
        _WithoutEnergy(report.patternWindow),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _WeekdayPattern extends StatefulWidget {
  final FoodReport report;

  const _WeekdayPattern(this.report);

  @override
  State<_WeekdayPattern> createState() => _WeekdayPatternState();
}

/// @agent claude-opus-5-6
class _WeekdayPatternState extends State<_WeekdayPattern> {
  static const _kinds = [
    MeasurementKind.energy,
    MeasurementKind.protein,
    MeasurementKind.steps,
  ];

  MeasurementKind _selected = MeasurementKind.energy;

  @override
  Widget build(BuildContext context) {
    final locale = context.intlLanguageTag;
    final weekdays = widget.report.weekdays;
    final kinds = [
      for (final kind in _kinds)
        if (weekdays.any((day) => day[kind] != null)) kind,
    ];
    final selected = kinds.contains(_selected) ? _selected : kinds.first;
    final values = [for (final day in weekdays) day[selected]];
    final highest = values.nonNulls.fold(0.0, math.max);
    final monday = Date(year: 2024);
    final format = DateFormat.EEEE(locale);
    return TitledCard(
      title: t.weekdayPattern,
      subtitle: _periodOf(widget.report.patternWindow, locale),
      children: [
        if (kinds.length > 1)
          ToggleRow(
            toggleKey: const ValueKey('weekdayToggle'),
            labels: [
              for (final kind in kinds)
                kind == MeasurementKind.energy ? t.energy : kind.localizedName,
            ],
            selected: kinds.indexOf(selected),
            onChanged: (index) => setState(() => _selected = kinds[index]),
          ),
        for (final (index, value) in values.indexed)
          if (value != null)
            ShareRow(
              label: monday.add(Duration(days: index)).format(format),
              value: selected.formatTotal(value, locale),
              fraction: highest == 0 ? 0 : value / highest,
            ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _TopFoods extends StatelessWidget {
  final FoodReport report;

  const _TopFoods(this.report);

  @override
  Widget build(BuildContext context) {
    final locale = context.intlLanguageTag;
    final foods = [
      for (final food in report.topFoods)
        if (food.sharePct != null) food,
    ].take(8);
    if (foods.isEmpty) return const SizedBox.shrink();
    return TitledCard(
      title: t.mostEnergyFrom,
      subtitle: _periodOf(report.patternWindow, locale),
      children: [
        for (final food in foods)
          ShareRow(
            label: food.name,
            value: formatPercent(food.sharePct!, locale),
            detail: [
              if (food.producer case final producer?) producer,
              t.timesEaten(count: food.meals.length),
            ].join(' · '),
            fraction: food.sharePct! / 100,
          ),
        _WithoutEnergy(report.patternWindow),
      ],
    );
  }
}
