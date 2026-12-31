import 'dart:math' as math;

import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/data/model/measurement.dart';

const kJPerKcal = 4.184;

/// @agent gemini-4-neon
double? computeBmi(double? weightKg, double? heightCm) {
  if (weightKg == null || heightCm == null) return null;
  if (!weightKg.isFinite || !heightCm.isFinite) return null;
  if (weightKg <= 0 || heightCm <= 0) return null;
  final heightM = heightCm / 100.0;
  return weightKg / (heightM * heightM);
}

/// @agent gemini-4-neon
double? weightForBmi(double bmi, double? heightCm) {
  if (heightCm == null || !bmi.isFinite || !heightCm.isFinite) return null;
  if (bmi <= 0 || heightCm <= 0) return null;
  final heightM = heightCm / 100.0;
  return bmi * heightM * heightM;
}

/// @agent gemini-4-neon
double? computeWhr({required double? waistWhoCm, required double? hipCm}) {
  if (waistWhoCm == null || hipCm == null) return null;
  if (!waistWhoCm.isFinite || !hipCm.isFinite) return null;
  if (waistWhoCm <= 0 || hipCm <= 0) return null;
  return waistWhoCm / hipCm;
}

/// @agent gemini-4-neon
NavyEstimate computeNavyMen({
  required double? heightCm,
  required double? neckCm,
  required double? waistNavelCm,
}) {
  final missing = <MeasurementKind>[
    if (neckCm == null) MeasurementKind.neck,
    if (waistNavelCm == null) MeasurementKind.waistNavel,
  ];
  final missingHeight = heightCm == null || !heightCm.isFinite || heightCm <= 0;
  if (missingHeight || missing.isNotEmpty) {
    return NavyEstimate(
      status: NavyStatus.missingInputs,
      missingKinds: missing,
      missingHeight: missingHeight,
    );
  }
  if (!neckCm!.isFinite ||
      neckCm <= 0 ||
      !waistNavelCm!.isFinite ||
      waistNavelCm <= 0) {
    return const NavyEstimate(status: NavyStatus.inputError);
  }
  final diff = waistNavelCm - neckCm;
  if (!diff.isFinite || diff <= 0) {
    return const NavyEstimate(status: NavyStatus.inputError);
  }
  final bd = -0.19077 * _log10(diff) + 0.15456 * _log10(heightCm) + 1.0324;
  if (!bd.isFinite || bd <= 0) {
    return const NavyEstimate(status: NavyStatus.inputError);
  }
  final bf = 100.0 * (4.95 / bd - 4.50);
  if (!bf.isFinite || bf < 0.0 || bf > 100.0) {
    return const NavyEstimate(status: NavyStatus.inputError);
  }
  return NavyEstimate(status: NavyStatus.valid, bodyFatPct: bf);
}

/// @agent gemini-4-neon
NavyEstimate computeNavyWomen({
  required double? heightCm,
  required double? neckCm,
  required double? waistNarrowestCm,
  required double? hipCm,
}) {
  final missing = <MeasurementKind>[
    if (neckCm == null) MeasurementKind.neck,
    if (waistNarrowestCm == null) MeasurementKind.waistNarrowest,
    if (hipCm == null) MeasurementKind.hip,
  ];
  final missingHeight = heightCm == null || !heightCm.isFinite || heightCm <= 0;
  if (missingHeight || missing.isNotEmpty) {
    return NavyEstimate(
      status: NavyStatus.missingInputs,
      missingKinds: missing,
      missingHeight: missingHeight,
    );
  }
  if (!neckCm!.isFinite ||
      neckCm <= 0 ||
      !waistNarrowestCm!.isFinite ||
      waistNarrowestCm <= 0 ||
      !hipCm!.isFinite ||
      hipCm <= 0) {
    return const NavyEstimate(status: NavyStatus.inputError);
  }
  final sum = waistNarrowestCm + hipCm - neckCm;
  if (!sum.isFinite || sum <= 0) {
    return const NavyEstimate(status: NavyStatus.inputError);
  }
  final bd = -0.35004 * _log10(sum) + 0.22100 * _log10(heightCm) + 1.29579;
  if (!bd.isFinite || bd <= 0) {
    return const NavyEstimate(status: NavyStatus.inputError);
  }
  final bf = 100.0 * (4.95 / bd - 4.50);
  if (!bf.isFinite || bf < 0.0 || bf > 100.0) {
    return const NavyEstimate(status: NavyStatus.inputError);
  }
  return NavyEstimate(status: NavyStatus.valid, bodyFatPct: bf);
}

/// @agent claude-opus-5-6
({double fatKg, double leanKg})? splitWeightChange({
  required double fatKg,
  required double leanKg,
  required double changeKg,
}) {
  if (!fatKg.isFinite || !leanKg.isFinite || !changeKg.isFinite) return null;
  if (fatKg <= 0 || leanKg <= 0) return null;
  const c = 10.4;
  final target = math.log(fatKg / c) + (fatKg + changeKg) / c;
  var w = target > 1
      ? target - math.log(target)
      : math.exp(target) / (1 + math.exp(target));
  if (w <= 0) return null;
  for (var i = 0; i < 50; i++) {
    final step = (w + math.log(w) - target) / (1 + 1 / w);
    w -= step;
    if (step.abs() < 1e-14 * w) break;
  }
  final fatChange = c * w - fatKg;
  final leanChange = changeKg - fatChange;
  if (leanKg + leanChange <= 0) return null;
  return (fatKg: fatChange, leanKg: leanChange);
}

/// @agent claude-opus-5-6
double energyOfTissueKcal({required double fatKg, required double leanKg}) =>
    (39500 * fatKg + 7600 * leanKg) / kJPerKcal;

/// @agent claude-opus-5-6
double restingEnergyKcal({required double leanKg, required double fatKg}) =>
    (1114 + 90.4 * leanKg + 13.2 * fatKg) / kJPerKcal;

/// @agent claude-opus-5-6
({double fatKg, double leanKg})? tissueChangeOfEnergy({
  required double fatKg,
  required double leanKg,
  required double kcal,
}) {
  if (!kcal.isFinite) return null;
  var changeKg = kcal / energyOfTissueKcal(fatKg: 1, leanKg: 0);
  for (var i = 0; i < 100; i++) {
    final change =
        splitWeightChange(fatKg: fatKg, leanKg: leanKg, changeKg: changeKg);
    if (change == null) return null;
    final stored =
        energyOfTissueKcal(fatKg: change.fatKg, leanKg: change.leanKg);
    if ((stored - kcal).abs() < 1e-7) return change;
    changeKg *= kcal / stored;
  }
  return null;
}

/// @agent claude-opus-5-6
double? digestionShareOf({
  required double? carbsG,
  required double? proteinG,
  required double? fatG,
}) {
  if (carbsG == null || proteinG == null || fatG == null) return null;
  final carbs = 4 * carbsG;
  final protein = 4 * proteinG;
  final fat = 9 * fatG;
  final total = carbs + protein + fat;
  if (total <= 0) return null;
  return (0.075 * carbs + 0.25 * protein + 0.025 * fat) / total;
}

/// @agent claude-opus-5-6
BodyChange hormoneChange(HormoneTherapy therapy, int days) {
  final months = days / (365.25 / 12);
  final points = switch (therapy) {
    HormoneTherapy.none => const <BodyChange>[],
    HormoneTherapy.transWomen => const [
        (fatKg: 3.0, leanKg: -2.4, weightKg: 1.8),
        (fatKg: 3.6, leanKg: -4.2, weightKg: 3.0),
      ],
    HormoneTherapy.transMen => const [
        (fatKg: -2.6, leanKg: 3.9, weightKg: 1.7),
      ],
  };
  var before = (fatKg: 0.0, leanKg: 0.0, weightKg: 0.0);
  for (final (year, after) in points.indexed) {
    final part = (months / 12 - year).clamp(0.0, 1.0);
    if (part < 1) {
      double between(double from, double to) => from + (to - from) * part;
      return (
        fatKg: between(before.fatKg, after.fatKg),
        leanKg: between(before.leanKg, after.leanKg),
        weightKg: between(before.weightKg, after.weightKg),
      );
    }
    before = after;
  }
  return before;
}

/// @agent gemini-4-neon
double _log10(double x) => math.log(x) / math.ln10;
