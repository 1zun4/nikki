import 'dart:collection';
import 'dart:math' as math;

import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';

/// @agent gemini-4-neon
class BodyDay {
  final Date date;
  final double? weightKg;
  final double? trendWeightKg;
  final double? fatPct;
  final double? fatMassKg;
  final double? leanMassKg;
  final double? muscle;
  final String? muscleUnit;
  final double? waterPct;
  final double? visceralFat;
  final double? boneKg;
  final Map<MeasurementKind, double> tapeCm;
  final int weighInCount;

  const BodyDay({
    required this.date,
    this.weightKg,
    this.trendWeightKg,
    this.fatPct,
    this.fatMassKg,
    this.leanMassKg,
    this.muscle,
    this.muscleUnit,
    this.waterPct,
    this.visceralFat,
    this.boneKg,
    this.tapeCm = const {},
    this.weighInCount = 0,
  });

  bool get hasScaleValues =>
      fatPct != null ||
      muscle != null ||
      waterPct != null ||
      visceralFat != null ||
      boneKg != null;

  bool get hasTapeValues => tapeCm.isNotEmpty;
}

/// @agent gemini-4-neon
class BodyWeek {
  final Date monday;
  final double? weightKg;
  final double? trendWeightKg;
  final double? fatPct;
  final double? fatMassKg;
  final double? leanMassKg;
  final double? muscle;
  final double? waterPct;
  final double? visceralFat;
  final double? boneKg;
  final int weighInDays;

  const BodyWeek({
    required this.monday,
    this.weightKg,
    this.trendWeightKg,
    this.fatPct,
    this.fatMassKg,
    this.leanMassKg,
    this.muscle,
    this.waterPct,
    this.visceralFat,
    this.boneKg,
    this.weighInDays = 0,
  });
}

/// @agent gemini-4-neon
class TrendSummary {
  final Date date;
  final double trendKg;
  final double rawKg;
  final double diffRawKg;
  final double? delta7dKg;
  final double? delta30dKg;

  const TrendSummary({
    required this.date,
    required this.trendKg,
    required this.rawKg,
    required this.diffRawKg,
    this.delta7dKg,
    this.delta30dKg,
  });
}

/// @agent gemini-4-neon
class GoalProgress {
  final double goalKg;
  final double startKg;
  final double currentKg;
  final double remainingKg;
  final double pctDone;
  final double? bmiAtGoal;

  const GoalProgress({
    required this.goalKg,
    required this.startKg,
    required this.currentKg,
    required this.remainingKg,
    required this.pctDone,
    this.bmiAtGoal,
  });
}

/// @agent gemini-4-neon
class PhasePoint {
  final int week;
  final Date date;
  final double lossKg;

  const PhasePoint({
    required this.week,
    required this.date,
    required this.lossKg,
  });
}

/// @agent gemini-4-neon
class LossPhase {
  final Date start;
  final Date end;
  final int weeks;
  final double lossKg;
  final List<PhasePoint> series;

  const LossPhase({
    required this.start,
    required this.end,
    required this.weeks,
    required this.lossKg,
    required this.series,
  });
}

/// @agent gemini-4-neon
class LossPhases {
  final LossPhase current;
  final LossPhase? previous;

  const LossPhases({required this.current, this.previous});
}

/// @agent gemini-4-neon
enum MilestoneKind { step, bmi25, goal }

/// @agent gemini-4-neon
class BodyMilestone {
  final MilestoneKind kind;
  final double targetKg;
  final double? stepValueInUnit;
  final bool reached;
  final Date? reachedDate;
  final double remainingKg;

  const BodyMilestone({
    required this.kind,
    required this.targetKg,
    this.stepValueInUnit,
    required this.reached,
    this.reachedDate,
    required this.remainingKg,
  });
}

/// @agent gemini-4-neon
class YearlyCoverage {
  final int year;
  final int weightDays;
  final int scaleDays;
  final int tapeDays;

  const YearlyCoverage({
    required this.year,
    required this.weightDays,
    required this.scaleDays,
    required this.tapeDays,
  });
}

/// @agent gemini-4-neon
enum NavyStatus { valid, inputError, missingInputs }

/// @agent gemini-4-neon
class NavyEstimate {
  final NavyStatus status;
  final double? bodyFatPct;
  final List<MeasurementKind> missingKinds;
  final bool missingHeight;

  const NavyEstimate({
    required this.status,
    this.bodyFatPct,
    this.missingKinds = const [],
    this.missingHeight = false,
  });
}

/// @agent gemini-4-neon
class NavySummary {
  final Date date;
  final NavyEstimate men;
  final NavyEstimate women;

  const NavySummary({
    required this.date,
    required this.men,
    required this.women,
  });
}

/// @agent gemini-4-neon
class TapeSession {
  final Date date;
  final Map<MeasurementKind, double> valuesCm;

  const TapeSession({required this.date, required this.valuesCm});
}

/// @agent gemini-4-neon
class TapeAnalytics {
  final List<TapeSession> sessions;
  final Map<MeasurementKind, double> deltasCm;
  final double? whr;
  final Date? whrDate;
  final NavySummary? navy;

  const TapeAnalytics({
    required this.sessions,
    required this.deltasCm,
    this.whr,
    this.whrDate,
    this.navy,
  });

  TapeSession? get latest => sessions.isEmpty ? null : sessions.last;
}

/// @agent gemini-4-neon
class BodyReport {
  final List<BodyDay> days;
  final List<BodyWeek> weeks;
  final BodyDay? latestWeightDay;
  final BodyDay? latestScaleDay;
  final BodyDay? peakDay;
  final TrendSummary? trend;
  final double? changeFromPeakKg;
  final double? pace8wKgPerWeek;
  final double? bmi;
  final double? bmi25Kg;
  final GoalProgress? goalProgress;
  final LossPhases? phases;
  final List<BodyMilestone> milestones;
  final List<YearlyCoverage> yearlyCoverage;
  final TapeAnalytics tape;

  const BodyReport({
    required this.days,
    required this.weeks,
    this.latestWeightDay,
    this.latestScaleDay,
    this.peakDay,
    this.trend,
    this.changeFromPeakKg,
    this.pace8wKgPerWeek,
    this.bmi,
    this.bmi25Kg,
    this.goalProgress,
    this.phases,
    required this.milestones,
    required this.yearlyCoverage,
    required this.tape,
  });
}

/// @agent gemini-4-neon
double? computeBmi(double? weightKg, double? heightCm) {
  if (weightKg == null || heightCm == null) return null;
  if (!weightKg.isFinite || !heightCm.isFinite) return null;
  if (weightKg <= 0 || heightCm <= 0) return null;
  final heightM = heightCm / 100.0;
  return weightKg / (heightM * heightM);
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
  final diff = waistNavelCm! - neckCm!;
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
  final sum = waistNarrowestCm! + hipCm! - neckCm!;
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
    final muscles = <double>[];
    String? muscleUnit;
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
            muscles.add(m.valueInKg);
            muscleUnit ??= 'kg';
          } else {
            muscles.add(m.value);
            muscleUnit ??= m.unit;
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
      muscle: _mean(muscles),
      muscleUnit: muscleUnit,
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
        muscle: d.muscle,
        muscleUnit: d.muscleUnit,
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
  BodyDay? firstWeightDay;
  for (final d in days) {
    if (d.weightKg != null) {
      firstWeightDay ??= d;
      latestWeightDay = d;
      if (peakDay == null || d.weightKg! > peakDay.weightKg!) {
        peakDay = d;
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
  final bmi25Kg = heightCm != null && heightCm > 0
      ? 25.0 * (heightCm / 100.0) * (heightCm / 100.0)
      : null;
  final goalProgress = _buildGoalProgress(
    goalWeightKg: goalWeightKg,
    peakDay: peakDay,
    firstWeightDay: firstWeightDay,
    latestWeightDay: latestWeightDay,
    heightCm: heightCm,
  );
  final phases = buildLossPhases(weeks);
  final milestones = _buildMilestones(
    days: days,
    peakDay: peakDay,
    latestWeightDay: latestWeightDay,
    heightCm: heightCm,
    goalWeightKg: goalWeightKg,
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
LossPhases? buildLossPhases(List<BodyWeek> weeks) {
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
        PhasePoint(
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
            PhasePoint(
              week: i,
              date: slice[i].monday,
              lossKg: prevStartW - slice[i].weightKg!,
            ),
        ],
      );
    }
  }

  return LossPhases(current: curPhase, previous: prevPhase);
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
    muscle: avg((d) => d.muscle),
    waterPct: avg((d) => d.waterPct),
    visceralFat: avg((d) => d.visceralFat),
    boneKg: avg((d) => d.boneKg),
    weighInDays: list.where((d) => d.weightKg != null).length,
  );
}

/// @agent gemini-4-neon
TrendSummary? _buildTrendSummary(
    BodyDay? latestWeightDay, Map<Date, double> trends) {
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

  return TrendSummary(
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
  required BodyDay? peakDay,
  required BodyDay? firstWeightDay,
  required BodyDay? latestWeightDay,
  required double? heightCm,
}) {
  if (goalWeightKg == null ||
      goalWeightKg <= 0 ||
      latestWeightDay == null ||
      peakDay == null) {
    return null;
  }
  final curKg = latestWeightDay.trendWeightKg ?? latestWeightDay.weightKg!;
  final peakKg = peakDay.weightKg!;
  final bmiAtGoal = computeBmi(goalWeightKg, heightCm);

  if (peakKg > goalWeightKg) {
    final total = peakKg - goalWeightKg;
    final done = math.max(0.0, peakKg - curKg);
    final pct = (100.0 * done / total).clamp(0.0, 100.0);
    return GoalProgress(
      goalKg: goalWeightKg,
      startKg: peakKg,
      currentKg: curKg,
      remainingKg: math.max(0.0, curKg - goalWeightKg),
      pctDone: pct,
      bmiAtGoal: bmiAtGoal,
    );
  }

  final startKg = firstWeightDay?.weightKg ?? curKg;
  if (goalWeightKg > startKg) {
    final total = goalWeightKg - startKg;
    final done = math.max(0.0, curKg - startKg);
    final pct = (100.0 * done / total).clamp(0.0, 100.0);
    return GoalProgress(
      goalKg: goalWeightKg,
      startKg: startKg,
      currentKg: curKg,
      remainingKg: math.max(0.0, goalWeightKg - curKg),
      pctDone: pct,
      bmiAtGoal: bmiAtGoal,
    );
  }

  return GoalProgress(
    goalKg: goalWeightKg,
    startKg: startKg,
    currentKg: curKg,
    remainingKg: 0.0,
    pctDone: 100.0,
    bmiAtGoal: bmiAtGoal,
  );
}

/// @agent gemini-4-neon
List<BodyMilestone> _buildMilestones({
  required List<BodyDay> days,
  required BodyDay? peakDay,
  required BodyDay? latestWeightDay,
  required double? heightCm,
  required double? goalWeightKg,
  required WeightUnit weightUnit,
}) {
  if (peakDay == null || latestWeightDay == null) return const [];
  final peakW = peakDay.weightKg!;
  final curW = latestWeightDay.weightKg!;

  final rawTargets = <(double targetKg, MilestoneKind kind, double? stepVal)>[];

  if (weightUnit == WeightUnit.kg) {
    final floorTarget = math.max(
      50.0,
      math.min(goalWeightKg ?? 70.0, curW - 2.0),
    );
    var step = (peakW / 10.0).floor() * 10;
    while (step >= floorTarget - 0.1) {
      final t = step.toDouble();
      if (t < peakW - 1.5) {
        rawTargets.add((t, MilestoneKind.step, t));
      }
      step -= step <= 80 ? 5 : 10;
    }
  } else {
    final peakLb = WeightUnit.lb.fromKg(peakW);
    final curLb = WeightUnit.lb.fromKg(curW);
    final goalLb =
        goalWeightKg != null ? WeightUnit.lb.fromKg(goalWeightKg) : 150.0;
    final floorLb = math.max(110.0, math.min(goalLb, curLb - 5.0));
    var step = (peakLb / 20.0).floor() * 20;
    while (step >= floorLb - 0.1) {
      final tLb = step.toDouble();
      final tKg = WeightUnit.lb.toKg(tLb);
      if (tKg < peakW - 1.5) {
        rawTargets.add((tKg, MilestoneKind.step, tLb));
      }
      step -= step <= 180 ? 10 : 20;
    }
  }

  if (heightCm != null && heightCm > 0) {
    final bmi25 = 25.0 * (heightCm / 100.0) * (heightCm / 100.0);
    if (bmi25 < peakW - 1.0) {
      rawTargets.add((bmi25, MilestoneKind.bmi25, null));
    }
  }
  if (goalWeightKg != null && goalWeightKg > 0 && goalWeightKg < peakW) {
    rawTargets.add((goalWeightKg, MilestoneKind.goal, null));
  }

  rawTargets.sort((a, b) => b.$1.compareTo(a.$1));

  final deduped = <(double, MilestoneKind, double?)>[];
  for (final item in rawTargets) {
    if (deduped.isNotEmpty && (deduped.last.$1 - item.$1).abs() <= 0.6) {
      if (item.$2 != MilestoneKind.step &&
          deduped.last.$2 == MilestoneKind.step) {
        deduped[deduped.length - 1] = item;
      }
      continue;
    }
    deduped.add(item);
  }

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
    out.add(BodyMilestone(
      kind: kind,
      targetKg: targetKg,
      stepValueInUnit: stepVal,
      reached: reachedDate != null,
      reachedDate: reachedDate,
      remainingKg: math.max(0.0, curW - targetKg),
    ));
  }
  return out;
}

/// @agent gemini-4-neon
List<YearlyCoverage> _buildYearlyCoverage(List<BodyDay> days) {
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
      YearlyCoverage(
        year: entry.key,
        weightDays: entry.value.weight,
        scaleDays: entry.value.scale,
        tapeDays: entry.value.tape,
      ),
  ];
}

/// @agent gemini-4-neon
TapeAnalytics _buildTapeAnalytics(List<BodyDay> days, double? heightCm) {
  final sessions = [
    for (final d in days)
      if (d.hasTapeValues) TapeSession(date: d.date, valuesCm: d.tapeCm),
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

  NavySummary? navy;
  NavySummary? fallbackNavy;
  for (final session in sessions.reversed) {
    final values = session.valuesCm;
    final hasAnyNavySite = values.containsKey(MeasurementKind.neck) ||
        values.containsKey(MeasurementKind.waistNavel) ||
        values.containsKey(MeasurementKind.waistNarrowest) ||
        values.containsKey(MeasurementKind.hip);
    if (!hasAnyNavySite) continue;
    final candidate = NavySummary(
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

  return TapeAnalytics(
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

/// @agent gemini-4-neon
double _log10(double x) => math.log(x) / math.ln10;
