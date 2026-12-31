import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/forecast_calculator.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/body/energy_page.dart';
import 'package:mona/ui/views/body/formula_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class ForecastFormulas extends StatelessWidget {
  final ForecastBasis basis;

  const ForecastFormulas(this.basis, {super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.intlLanguageTag;
    final (unit, hormones) = context.select((PreferencesService p) => (
          p.weightUnit,
          p.forecastPlan?.hormones ?? HormoneTherapy.none,
        ));
    final fatKg = basis.fatKg;
    final leanKg = basis.leanKg;
    final weightKg = fatKg + leanKg + basis.otherKg;
    final share = '${formatDecimal(100 * basis.digestionShare, locale)} %';

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: Theme.of(context).colorScheme.surface,
      children: [
        for (final (id, icon, title, page) in [
          (
            'expenditure',
            Symbols.local_fire_department_rounded,
            t.energyExpenditure,
            const EnergyPage(),
          ),
          (
            'resting',
            Symbols.bedtime_rounded,
            t.energyResting,
            FormulaPage(
              title: t.energyResting,
              steps: [
                restingFormula(leanKg: leanKg, fatKg: fatKg, localeTag: locale),
              ],
              factIds: const ['resting_energy_nelson'],
            ),
          ),
          (
            'digestion',
            Symbols.restaurant_rounded,
            t.forecastDigestion,
            FormulaPage(
              title: t.forecastDigestion,
              steps: [t.formulaDigestion],
              sourcedSteps: [
                basis.hasMacros
                    ? t.formulaDigestionShare(share: share)
                    : t.formulaDigestionMixed(share: share),
              ],
              factIds: [
                basis.hasMacros
                    ? 'digestion_energy_macros'
                    : 'digestion_energy_mixed',
              ],
            ),
          ),
          (
            'activity',
            Symbols.directions_walk_rounded,
            t.forecastActivity,
            FormulaPage(
              title: t.forecastActivity,
              steps: [
                t.formulaActivity(
                  kcal: formatKcal(basis.activityPerKg * weightKg, locale),
                  perKg: '${formatDecimal(
                    basis.activityPerKg * unit.toKg(1),
                    locale,
                  )} kcal',
                  unit: unit.localizedName,
                ),
                t.formulaActivityMeasured,
              ],
              sourcedSteps: [t.formulaActivityScales],
              factIds: const ['activity_energy_by_weight'],
            ),
          ),
          (
            'tissue',
            Symbols.pie_chart_rounded,
            t.forecastTissue,
            FormulaPage(
              title: t.forecastTissue,
              steps: [
                t.formulaTissueStart(
                  fat: unit.format(fatKg, locale),
                  lean: unit.format(leanKg, locale),
                ),
                t.formulaTissue,
              ],
              factIds: const [
                'weight_change_fat_and_lean',
                'energy_of_weight_change',
              ],
            ),
          ),
          if (hormones != HormoneTherapy.none)
            (
              'hormones',
              Symbols.medication_rounded,
              t.forecastHormones,
              FormulaPage(
                title: t.forecastHormones,
                steps: [t.formulaHormones, t.formulaHormonesMeasured],
                sourcedSteps: [t.formulaHormonesWeight],
                factIds: hormones == HormoneTherapy.transWomen
                    ? const [
                        'body_composition_trans_women',
                        'hormones_weight_two_years',
                      ]
                    : const ['body_composition_trans_men'],
              ),
            ),
          (
            'range',
            Symbols.height_rounded,
            t.forecastRange,
            FormulaPage(
              title: t.forecastRange,
              steps: [t.formulaRange],
              sourcedSteps: [
                t.formulaRangeShare(
                  share: formatPercent(
                      100 * energySpreadKcal(basis) / basis.expenditureKcal,
                      locale),
                  kcal: formatKcal(energySpreadKcal(basis), locale),
                ),
              ],
              factIds: const ['energy_need_uncertainty'],
            ),
          ),
          (
            'leftOut',
            Symbols.playlist_remove_rounded,
            t.forecastLeftOut,
            FormulaPage(
              title: t.forecastLeftOut,
              steps: [
                t.formulaLeftOutWater,
                t.formulaLeftOutAdaptation,
                t.formulaLeftOutActivity,
                t.formulaLeftOutGain,
                t.formulaLeftOutOther,
              ],
              factIds: const [
                'glycogen_and_water',
                'weight_loss_adaptation',
                'activity_compensation',
                'energy_of_weight_gain',
              ],
            ),
          ),
        ])
          TappableListTile(
            key: ValueKey('forecast_$id'),
            leading: MediaQuery.textScalerOf(context).scale(10) > 14
                ? null
                : Icon(icon),
            title: title,
            trailing: const Icon(Symbols.chevron_right_rounded),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => page)),
          ),
      ],
    );
  }
}
