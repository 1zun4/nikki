import 'dart:collection';
import 'dart:math' as math;

import 'package:mona/controllers/body_formulas.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';

({
  List<Measurement> measurements,
  double? heightCm,
  double? goalWeightKg,
  double? goalStartKg,
  WeightUnit weightUnit,
  BodyReport report,
})? _reportCache;

/// @agent gemini-4-neon
BodyReport cachedBodyReport(
  List<Measurement> measurements, {
  double? heightCm,
  double? goalWeightKg,
  double? goalStartKg,
  WeightUnit weightUnit = WeightUnit.kg,
}) {
  final cached = _reportCache;
  if (cached != null &&
      identical(cached.measurements, measurements) &&
      cached.heightCm == heightCm &&
      cached.goalWeightKg == goalWeightKg &&
      cached.goalStartKg == goalStartKg &&
      cached.weightUnit == weightUnit) {
    return cached.report;
  }
  final report = buildBodyReport(
    measurements,
    heightCm: heightCm,
    goalWeightKg: goalWeightKg,
    goalStartKg: goalStartKg,
    weightUnit: weightUnit,
  );
  _reportCache = (
    measurements: measurements,
    heightCm: heightCm,
    goalWeightKg: goalWeightKg,
    goalStartKg: goalStartKg,
    weightUnit: weightUnit,
    report: report,
  );
  return report;
}

/// @agent gemini-4-neon
Map<Date, double> computeWeightTrends(List<BodyDay> days) {
  final trends =
      SplayTreeMap<Date, double>((a, b) => a.value.compareTo(b.value));
  Date? prevDate;
  double? prevTrend;
  for (final day in days) {
    final w = day.weightKg;
    if (w == null) continue;
    final double trend;
    if (prevDate == null || prevTrend == null) {
      trend = w;
    } else {
      final dt = math.max(1, day.date.differenceInDays(prevDate)).toDouble();
      final alpha = 1.0 - math.exp(-dt / 10.0);
      trend = prevTrend + alpha * (w - prevTrend);
    }
    prevDate = day.date;
    prevTrend = trend;
    trends[day.date] = trend;
  }
  return trends;
}

/// @agent gemini-4-neon
BodyReport buildBodyReport(
  List<Measurement> measurements, {
  double? heightCm,
  double? goalWeightKg,
  double? goalStartKg,
  WeightUnit weightUnit = WeightUnit.kg,
}) {
  final byDay = SplayTreeMap<Date, List<Measurement>>(
    (a, b) => a.value.compareTo(b.value),
  );
  for (final m in measurements) {
    (byDay[m.calendarDay] ??= []).add(m);
  }

  final rawDays = <BodyDay>[];
  for (final entry in byDay.entries) {
    final date = entry.key;
    final items = entry.value;

    final weights = <double>[];
    final fats = <double>[];
    final muscleMass = <double>[];
    final musclePercent = <double>[];
    final waters = <double>[];
    final viscerals = <double>[];
    final bones = <double>[];
    final tapeBuckets = <MeasurementKind, List<double>>{};

    for (final m in items) {
      switch (m.kind) {
        case MeasurementKind.weight:
          weights.add(m.valueInKg);
        case MeasurementKind.fatPct:
          fats.add(m.value);
        case MeasurementKind.muscle:
          if (WeightUnit.parse(m.unit) != null) {
            muscleMass.add(m.valueInKg);
          } else {
            musclePercent.add(m.value);
          }
        case MeasurementKind.waterPct:
          waters.add(m.value);
        case MeasurementKind.visceralFat:
          viscerals.add(m.value);
        case MeasurementKind.bone:
          bones.add(m.valueInKg);
        case final tapeKind when tapeKind.isTape:
          (tapeBuckets[tapeKind] ??= []).add(m.valueInCm);
        default:
          break;
      }
    }

    final weightKg = _mean(weights);
    final fatPct = _mean(fats);
    final fatMassKg =
        weightKg != null && fatPct != null ? weightKg * fatPct / 100.0 : null;
    final leanMassKg =
        weightKg != null && fatMassKg != null ? weightKg - fatMassKg : null;

    rawDays.add(BodyDay(
      date: date,
      weightKg: weightKg,
      fatPct: fatPct,
      fatMassKg: fatMassKg,
      leanMassKg: leanMassKg,
      muscleKg: _mean(muscleMass),
      musclePct: _mean(musclePercent),
      waterPct: _mean(waters),
      visceralFat: _mean(viscerals),
      boneKg: _mean(bones),
      tapeCm: {
        for (final e in tapeBuckets.entries) e.key: _mean(e.value)!,
      },
      weighInCount: weights.length,
    ));
  }

  final trends = computeWeightTrends(rawDays);
  final days = [
    for (final d in rawDays)
      BodyDay(
        date: d.date,
        weightKg: d.weightKg,
        trendWeightKg: trends[d.date],
        fatPct: d.fatPct,
        fatMassKg: d.fatMassKg,
        leanMassKg: d.leanMassKg,
        muscleKg: d.muscleKg,
        musclePct: d.musclePct,
        waterPct: d.waterPct,
        visceralFat: d.visceralFat,
        boneKg: d.boneKg,
        tapeCm: d.tapeCm,
        weighInCount: d.weighInCount,
      ),
  ];

  final weeks = _aggregateWeeks(days);

  BodyDay? latestWeightDay;
  BodyDay? latestScaleDay;
  BodyDay? peakDay;
  BodyDay? lowestDay;
  BodyDay? firstWeightDay;
  for (final d in days) {
    if (d.weightKg != null) {
      firstWeightDay ??= d;
      latestWeightDay = d;
      if (peakDay == null || d.weightKg! >= peakDay.weightKg!) {
        peakDay = d;
      }
      if (lowestDay == null || d.weightKg! <= lowestDay.weightKg!) {
        lowestDay = d;
      }
    }
    if (d.hasScaleValues) {
      latestScaleDay = d;
    }
  }

  final trend = _buildTrendSummary(latestWeightDay, trends);
  final changeFromPeakKg = latestWeightDay != null && peakDay != null
      ? latestWeightDay.weightKg! - peakDay.weightKg!
      : null;
  final pace8w = _computePace8w(weeks);
  final bmi = computeBmi(latestWeightDay?.weightKg, heightCm);
  final bmi25Kg = weightForBmi(25.0, heightCm);
  final goalProgress = _buildGoalProgress(
    goalWeightKg: goalWeightKg,
    goalStartKg: goalStartKg,
    peakDay: peakDay,
    lowestDay: lowestDay,
    firstWeightDay: firstWeightDay,
    latestWeightDay: latestWeightDay,
    heightCm: heightCm,
  );
  final phases = buildLossPhases(weeks);
  final milestones = _buildMilestones(
    days: days,
    peakDay: peakDay,
    lowestDay: lowestDay,
    latestWeightDay: latestWeightDay,
    heightCm: heightCm,
    goalProgress: goalProgress,
    weightUnit: weightUnit,
  );
  final yearlyCoverage = _buildYearlyCoverage(days);
  final tape = _buildTapeAnalytics(days, heightCm);

  return BodyReport(
    days: days,
    weeks: weeks,
    latestWeightDay: latestWeightDay,
    latestScaleDay: latestScaleDay,
    peakDay: peakDay,
    lowestDay: lowestDay,
    trend: trend,
    changeFromPeakKg: changeFromPeakKg,
    pace8wKgPerWeek: pace8w,
    bmi: bmi,
    bmi25Kg: bmi25Kg,
    goalProgress: goalProgress,
    phases: phases,
    milestones: milestones,
    yearlyCoverage: yearlyCoverage,
    tape: tape,
  );
}

/// @agent gemini-4-neon
({LossPhase current, LossPhase? previous})? buildLossPhases(
    List<BodyWeek> weeks) {
  final weighted = [
    for (final w in weeks)
      if (w.weightKg != null) w,
  ];
  if (weighted.length < 16) return null;

  final windowStart = math.max(0, weighted.length - 104);
  var peakIdx = windowStart;
  for (var i = windowStart; i < weighted.length; i++) {
    if (weighted[i].weightKg! > weighted[peakIdx].weightKg!) {
      peakIdx = i;
    }
  }
  final cur = weighted.sublist(peakIdx);
  if (cur.length < 4) return null;

  final curStartW = cur.first.weightKg!;
  final curEndW = cur.last.weightKg!;
  final curPhase = LossPhase(
    start: cur.first.monday,
    end: cur.last.monday,
    weeks: cur.length - 1,
    lossKg: curStartW - curEndW,
    series: [
      for (var i = 0; i < cur.length; i++)
        (
          week: i,
          date: cur[i].monday,
          lossKg: curStartW - cur[i].weightKg!,
        ),
    ],
  );

  LossPhase? prevPhase;
  if (peakIdx > 12) {
    var troughIdx = 0;
    for (var i = 0; i < peakIdx; i++) {
      if (weighted[i].weightKg! < weighted[troughIdx].weightKg!) {
        troughIdx = i;
      }
    }
    var prevPeakIdx = 0;
    for (var i = 0; i <= troughIdx; i++) {
      if (weighted[i].weightKg! > weighted[prevPeakIdx].weightKg!) {
        prevPeakIdx = i;
      }
    }
    final prevStartW = weighted[prevPeakIdx].weightKg!;
    final prevEndW = weighted[troughIdx].weightKg!;
    if (troughIdx > prevPeakIdx + 6 && prevStartW - prevEndW > 5.0) {
      final slice = weighted.sublist(prevPeakIdx, troughIdx + 1);
      prevPhase = LossPhase(
        start: slice.first.monday,
        end: slice.last.monday,
        weeks: slice.length - 1,
        lossKg: prevStartW - prevEndW,
        series: [
          for (var i = 0; i < slice.length; i++)
            (
              week: i,
              date: slice[i].monday,
              lossKg: prevStartW - slice[i].weightKg!,
            ),
        ],
      );
    }
  }

  return (current: curPhase, previous: prevPhase);
}

/// @agent gemini-4-neon
List<BodyWeek> _aggregateWeeks(List<BodyDay> days) {
  final grouped = SplayTreeMap<Date, List<BodyDay>>(
    (a, b) => a.value.compareTo(b.value),
  );
  for (final day in days) {
    final monday = day.date.subtract(Duration(days: day.date.weekday - 1));
    (grouped[monday] ??= []).add(day);
  }

  return [
    for (final entry in grouped.entries) _buildWeek(entry.key, entry.value),
  ];
}

/// @agent gemini-4-neon
BodyWeek _buildWeek(Date monday, List<BodyDay> list) {
  double? avg(double? Function(BodyDay) pick) => _mean([
        for (final d in list)
          if (pick(d) case final v?) v
      ]);

  final weightKg = avg((d) => d.weightKg);
  final fatPct = avg((d) => d.fatPct);
  final fatMassKg =
      weightKg != null && fatPct != null ? weightKg * fatPct / 100.0 : null;
  final leanMassKg =
      weightKg != null && fatMassKg != null ? weightKg - fatMassKg : null;

  return BodyWeek(
    monday: monday,
    weightKg: weightKg,
    trendWeightKg: avg((d) => d.trendWeightKg),
    fatPct: fatPct,
    fatMassKg: fatMassKg,
    leanMassKg: leanMassKg,
    muscleKg: avg((d) => d.muscleKg),
    musclePct: avg((d) => d.musclePct),
    waterPct: avg((d) => d.waterPct),
    visceralFat: avg((d) => d.visceralFat),
    boneKg: avg((d) => d.boneKg),
    weighInDays: list.where((d) => d.weightKg != null).length,
  );
}

/// @agent gemini-4-neon
({
  Date date,
  double trendKg,
  double rawKg,
  double diffRawKg,
  double? delta7dKg,
  double? delta30dKg,
})? _buildTrendSummary(BodyDay? latestWeightDay, Map<Date, double> trends) {
  if (latestWeightDay == null || latestWeightDay.weightKg == null) return null;
  final curTrend = trends[latestWeightDay.date];
  if (curTrend == null) return null;

  double? trendOnOrBefore(Date cutoff) {
    double? found;
    for (final entry in trends.entries) {
      if (entry.key.isAfter(cutoff)) break;
      found = entry.value;
    }
    return found;
  }

  final t7 =
      trendOnOrBefore(latestWeightDay.date.subtract(const Duration(days: 7)));
  final t30 =
      trendOnOrBefore(latestWeightDay.date.subtract(const Duration(days: 30)));

  return (
    date: latestWeightDay.date,
    trendKg: curTrend,
    rawKg: latestWeightDay.weightKg!,
    diffRawKg: latestWeightDay.weightKg! - curTrend,
    delta7dKg: t7 != null ? curTrend - t7 : null,
    delta30dKg: t30 != null ? curTrend - t30 : null,
  );
}

/// @agent gemini-4-neon
double? _computePace8w(List<BodyWeek> weeks) {
  final weighted = [
    for (final w in weeks)
      if (w.weightKg != null) w,
  ];
  if (weighted.length < 9) return null;
  final nowW = weighted.last;
  final prevW = weighted[weighted.length - 9];
  final spanWeeks = nowW.monday.differenceInDays(prevW.monday) / 7.0;
  if (spanWeeks <= 0) return null;
  return (nowW.weightKg! - prevW.weightKg!) / spanWeeks;
}

/// @agent gemini-4-neon
GoalProgress? _buildGoalProgress({
  required double? goalWeightKg,
  required double? goalStartKg,
  required BodyDay? peakDay,
  required BodyDay? lowestDay,
  required BodyDay? firstWeightDay,
  required BodyDay? latestWeightDay,
  required double? heightCm,
}) {
  if (goalWeightKg == null ||
      goalWeightKg <= 0 ||
      latestWeightDay == null ||
      peakDay == null ||
      lowestDay == null ||
      firstWeightDay == null) {
    return null;
  }
  final curKg = latestWeightDay.trendWeightKg ?? latestWeightDay.weightKg!;
  final anchorKg = goalStartKg ?? firstWeightDay.weightKg!;
  final bool isGaining;
  if ((goalWeightKg - anchorKg).abs() > 1e-9) {
    isGaining = goalWeightKg > anchorKg;
  } else {
    isGaining = goalWeightKg > curKg;
  }
  final bmiAtGoal = computeBmi(goalWeightKg, heightCm);

  if (isGaining) {
    final startKg = lowestDay.weightKg!;
    final total = goalWeightKg - startKg;
    final remaining = math.max(0.0, goalWeightKg - curKg);
    final done = math.max(0.0, curKg - startKg);
    final pct = total > 0
        ? (100.0 * done / total).clamp(0.0, 100.0)
        : (remaining <= 0 ? 100.0 : 0.0);
    return GoalProgress(
      isGaining: true,
      goalKg: goalWeightKg,
      startKg: startKg,
      currentKg: curKg,
      remainingKg: remaining,
      pctDone: pct,
      bmiAtGoal: bmiAtGoal,
    );
  }

  final startKg = peakDay.weightKg!;
  final total = startKg - goalWeightKg;
  final remaining = math.max(0.0, curKg - goalWeightKg);
  final done = math.max(0.0, startKg - curKg);
  final pct = total > 0
      ? (100.0 * done / total).clamp(0.0, 100.0)
      : (remaining <= 0 ? 100.0 : 0.0);
  return GoalProgress(
    isGaining: false,
    goalKg: goalWeightKg,
    startKg: startKg,
    currentKg: curKg,
    remainingKg: remaining,
    pctDone: pct,
    bmiAtGoal: bmiAtGoal,
  );
}

/// @agent gemini-4-neon
List<BodyMilestone> _buildMilestones({
  required List<BodyDay> days,
  required BodyDay? peakDay,
  required BodyDay? lowestDay,
  required BodyDay? latestWeightDay,
  required double? heightCm,
  required GoalProgress? goalProgress,
  required WeightUnit weightUnit,
}) {
  if (peakDay == null || lowestDay == null || latestWeightDay == null) {
    return const [];
  }
  final curW = latestWeightDay.weightKg!;
  final rawTargets = <(double targetKg, MilestoneKind kind, double? stepVal)>[];

  if (goalProgress == null) {
    final peakW = peakDay.weightKg!;
    double? minAfterPeak;
    for (final day in days) {
      if (day.date.isBefore(peakDay.date)) continue;
      final w = day.weightKg;
      if (w != null && (minAfterPeak == null || w < minAfterPeak)) {
        minAfterPeak = w;
      }
    }
    if (minAfterPeak == null || minAfterPeak >= peakW - 1.0) {
      return const [];
    }
    _addDownwardSteps(
      rawTargets,
      startKg: peakW,
      floorKg: minAfterPeak,
      weightUnit: weightUnit,
    );
    final bmi25 = weightForBmi(25.0, heightCm);
    if (bmi25 != null && bmi25 < peakW - 1.0 && bmi25 >= minAfterPeak - 1e-9) {
      rawTargets.add((bmi25, MilestoneKind.bmi25, null));
    }
    final deduped = _sortAndDedupe(rawTargets, ascending: false);
    final out = <BodyMilestone>[];
    for (final (targetKg, kind, stepVal) in deduped) {
      Date? reachedDate;
      for (final day in days) {
        if (day.date.isBefore(peakDay.date)) continue;
        if (day.weightKg != null && day.weightKg! <= targetKg) {
          reachedDate = day.date;
          break;
        }
      }
      if (reachedDate == null) continue;
      out.add(BodyMilestone(
        kind: kind,
        targetKg: targetKg,
        stepValueInUnit: stepVal,
        reached: true,
        reachedDate: reachedDate,
        remainingKg: 0.0,
      ));
    }
    return out;
  }

  final goalKg = goalProgress.goalKg;
  if (goalProgress.isGaining) {
    final startKg = lowestDay.weightKg!;
    _addUpwardSteps(
      rawTargets,
      startKg: startKg,
      ceilingKg: goalKg,
      weightUnit: weightUnit,
    );
    rawTargets.add((goalKg, MilestoneKind.goal, null));
    final deduped = _sortAndDedupe(rawTargets, ascending: true);
    return [
      for (final (targetKg, kind, stepVal) in deduped)
        () {
          Date? reachedDate;
          for (final day in days) {
            if (day.date.isBefore(lowestDay.date)) continue;
            if (day.weightKg != null && day.weightKg! >= targetKg) {
              reachedDate = day.date;
              break;
            }
          }
          return BodyMilestone(
            kind: kind,
            targetKg: targetKg,
            stepValueInUnit: stepVal,
            reached: reachedDate != null,
            reachedDate: reachedDate,
            remainingKg: math.max(0.0, targetKg - curW),
          );
        }(),
    ];
  }

  final startKg = peakDay.weightKg!;
  _addDownwardSteps(
    rawTargets,
    startKg: startKg,
    floorKg: goalKg,
    weightUnit: weightUnit,
  );
  final bmi25 = weightForBmi(25.0, heightCm);
  if (bmi25 != null && bmi25 < startKg - 1.0 && bmi25 >= goalKg - 1e-9) {
    rawTargets.add((bmi25, MilestoneKind.bmi25, null));
  }
  rawTargets.add((goalKg, MilestoneKind.goal, null));
  final deduped = _sortAndDedupe(rawTargets, ascending: false);
  return [
    for (final (targetKg, kind, stepVal) in deduped)
      () {
        Date? reachedDate;
        for (final day in days) {
          if (day.date.isBefore(peakDay.date)) continue;
          if (day.weightKg != null && day.weightKg! <= targetKg) {
            reachedDate = day.date;
            break;
          }
        }
        return BodyMilestone(
          kind: kind,
          targetKg: targetKg,
          stepValueInUnit: stepVal,
          reached: reachedDate != null,
          reachedDate: reachedDate,
          remainingKg: math.max(0.0, curW - targetKg),
        );
      }(),
  ];
}

/// @agent gemini-4-neon
void _addDownwardSteps(
  List<(double, MilestoneKind, double?)> out, {
  required double startKg,
  required double floorKg,
  required WeightUnit weightUnit,
}) {
  if (floorKg >= startKg) return;
  if (weightUnit == WeightUnit.kg) {
    final initSize = startKg <= 80.0 ? 5 : 10;
    var step = (startKg / initSize).floor() * initSize;
    while (step >= floorKg - 1e-9 && step > 0) {
      final t = step.toDouble();
      if (t < startKg - 1.5 && t >= floorKg - 1e-9) {
        out.add((t, MilestoneKind.step, t));
      }
      step -= step <= 80 ? 5 : 10;
    }
  } else {
    final startLb = WeightUnit.lb.fromKg(startKg);
    final floorLb = WeightUnit.lb.fromKg(floorKg);
    final initSize = startLb <= 180.0 ? 10 : 20;
    var step = (startLb / initSize).floor() * initSize;
    while (step >= floorLb - 1e-9 && step > 0) {
      final tLb = step.toDouble();
      final tKg = WeightUnit.lb.toKg(tLb);
      if (tKg < startKg - 1.5 && tKg >= floorKg - 1e-9) {
        out.add((tKg, MilestoneKind.step, tLb));
      }
      step -= step <= 180 ? 10 : 20;
    }
  }
}

/// @agent gemini-4-neon
void _addUpwardSteps(
  List<(double, MilestoneKind, double?)> out, {
  required double startKg,
  required double ceilingKg,
  required WeightUnit weightUnit,
}) {
  if (ceilingKg <= startKg) return;
  if (weightUnit == WeightUnit.kg) {
    final initSize = startKg < 80.0 ? 5 : 10;
    var step = (startKg / initSize).ceil() * initSize;
    while (step <= ceilingKg + 1e-9) {
      final t = step.toDouble();
      if (t > startKg + 1.5 && t <= ceilingKg + 1e-9) {
        out.add((t, MilestoneKind.step, t));
      }
      step += step < 80 ? 5 : 10;
    }
  } else {
    final startLb = WeightUnit.lb.fromKg(startKg);
    final ceilLb = WeightUnit.lb.fromKg(ceilingKg);
    final initSize = startLb < 180.0 ? 10 : 20;
    var step = (startLb / initSize).ceil() * initSize;
    while (step <= ceilLb + 1e-9) {
      final tLb = step.toDouble();
      final tKg = WeightUnit.lb.toKg(tLb);
      if (tKg > startKg + 1.5 && tKg <= ceilingKg + 1e-9) {
        out.add((tKg, MilestoneKind.step, tLb));
      }
      step += step < 180 ? 10 : 20;
    }
  }
}

/// @agent gemini-4-neon
List<(double, MilestoneKind, double?)> _sortAndDedupe(
  List<(double, MilestoneKind, double?)> rawTargets, {
  required bool ascending,
}) {
  int priority(MilestoneKind k) => switch (k) {
        MilestoneKind.goal => 2,
        MilestoneKind.bmi25 => 1,
        MilestoneKind.step => 0,
      };

  rawTargets.sort((a, b) {
    final cmp = ascending ? a.$1.compareTo(b.$1) : b.$1.compareTo(a.$1);
    if (cmp != 0) return cmp;
    return priority(b.$2).compareTo(priority(a.$2));
  });

  final deduped = <(double, MilestoneKind, double?)>[];
  for (final item in rawTargets) {
    if (deduped.isNotEmpty && (deduped.last.$1 - item.$1).abs() <= 0.6) {
      if (priority(item.$2) > priority(deduped.last.$2)) {
        deduped[deduped.length - 1] = item;
      }
      continue;
    }
    deduped.add(item);
  }
  return deduped;
}

/// @agent gemini-4-neon
List<({int year, int weightDays, int scaleDays, int tapeDays})>
    _buildYearlyCoverage(List<BodyDay> days) {
  final byYear = SplayTreeMap<int, ({int weight, int scale, int tape})>();
  for (final day in days) {
    final year = day.date.year;
    final cur = byYear[year] ?? (weight: 0, scale: 0, tape: 0);
    byYear[year] = (
      weight: cur.weight + (day.weightKg != null ? 1 : 0),
      scale: cur.scale + (day.hasScaleValues ? 1 : 0),
      tape: cur.tape + (day.hasTapeValues ? 1 : 0),
    );
  }
  return [
    for (final entry in byYear.entries.toList().reversed)
      (
        year: entry.key,
        weightDays: entry.value.weight,
        scaleDays: entry.value.scale,
        tapeDays: entry.value.tape,
      ),
  ];
}

/// @agent gemini-4-neon
({
  List<({Date date, Map<MeasurementKind, double> valuesCm})> sessions,
  Map<MeasurementKind, double> deltasCm,
  double? whr,
  Date? whrDate,
  ({Date date, NavyEstimate men, NavyEstimate women})? navy,
}) _buildTapeAnalytics(List<BodyDay> days, double? heightCm) {
  final sessions = [
    for (final d in days)
      if (d.hasTapeValues) (date: d.date, valuesCm: d.tapeCm),
  ];

  final deltas = <MeasurementKind, double>{};
  for (final kind in MeasurementKind.tapeKinds) {
    double? first;
    double? last;
    var count = 0;
    for (final session in sessions) {
      final v = session.valuesCm[kind];
      if (v != null) {
        first ??= v;
        last = v;
        count++;
      }
    }
    if (count >= 2 && first != null && last != null) {
      deltas[kind] = last - first;
    }
  }

  double? whr;
  Date? whrDate;
  for (final session in sessions.reversed) {
    final ratio = computeWhr(
      waistWhoCm: session.valuesCm[MeasurementKind.waistWho],
      hipCm: session.valuesCm[MeasurementKind.hip],
    );
    if (ratio != null) {
      whr = ratio;
      whrDate = session.date;
      break;
    }
  }

  ({Date date, NavyEstimate men, NavyEstimate women})? navy;
  ({Date date, NavyEstimate men, NavyEstimate women})? fallbackNavy;
  for (final session in sessions.reversed) {
    final values = session.valuesCm;
    final hasAnyNavySite = values.containsKey(MeasurementKind.neck) ||
        values.containsKey(MeasurementKind.waistNavel) ||
        values.containsKey(MeasurementKind.waistNarrowest) ||
        values.containsKey(MeasurementKind.hip);
    if (!hasAnyNavySite) continue;
    final candidate = (
      date: session.date,
      men: computeNavyMen(
        heightCm: heightCm,
        neckCm: values[MeasurementKind.neck],
        waistNavelCm: values[MeasurementKind.waistNavel],
      ),
      women: computeNavyWomen(
        heightCm: heightCm,
        neckCm: values[MeasurementKind.neck],
        waistNarrowestCm: values[MeasurementKind.waistNarrowest],
        hipCm: values[MeasurementKind.hip],
      ),
    );
    fallbackNavy ??= candidate;
    if (candidate.men.status != NavyStatus.missingInputs ||
        candidate.women.status != NavyStatus.missingInputs) {
      navy = candidate;
      break;
    }
  }
  navy ??= fallbackNavy;

  return (
    sessions: sessions,
    deltasCm: deltas,
    whr: whr,
    whrDate: whrDate,
    navy: navy,
  );
}

/// @agent gemini-4-neon
double? _mean(List<double> values) {
  if (values.isEmpty) return null;
  var sum = 0.0;
  for (final v in values) {
    sum += v;
  }
  return sum / values.length;
}
