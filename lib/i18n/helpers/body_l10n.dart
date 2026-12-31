import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent gemini-4-neon
extension WeightUnitL10n on WeightUnit {
  String get localizedName => switch (this) {
        WeightUnit.kg => t.bodyUnitKg,
        WeightUnit.lb => t.bodyUnitLb,
      };
}

/// @agent gemini-4-neon
extension LengthUnitL10n on LengthUnit {
  String get localizedName => switch (this) {
        LengthUnit.cm => t.bodyUnitCm,
        LengthUnit.inch => t.bodyUnitIn,
      };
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
