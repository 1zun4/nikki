import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/views/body/weeks_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

/// @agent claude-opus-5-6
String summaryText(
  BodyReport body,
  FoodReport food, {
  required WeightUnit weightUnit,
  required String locale,
}) {
  final date = DateFormat.yMMMd(locale);
  String percent(double value) => '${formatDecimal(value, locale)} %';

  final weight = [
    if (body.trend case final trend?) ...[
      '${trend.date.format(date)}: ${weightUnit.format(trend.rawKg, locale)}',
      if (trend.delta30dKg case final change?)
        t.summaryTrend(
          value: weightUnit.format(trend.trendKg, locale),
          change: weightUnit.formatSigned(change, locale),
        ),
    ],
    if (body.latestScaleDay case final day?) ...[
      if (day.fatPct case final pct?)
        '${t.bodyFatPct} ${percent(pct)} (${day.date.format(date)})',
    ],
  ];

  final averages = food.averages;
  final shares = sharesOfTotals((kind) => averages[kind]);
  final eaten = [
    if (averages.loggedDays > 0) ...[
      '${t.averageOfDays(count: averages.loggedDays)}, '
          '${formatPeriod(food.averageWindow.first.date, food.averageWindow.last.date, locale)}',
      for (final (kind, share) in [
        (MeasurementKind.energy, null),
        (MeasurementKind.energyGoal, null),
        (MeasurementKind.carbs, shares?.carbs),
        (MeasurementKind.protein, shares?.protein),
        (MeasurementKind.fat, shares?.fat),
      ])
        if (averages[kind] case final value?)
          [
            '${kind.localizedName}: ${kind.formatTotal(value, locale)}',
            if (share != null) '(${formatPercent(share, locale)})',
          ].join(' '),
      if (food.goalDays case (:final within, :final days))
        '${t.upToGoal}: ${t.upToGoalDays(within: within, days: days)}',
    ],
    for (final kind in const [MeasurementKind.water, MeasurementKind.steps])
      if (averages[kind] case final value?)
        '${t.averageOfValues(name: kind.localizedName, count: averages.daysWithValue[kind]!)}: '
            '${kind.formatTotal(value, locale)}',
    if (food.mealShares.isNotEmpty)
      '${t.mealShares}: ${[
        for (final it in food.mealShares)
          '${it.daytime.localizedName} ${formatPercent(it.sharePct, locale)}',
      ].join(', ')}',
  ];

  final period = food.energy;
  final balance = period?.balance;
  final energy = [
    if (period != null && balance != null) ...[
      '${t.energyEstimate}, ${formatPeriod(period.start, period.end, locale)}',
      '${t.energyIntake}: ${formatKcal(period.intakeKcal!, locale)}',
      '${t.energyExpenditure}: ${formatKcal(balance.expenditureKcal, locale)}',
      '${t.energyBalance}: ${formatKcal(balance.kcalPerDay, locale, signed: true)}',
    ],
  ];

  final weeks = [
    for (final week in food.weeks.reversed.take(6))
      [
        '${formatPeriod(week.monday, week.sunday, locale)}:',
        if (week.averages[MeasurementKind.energy] case final kcal?)
          '${formatKcal(kcal, locale)} ·',
        FoodWeekTile.details(week, weightUnit, locale),
      ].join(' '),
  ];

  return [
    for (final (title, lines) in [
      (t.bodyWeight, weight),
      (t.bodyFood, eaten),
      (t.energy, energy),
      (t.summaryLastWeeks, weeks),
    ])
      if (lines.isNotEmpty) [title, ...lines].join('\n'),
  ].join('\n\n');
}

/// @agent claude-opus-5-6
class SummaryPage extends StatelessWidget {
  const SummaryPage({super.key});

  Future<void> _share(BuildContext context, String text) async {
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    try {
      await Share.share(
        text,
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(t.shareFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final food = context.watchFoodReport();
    final text = summaryText(
      context.watchBodyReport(),
      food,
      weightUnit: context.select((PreferencesService p) => p.weightUnit),
      locale: context.intlLanguageTag,
    );
    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.summary),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: ListView(
            padding: pagePadding.copyWith(bottom: 24),
            children: [
              if (text.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(t.bodyEmpty),
                )
              else ...[
                TitledCard(
                  title: t.summary,
                  subtitle: t.summaryHint,
                  children: [
                    SelectableText(text, key: const ValueKey('summaryText')),
                  ],
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (context) => FilledButton.icon(
                    key: const ValueKey('shareSummaryText'),
                    icon: const Icon(Symbols.share_rounded),
                    label: Text(t.shareText),
                    onPressed: () => _share(context, text),
                  ),
                ),
                const SizedBox(height: 8),
                FactsCard(
                  factIds: [
                    if (sharesOfTotals((kind) => food.averages[kind]) != null)
                      'energy_of_macros',
                    if (food.energy?.balance != null) ...[
                      'energy_of_weight_change',
                      'weight_change_fat_and_lean',
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
