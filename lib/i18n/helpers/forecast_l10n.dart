import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension ForecastL10n on Forecast {
  List<String> localizedGaps(EnergyPeriod? period) => [
        if (period == null) t.foodEmpty else ...period.localizedGaps,
        for (final gap in gaps)
          switch (gap) {
            ForecastGap.height => t.forecastNeedsHeight,
            ForecastGap.recentFood =>
              t.forecastNeedsFood(days: Forecast.newestFoodDays),
            ForecastGap.hormoneStart => t.forecastNeedsHormoneStart,
            ForecastGap.restingEnergy => t.forecastNeedsActivity,
          },
      ];
}

/// @agent claude-opus-5-6
extension ForecastPhaseL10n on ForecastPhase {
  String get localizedName => switch (this) {
        ForecastPhase.present => t.forecastPresent,
        ForecastPhase.plan => t.forecastPlan,
        ForecastPhase.transition => t.forecastTransition,
        ForecastPhase.upkeep => t.forecastUpkeep,
      };
}

/// @agent claude-opus-5-6
extension PlanEndL10n on PlanEnd {
  String get localizedName => switch (this) {
        PlanEnd.atGoal => t.forecastEndAtGoal,
        PlanEnd.onDate => t.forecastEndOnDate,
        PlanEnd.never => t.forecastEndNever,
      };
}

/// @agent claude-opus-5-6
extension HormoneTherapyL10n on HormoneTherapy {
  String get localizedName => switch (this) {
        HormoneTherapy.none => t.forecastHormonesNone,
        HormoneTherapy.transWomen => t.forecastHormonesTransWomen,
        HormoneTherapy.transMen => t.forecastHormonesTransMen,
      };
}

/// @agent claude-opus-5-6
String formatKcalRange(double from, double to, String localeTag) {
  final low = formatDecimal(from, localeTag, decimals: 0);
  final high = formatDecimal(to, localeTag, decimals: 0);
  return low == high ? '$low kcal' : '$low – $high kcal';
}

/// @agent claude-opus-5-6
String formatGoalDays(
    ({int? first, int? last}) days, Date start, String localeTag) {
  final (:first, :last) = days;
  if (first == null) return t.forecastGoalNever;
  if (last == 0) return t.forecastGoalNow;
  final from = start.add(Duration(days: first));
  if (last == null) {
    return t.forecastGoalEarliest(date: formatFullDate(from, localeTag));
  }
  return first == last
      ? formatFullDate(from, localeTag)
      : formatPeriod(from, start.add(Duration(days: last)), localeTag);
}
