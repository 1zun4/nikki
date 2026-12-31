import 'dart:math' as math;

import 'package:mona/controllers/body_formulas.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/data/model/measurement.dart';

/// @agent claude-opus-5-6
Forecast buildForecast(
  BodyReport body,
  FoodReport food, {
  required double? heightCm,
  ForecastPlan? plan,
  Date? hormonesSince,
}) {
  final limitKg = weightForBmi(Forecast.lowestBmi, heightCm);
  final goal = body.goalProgress;
  if (limitKg != null && goal != null && goal.goalKg < limitKg - 1e-9) {
    return const Forecast(isBelowLimit: true);
  }

  final hormones = plan?.hormones ?? HormoneTherapy.none;
  final period = food.energy;
  final gaps = {
    if (limitKg == null) ForecastGap.height,
    if (period != null &&
        food.today.daysSince(period.end) > Forecast.newestFoodDays)
      ForecastGap.recentFood,
    if (hormones != HormoneTherapy.none && hormonesSince == null)
      ForecastGap.hormoneStart,
  };
  if (period?.balance == null || gaps.isNotEmpty) return Forecast(gaps: gaps);

  BodyChange hormonesUntil(Date date) => hormonesSince == null
      ? hormoneChange(HormoneTherapy.none, 0)
      : hormoneChange(hormones, date.daysSince(hormonesSince));

  final basis = forecastBasis(
    period!,
    digestionShare: _digestionShareIn(period, food),
    hormones: _between(
      hormonesUntil(period.start),
      hormonesUntil(period.end.add(const Duration(days: 1))),
    ),
  );
  if (basis == null) {
    return const Forecast(gaps: {ForecastGap.restingEnergy});
  }

  ForecastCourse courseOf(ForecastPlan? plan) {
    ForecastRun run(double extraKcal) => runForecast(
          basis,
          plan: plan,
          goalKg: goal?.goalKg,
          isGaining: goal?.isGaining ?? false,
          limitKg: limitKg!,
          extraKcal: extraKcal,
          hormonesOn: (day) =>
              hormonesUntil(basis.start.add(Duration(days: day))),
        );
    return ForecastCourse(
      middle: run(0),
      moreEnergyUsed: run(energySpreadKcal(basis)),
      lessEnergyUsed: run(-energySpreadKcal(basis)),
    );
  }

  return Forecast(
    basis: basis,
    present: courseOf(null),
    plan: plan == null ? null : courseOf(plan),
  );
}

/// @agent claude-opus-5-6
double? _digestionShareIn(EnergyPeriod period, FoodReport food) {
  final averages = averagesOf(food.days.where((day) =>
      !day.date.isBefore(period.start) && !day.date.isAfter(period.end)));
  double? mean(MeasurementKind kind) =>
      (averages.daysWithValue[kind] ?? 0) < EnergyPeriod.loggedDaysNeeded
          ? null
          : averages[kind];
  return digestionShareOf(
    carbsG: mean(MeasurementKind.carbs),
    proteinG: mean(MeasurementKind.protein),
    fatG: mean(MeasurementKind.fat),
  );
}

/// @agent claude-opus-5-6
BodyChange _between(BodyChange from, BodyChange to) => (
      fatKg: to.fatKg - from.fatKg,
      leanKg: to.leanKg - from.leanKg,
      weightKg: to.weightKg - from.weightKg,
    );

/// @agent claude-opus-5-6
ForecastBasis? forecastBasis(
  EnergyPeriod period, {
  double? digestionShare,
  BodyChange hormones = (fatKg: 0, leanKg: 0, weightKg: 0),
}) {
  final intake = period.intakeKcal!;
  final changeKg = period.changeKg!;
  final balance = energyBalance(
    intakeKcal: intake,
    startKg: period.startKg!,
    changeKg: changeKg - hormones.weightKg,
    fatPct: period.fatPct!,
    days: EnergyPeriod.days,
  );
  if (balance == null) return null;
  final fatChange = balance.fatChangeKg + hormones.fatKg;
  final leanChange = balance.leanChangeKg + hormones.leanKg;
  final share = digestionShare ?? 0.1;
  final active = balance.expenditureKcal -
      share * intake -
      restingEnergyKcal(
        leanKg: balance.leanKg + leanChange / 2,
        fatKg: balance.fatKg + fatChange / 2,
      );
  if (active <= 0) return null;
  return (
    start: period.end.add(const Duration(days: 1)),
    fatKg: balance.fatKg + fatChange,
    leanKg: balance.leanKg + leanChange,
    otherKg: hormones.weightKg - hormones.fatKg - hormones.leanKg,
    intakeKcal: intake,
    expenditureKcal: balance.expenditureKcal,
    digestionShare: share,
    hasMacros: digestionShare != null,
    activityPerKg: active / (period.startKg! + changeKg / 2),
  );
}

/// @agent claude-opus-5-6
double energySpreadKcal(ForecastBasis basis) => 0.05 * basis.expenditureKcal;

/// @agent claude-opus-5-6
ForecastRun runForecast(
  ForecastBasis basis, {
  ForecastPlan? plan,
  double? goalKg,
  bool isGaining = false,
  required double limitKg,
  double extraKcal = 0,
  BodyChange Function(int day)? hormonesOn,
}) {
  final startKg = basis.fatKg + basis.leanKg + basis.otherKg;
  final planStart =
      plan == null ? null : math.max(0, plan.start.daysSince(basis.start));
  final planEnd = plan?.end == PlanEnd.onDate
      ? plan!.endDate?.daysSince(basis.start)
      : null;

  final days = <ForecastDay>[];
  final stages = <ForecastStage>[];
  var (fatKg, leanKg, otherKg) = (basis.fatKg, basis.leanKg, basis.otherKg);
  int? goalDay;
  int? exitDay;
  double? upkeepKcal;

  for (var day = 0; day <= Forecast.days; day++) {
    final weightKg = fatKg + leanKg + otherKg;
    final isFalling = day > 0 && weightKg < days.last.weightKg - 1e-9;
    if (isFalling && weightKg < limitKg) {
      return ForecastRun(
          days: days, stages: stages, goalDay: goalDay, endsAtLimit: true);
    }
    if (day > 0 && (fatKg <= 0 || leanKg <= 0)) break;
    if (goalKg != null &&
        (isGaining ? weightKg >= goalKg - 1e-9 : weightKg <= goalKg + 1e-9)) {
      goalDay ??= day;
    }

    final isPlanned = planStart != null && day >= planStart;
    final perKg =
        basis.activityPerKg + (isPlanned ? plan!.activityKcal / startKg : 0);
    final used =
        restingEnergyKcal(leanKg: leanKg, fatKg: fatKg) + perKg * weightKg;
    double upkeepAt(double offset) =>
        (used + offset) / (1 - basis.digestionShare);

    var phase = ForecastPhase.present;
    var intake = basis.intakeKcal;
    if (isPlanned) {
      exitDay ??= switch (plan!.end) {
        PlanEnd.atGoal => goalDay == null ? null : day,
        PlanEnd.onDate => planEnd != null && day >= planEnd ? planEnd : null,
        PlanEnd.never => null,
      };
      phase = ForecastPhase.plan;
      intake = plan!.intakeKcal;
      if (exitDay != null) {
        final part = plan.transitionWeeks == 0
            ? 1.0
            : (day - exitDay) / (7 * plan.transitionWeeks);
        final target = upkeepAt(0) + plan.surplusKcal;
        if (part < 1) {
          phase = ForecastPhase.transition;
          intake += (target - intake) * part;
        } else {
          phase = ForecastPhase.upkeep;
          intake = upkeepKcal ??= target;
        }
      }
    }

    if (stages.isEmpty || stages.last.phase != phase) {
      final isUpkeep = phase == ForecastPhase.upkeep;
      final spread = energySpreadKcal(basis);
      stages.add((
        phase: phase,
        day: day,
        weightKg: weightKg,
        fromKcal: isUpkeep ? upkeepAt(-spread) : intake,
        toKcal: isUpkeep ? upkeepAt(spread) : intake,
      ));
    }
    days.add((
      fatKg: fatKg,
      leanKg: leanKg,
      weightKg: weightKg,
      intakeKcal: intake,
    ));

    final change = tissueChangeOfEnergy(
      fatKg: fatKg,
      leanKg: leanKg,
      kcal: intake - used - basis.digestionShare * intake - extraKcal,
    );
    if (change == null) break;
    fatKg += change.fatKg;
    leanKg += change.leanKg;
    if (hormonesOn != null) {
      final hormones = _between(hormonesOn(day), hormonesOn(day + 1));
      fatKg += hormones.fatKg;
      leanKg += hormones.leanKg;
      otherKg += hormones.weightKg - hormones.fatKg - hormones.leanKg;
    }
  }
  return ForecastRun(days: days, stages: stages, goalDay: goalDay);
}
