import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

typedef _Formula = ({
  String id,
  IconData icon,
  String name,
  double kcal,
  bool signed,
  List<String> steps,
  List<String> factIds,
});

/// @agent claude-opus-5-6
class EnergyPage extends StatelessWidget {
  const EnergyPage({super.key});

  List<_Formula> _formulas(EnergyPeriod period, String locale) {
    String kcal(double value, {bool signed = false}) =>
        formatKcal(value, locale, signed: signed);
    String kg(double value, {bool signed = false}) =>
        '${formatDecimal(value, locale, decimals: 2, signed: signed)} '
        '${WeightUnit.kg.localizedName}';
    String number(double value) => formatDecimal(value, locale);
    String kJ(double value) =>
        '${formatDecimal(value, locale, decimals: 0)} kJ';

    final intake = period.intakeKcal;
    final balance = period.balance;
    return [
      if (balance != null)
        (
          id: 'expenditure',
          icon: Symbols.local_fire_department_rounded,
          name: t.energyExpenditure,
          kcal: balance.expenditureKcal,
          signed: false,
          steps: [
            t.formulaExpenditure(
              intake: kcal(intake!),
              balance: kcal(balance.kcalPerDay, signed: true),
              expenditure: kcal(balance.expenditureKcal),
            ),
            t.energyUnlogged,
          ],
          factIds: ['energy_of_weight_change', 'weight_change_fat_and_lean'],
        ),
      if (intake != null)
        (
          id: 'intake',
          icon: Symbols.restaurant_rounded,
          name: t.energyIntake,
          kcal: intake,
          signed: false,
          steps: [
            t.formulaIntake(days: period.loggedDays, kcal: kcal(intake)),
          ],
          factIds: [],
        ),
      if (balance != null) ...[
        (
          id: 'balance',
          icon: Symbols.balance_rounded,
          name: t.energyBalance,
          kcal: balance.kcalPerDay,
          signed: true,
          steps: [
            t.formulaWeight(
              count: period.weighInDays,
              days: EnergyPeriod.days,
              change: kg(period.changeKg!, signed: true),
              start: kg(period.startKg!),
            ),
            t.formulaFat(
              pct: '${number(period.fatPct!)} %',
              start: kg(period.startKg!),
              fat: kg(balance.fatKg),
            ),
            t.formulaSplit(
              fat: kg(balance.fatChangeKg, signed: true),
              lean: kg(balance.leanChangeKg, signed: true),
            ),
            '(${kg(balance.fatChangeKg)} × ${kJ(39500)} + '
                '${kg(balance.leanChangeKg)} × ${kJ(7600)}) ÷ '
                '${formatDecimal(4.184, locale, decimals: 3)} ÷ '
                '${EnergyPeriod.days} = '
                '${kcal(balance.kcalPerDay, signed: true)}',
          ],
          factIds: ['weight_change_fat_and_lean', 'energy_of_weight_change'],
        ),
        (
          id: 'resting',
          icon: Symbols.bedtime_rounded,
          name: t.energyResting,
          kcal: balance.restingKcal,
          signed: false,
          steps: [
            '${t.bodyLeanMass} ${kg(balance.leanKg)}, '
                '${t.bodyFatMass} ${kg(balance.fatKg)}',
            '(1114 + ${number(90.4)} × ${number(balance.leanKg)} + '
                '${number(13.2)} × ${number(balance.fatKg)}) kJ ÷ '
                '${formatDecimal(4.184, locale, decimals: 3)} = '
                '${kcal(balance.restingKcal)}',
          ],
          factIds: ['resting_energy_nelson'],
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = context.intlLanguageTag;
    final report = context.watchFoodReport();
    final period = report.energy;
    final weeks = [
      for (final week in report.energyWeeks)
        if (week.balance != null) week,
    ];

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.energy),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: ListView(
            padding: pagePadding.copyWith(bottom: 24),
            children: [
              if (period == null)
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(t.foodEmpty),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: contentInset, vertical: 8),
                  child: Text(
                    [
                      formatPeriod(period.start, period.end, locale),
                      if (period.balance != null) ...[
                        t.energyEstimate,
                        t.energyMeaning,
                        t.energySpread,
                        t.energyUnlogged,
                      ],
                    ].join('\n'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                M3ESegmentedColumn(
                  padding: EdgeInsets.zero,
                  color: colorScheme.surface,
                  children: [
                    for (final formula in _formulas(period, locale))
                      TappableListTile(
                        key: ValueKey('energy_${formula.id}'),
                        leading: Icon(formula.icon),
                        title: formula.name,
                        subtitle: t.perDay(
                          value: formatKcal(formula.kcal, locale,
                              signed: formula.signed),
                        ),
                        trailing: const Icon(Symbols.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => _FormulaPage(formula)),
                        ),
                      ),
                  ],
                ),
                if (period.gaps.isNotEmpty)
                  TitledCard(
                    title: t.energyMissing,
                    children: [
                      for (final gap in period.localizedGaps)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Symbols.radio_button_unchecked_rounded,
                                  size: 20),
                              const SizedBox(width: 8),
                              Expanded(child: Text(gap)),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
              if (weeks.length >= 2)
                TitledCard(
                  title: t.averagePerDay,
                  subtitle: t.energyChartHint,
                  children: [
                    DatedChart(
                      origin: weeks.first.end,
                      locale: locale,
                      series: [
                        for (final (label, color, style, valueOf) in [
                          (
                            t.energyExpenditure,
                            colorScheme.tertiary,
                            ChartLineStyle.dashed,
                            (EnergyPeriod it) => it.balance!.expenditureKcal,
                          ),
                          (
                            t.energyIntake,
                            colorScheme.primary,
                            ChartLineStyle.solid,
                            (EnergyPeriod it) => it.intakeKcal!,
                          ),
                        ])
                          BodyChartSeries(
                            label: label,
                            color: color,
                            style: style,
                            unit: 'kcal',
                            decimals: 0,
                            spots: [
                              for (final week in weeks)
                                FlSpot(
                                  week.end
                                      .differenceInDays(weeks.first.end)
                                      .toDouble(),
                                  valueOf(week),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _FormulaPage extends StatelessWidget {
  final _Formula formula;

  const _FormulaPage(this.formula);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(formula.name),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: ListView(
            padding: pagePadding.copyWith(bottom: 24),
            children: [
              TitledCard(
                title: t.howCalculated,
                children: [
                  for (final step in formula.steps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(step),
                    ),
                ],
              ),
              FactsCard(factIds: formula.factIds),
            ],
          ),
        ),
      ),
    );
  }
}
