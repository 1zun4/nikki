import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
String inputText(double value, {int decimals = 2}) =>
    value.toStringAsFixed(decimals).replaceFirst(RegExp(r'\.?0+$'), '');

/// @agent gemini-4-neon
String formatDecimal(
  double value,
  String localeTag, {
  int decimals = 1,
  bool signed = false,
}) {
  final threshold = 0.5 * math.pow(10, -decimals);
  final clamped = value.abs() < threshold ? 0.0 : value;
  final formatted = NumberFormat.decimalPatternDigits(
    locale: localeTag,
    decimalDigits: decimals,
  ).format(clamped);
  if (signed && clamped > 0) return '+$formatted';
  return formatted;
}

/// @agent gemini-4-neon
String formatTrimmedDecimal(double value, String localeTag) {
  final rounded = value.roundToDouble();
  if ((value - rounded).abs() < 1e-9) {
    return NumberFormat.decimalPattern(localeTag).format(rounded.round());
  }
  return NumberFormat.decimalPattern(localeTag).format(value);
}

/// @agent gemini-4-neon
extension WeightUnitL10n on WeightUnit {
  String get localizedName => switch (this) {
        WeightUnit.kg => t.bodyUnitKg,
        WeightUnit.lb => t.bodyUnitLb,
      };

  String format(double kg, String localeTag, {int decimals = 1}) =>
      '${formatDecimal(fromKg(kg), localeTag, decimals: decimals)} $localizedName';

  /// @agent claude-opus-5-6
  String formatRange(double lowKg, double highKg, String localeTag) {
    final low = formatDecimal(fromKg(lowKg), localeTag);
    final high = formatDecimal(fromKg(highKg), localeTag);
    return low == high ? '$low $localizedName' : '$low – $high $localizedName';
  }

  String formatSigned(double deltaKg, String localeTag, {int decimals = 1}) =>
      '${formatDecimal(fromKg(deltaKg), localeTag, decimals: decimals, signed: true)} $localizedName';
}

/// @agent gemini-4-neon
extension LengthUnitL10n on LengthUnit {
  String get localizedName => switch (this) {
        LengthUnit.cm => t.bodyUnitCm,
        LengthUnit.inch => t.bodyUnitIn,
      };

  String format(double cm, String localeTag, {int decimals = 1}) =>
      '${formatDecimal(fromCm(cm), localeTag, decimals: decimals)} $localizedName';

  String formatSigned(double deltaCm, String localeTag, {int decimals = 1}) =>
      '${formatDecimal(fromCm(deltaCm), localeTag, decimals: decimals, signed: true)} $localizedName';
}

/// @agent gemini-4-neon
extension NavyFormulaChoiceL10n on NavyFormulaChoice {
  String get localizedName => switch (this) {
        NavyFormulaChoice.both => t.bodyNavyBoth,
        NavyFormulaChoice.women => t.bodyNavyWomen,
        NavyFormulaChoice.men => t.bodyNavyMen,
      };
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
extension MeasurementKindL10n on MeasurementKind {
  String get localizedName => switch (this) {
        MeasurementKind.weight => t.bodyWeight,
        MeasurementKind.fatPct => t.bodyFatPct,
        MeasurementKind.muscle => t.bodyMuscle,
        MeasurementKind.waterPct => t.bodyWaterPct,
        MeasurementKind.visceralFat => t.bodyVisceralFat,
        MeasurementKind.bone => t.bodyBone,
        MeasurementKind.bust => t.bodyBust,
        MeasurementKind.underBust => t.bodyUnderBust,
        MeasurementKind.waistNavel => t.bodyWaistNavel,
        MeasurementKind.waistNarrowest => t.bodyWaistNarrowest,
        MeasurementKind.waistWho => t.bodyWaistWho,
        MeasurementKind.hip => t.bodyHip,
        MeasurementKind.thigh => t.bodyThigh,
        MeasurementKind.arm => t.bodyArm,
        MeasurementKind.neck => t.bodyNeck,
        MeasurementKind.energy => t.energyEaten,
        MeasurementKind.energyGoal => t.energyGoal,
        MeasurementKind.carbs => t.carbs,
        MeasurementKind.protein => t.protein,
        MeasurementKind.fat => t.fat,
        MeasurementKind.water => t.water,
        MeasurementKind.steps => t.steps,
        MeasurementKind.activeEnergy => t.activeEnergy,
        MeasurementKind.sleep => t.sleep,
        MeasurementKind.heartRate => t.heartRate,
        MeasurementKind.restingHeartRate => t.restingHeartRate,
        MeasurementKind.hrv => t.hrv,
        MeasurementKind.systolic => t.systolic,
        MeasurementKind.diastolic => t.diastolic,
      };

  String? get landmarkHint => switch (this) {
        MeasurementKind.waistNavel => t.bodyWaistNavelHint,
        MeasurementKind.waistNarrowest => t.bodyWaistNarrowestHint,
        MeasurementKind.waistWho => t.bodyWaistWhoHint,
        MeasurementKind.hip => t.bodyHipHint,
        MeasurementKind.neck => t.bodyNeckHint,
        _ => null,
      };
}
