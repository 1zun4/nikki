import 'package:intl/intl.dart';
import 'package:mona/controllers/body_formulas.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension DaytimeL10n on Daytime {
  String get localizedName => switch (this) {
        Daytime.breakfast => t.breakfast,
        Daytime.lunch => t.lunch,
        Daytime.dinner => t.dinner,
        Daytime.snack => t.snacks,
        Daytime.other => t.otherMeals,
      };
}

/// @agent claude-opus-5-6
extension DayTotalL10n on MeasurementKind {
  String formatTotal(double value, String localeTag) {
    if (this == MeasurementKind.sleep) {
      final minutes = value.round();
      return t.hoursAndMinutes(hours: minutes ~/ 60, minutes: minutes % 60);
    }
    return [
      formatDecimal(value, localeTag, decimals: 0),
      if (dayTotalUnit.isNotEmpty) dayTotalUnit,
    ].join(' ');
  }
}

/// @agent claude-opus-5-6
extension TrackedDayL10n on TrackedDay {
  String? get localizedName => switch (this) {
        TrackedDay.food => t.trackedFood,
        TrackedDay.weightOnly => t.trackedWeightOnly,
        TrackedDay.nothing => t.trackedNothing,
        TrackedDay.future => null,
      };
}

/// @agent claude-opus-5-6
extension EnergyPeriodL10n on EnergyPeriod {
  List<String> get localizedGaps => [
        for (final gap in gaps)
          switch (gap) {
            EnergyGap.food => t.energyNeedsFood(
                needed: EnergyPeriod.loggedDaysNeeded,
                days: EnergyPeriod.days,
                have: loggedDays,
              ),
            EnergyGap.weighIns => t.energyNeedsWeighIns(
                needed: EnergyPeriod.weighInDaysNeeded,
                span: EnergyPeriod.weighInSpanNeeded,
                have: weighInDays,
                apart: weighInSpan,
              ),
            EnergyGap.bodyFat => t.energyNeedsBodyFat(days: EnergyPeriod.days),
            EnergyGap.contradiction => t.energyContradiction,
          },
      ];
}

/// @agent claude-opus-5-6
extension MealL10n on Meal {
  String? localizedAmount(String localeTag) {
    final amount = this.amount;
    if (amount == null) return null;
    final number = formatTrimmedDecimal(amount, localeTag);
    return switch (unit ?? serving) {
      'portion' => t.portions(count: amount, amount: number),
      'g' || 'gram' => '$number g',
      'ml' || 'milliliter' => '$number ml',
      _ => null,
    };
  }
}

/// @agent claude-opus-5-6
Map<String, String> get furtherNutrients => {
      'fiber_g': t.fiber,
      'sugar_g': t.sugar,
      'saturated_fat_g': t.saturatedFat,
      'salt_g': t.salt,
      'alcohol_g': t.alcohol,
    };

/// @agent claude-opus-5-6
String formatKcal(double value, String localeTag, {bool signed = false}) =>
    '${formatDecimal(value, localeTag, decimals: 0, signed: signed)} kcal';

/// @agent claude-opus-5-6
String formatPercent(num value, String localeTag) =>
    '${formatDecimal(value.toDouble(), localeTag, decimals: 0)} %';

/// @agent claude-opus-5-6
String formatFullDate(Date date, String localeTag) =>
    date.format(DateFormat.yMMMd(localeTag));

/// @agent claude-opus-5-6
String formatPeriod(Date start, Date end, String localeTag) {
  final short = DateFormat.MMMd(localeTag);
  final full = DateFormat.yMMMd(localeTag);
  return '${start.format(start.year == end.year ? short : full)}'
      ' – ${end.format(full)}';
}

/// @agent claude-opus-5-6
String restingFormula({
  required double leanKg,
  required double fatKg,
  required String localeTag,
}) {
  String number(double value) => formatDecimal(value, localeTag);
  final kcal = restingEnergyKcal(leanKg: leanKg, fatKg: fatKg);
  return '(1114 + ${number(90.4)} × ${number(leanKg)} + '
      '${number(13.2)} × ${number(fatKg)}) kJ ÷ '
      '${formatDecimal(kJPerKcal, localeTag, decimals: 3)} = '
      '${formatKcal(kcal, localeTag)}';
}
