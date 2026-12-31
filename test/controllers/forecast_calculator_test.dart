import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/controllers/body_formulas.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/controllers/forecast_calculator.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/data/model/measurement.dart';

final _today = Date(year: 2027, month: 3, day: 10);

/// @agent claude-opus-5-6
Date _in(int days) => _today.add(Duration(days: days));

/// @agent claude-opus-5-6
Forecast _forecast({
  double startKg = 80,
  double kgPerDay = 0,
  double fatPct = 25,
  double intakeKcal = 2400,
  double? heightCm = 170,
  double? goalKg,
  double? goalStartKg,
  int lastFood = 1,
  int macroDays = 0,
  ForecastPlan? plan,
  Date? hormonesSince,
}) {
  final body = <Measurement>[];
  final totals = <Measurement>[];
  for (var i = 0; i < 28; i++) {
    final date = _in(i - 27 - lastFood);
    Measurement row(MeasurementKind kind, double value, String unit) =>
        Measurement(
          time: DateTime(date.year, date.month, date.day, 0, 30),
          kind: kind,
          value: value,
          unit: unit,
          source: 'manual',
        );
    body
      ..add(row(MeasurementKind.weight, startKg + kgPerDay * i, 'kg'))
      ..add(row(MeasurementKind.fatPct, fatPct, '%'));
    totals.add(row(MeasurementKind.energy, intakeKcal, 'kcal'));
    if (i < macroDays) {
      totals
        ..add(row(MeasurementKind.carbs, 225, 'g'))
        ..add(row(MeasurementKind.protein, 100, 'g'))
        ..add(row(MeasurementKind.fat, 700 / 9, 'g'));
    }
  }
  final report = buildBodyReport(
    body,
    heightCm: heightCm,
    goalWeightKg: goalKg,
    goalStartKg: goalStartKg,
  );
  return buildForecast(
    report,
    buildFoodReport(totals, const [], report, today: _today),
    heightCm: heightCm,
    plan: plan,
    hormonesSince: hormonesSince,
  );
}

/// @agent claude-opus-5-6
void main() {
  group('energy into fat and lean mass', () {
    for (final (fatKg, kcal, fat, lean) in [
      (12.0, -28399.0, -2.5336, -2.4664),
      (25.0, -69517.0, -6.7354, -3.2646),
      (20.0, (39500 * 3.3773 + 7600 * 1.6227) / 4.184, 3.3773, 1.6227),
    ]) {
      test('$kcal kcal from $fatKg kg of fat', () {
        final change =
            tissueChangeOfEnergy(fatKg: fatKg, leanKg: 55, kcal: kcal)!;
        expect(change.fatKg, closeTo(fat, 1e-4));
        expect(change.leanKg, closeTo(lean, 1e-4));
      });
    }

    test('no energy changes nothing, and nothing is made of no fat', () {
      expect(tissueChangeOfEnergy(fatKg: 20, leanKg: 55, kcal: 0),
          (fatKg: 0.0, leanKg: 0.0));
      expect(tissueChangeOfEnergy(fatKg: 0, leanKg: 55, kcal: -100), isNull);
      expect(tissueChangeOfEnergy(fatKg: 20, leanKg: 55, kcal: double.nan),
          isNull);
    });
  });

  test('digestion by what was eaten', () {
    for (final (protein, carbs, fat, kcal, digestion) in [
      (100.0, 225.0, 700 / 9, 2000, 185.0),
      (160.0, 155.0, 60.0, 1800, 220.0),
      (80.0, 120.0, 1400 / 9, 2200, 151.0),
    ]) {
      final share =
          digestionShareOf(carbsG: carbs, proteinG: protein, fatG: fat)!;
      expect(share * kcal, closeTo(digestion, 1e-9));
    }
    expect(digestionShareOf(carbsG: 0, proteinG: 0, fatG: 0), isNull);
    expect(digestionShareOf(carbsG: null, proteinG: 90, fatG: 70), isNull);
  });

  test('hormones follow the measured points and stay flat after them', () {
    for (final (therapy, months, fat, lean, weight) in [
      (HormoneTherapy.transWomen, 6, 1.5, -1.2, 0.9),
      (HormoneTherapy.transWomen, 12, 3.0, -2.4, 1.8),
      (HormoneTherapy.transWomen, 18, 3.3, -3.3, 2.4),
      (HormoneTherapy.transWomen, 24, 3.6, -4.2, 3.0),
      (HormoneTherapy.transWomen, 60, 3.6, -4.2, 3.0),
      (HormoneTherapy.transMen, 6, -1.3, 1.95, 0.85),
      (HormoneTherapy.transMen, 12, -2.6, 3.9, 1.7),
      (HormoneTherapy.transMen, 24, -2.6, 3.9, 1.7),
      (HormoneTherapy.transWomen, -6, 0.0, 0.0, 0.0),
      (HormoneTherapy.none, 12, 0.0, 0.0, 0.0),
    ]) {
      final change = hormoneChange(therapy, (months * 365.25 / 12).round());
      expect(change.fatKg, closeTo(fat, 0.005), reason: '$therapy $months');
      expect(change.leanKg, closeTo(lean, 0.005), reason: '$therapy $months');
      expect(change.weightKg, closeTo(weight, 0.005),
          reason: '$therapy $months');
    }
  });

  test('the energy use is split into rest, digestion and activity', () {
    final basis = _forecast().basis!;
    expect(basis.start, _today);
    expect(basis.fatKg, closeTo(20, 1e-9));
    expect(basis.leanKg, closeTo(60, 1e-9));
    expect(basis.expenditureKcal, closeTo(2400, 1e-9));
    expect(basis.activityPerKg, closeTo((2400 - 240 - 1625.717) / 80, 1e-4));
  });

  test('digestion follows the food of enough days, else a mixed diet', () {
    final measured = _forecast(macroDays: 20).basis!;
    expect(measured.hasMacros, isTrue);
    expect(measured.digestionShare, closeTo(0.0925, 1e-9));
    final mixed = _forecast(macroDays: 19).basis!;
    expect(mixed.hasMacros, isFalse);
    expect(mixed.digestionShare, 0.1);
  });

  test('eating the upkeep changes nothing', () {
    final forecast = _forecast(
      plan: ForecastPlan(intakeKcal: 2400, start: _today),
    );
    for (final day in forecast.plan!.middle.days) {
      expect(day.weightKg, closeTo(80, 1e-6));
      expect(day.fatKg, closeTo(20, 1e-6));
    }
    expect(forecast.plan!.middle.days.length, Forecast.days + 1);
  });

  test('the first day of a plan, worked out by hand', () {
    final days = _forecast(
      plan: ForecastPlan(intakeKcal: 1900, activityKcal: 200, start: _today),
    ).plan!.middle.days;
    expect(days[1].weightKg - days[0].weightKg, closeTo(-0.09517, 1e-5));
    expect(days[1].fatKg - days[0].fatKg, closeTo(-0.06258, 1e-5));
  });

  test('the present course goes on as measured, with and without hormones', () {
    for (final therapy in HormoneTherapy.values) {
      final forecast = _forecast(
        kgPerDay: -0.05,
        plan:
            ForecastPlan(intakeKcal: 2000, start: _in(400), hormones: therapy),
        hormonesSince: _in(-200),
      );
      final days = forecast.present!.middle.days;
      expect(days.first.weightKg, closeTo(80 - 28 * 0.05, 1e-6));
      expect(days[1].weightKg - days[0].weightKg, closeTo(-0.05, 0.003),
          reason: '$therapy');
    }
  });

  test('more energy used weighs less, and the range opens from the start', () {
    final present = _forecast().present!;
    expect(present.rangeAt(0, (day) => day.weightKg).low, closeTo(80, 1e-6));
    var width = 0.0;
    for (final day in [30, 180, 365, 730]) {
      final (:low, :high) = present.rangeAt(day, (it) => it.weightKg);
      expect(low, present.moreEnergyUsed.dayAt(day).weightKg);
      expect(high, present.lessEnergyUsed.dayAt(day).weightKg);
      expect(high - low, greaterThan(width));
      width = high - low;
    }
  });

  group('goal', () {
    ForecastPlan plan({int weeks = 0, double surplus = 0}) => ForecastPlan(
          intakeKcal: 1900,
          start: _in(10),
          end: PlanEnd.atGoal,
          transitionWeeks: weeks,
          surplusKcal: surplus,
        );

    test('is reached, and the weight then stays', () {
      final forecast = _forecast(goalKg: 75, plan: plan());
      final run = forecast.plan!.middle;
      final day = run.goalDay!;
      expect(run.days[day].weightKg, lessThanOrEqualTo(75));
      expect(run.days[day - 1].weightKg, greaterThan(75));
      expect(run.days.last.weightKg, closeTo(run.days[day].weightKg, 1e-6));
      expect([
        for (final stage in run.stages) stage.phase
      ], [
        ForecastPhase.present,
        ForecastPhase.plan,
        ForecastPhase.upkeep,
      ]);
      expect(run.stages.map((stage) => stage.day), [0, 10, day]);
      expect((run.stages.last.fromKcal + run.stages.last.toKcal) / 2,
          closeTo(run.days.last.intakeKcal, 1e-9));
      final (:first, :last) = forecast.plan!.goalDays;
      expect(first, lessThan(day));
      expect(last, greaterThan(day));
      expect(forecast.present!.goalDays.last, isNull);
    });

    test('is not reached by a plan that leads elsewhere', () {
      final forecast = _forecast(goalKg: 85, plan: plan());
      expect(forecast.plan!.goalDays, (first: null, last: null));
      expect(forecast.plan!.middle.stages.last.phase, ForecastPhase.plan);
    });

    test('above the weight is reached by gaining', () {
      final run = _forecast(
        goalKg: 83,
        plan:
            ForecastPlan(intakeKcal: 2900, start: _today, end: PlanEnd.atGoal),
      ).plan!.middle;
      expect(run.goalDay, greaterThan(0));
      expect(run.days[run.goalDay!].weightKg, greaterThanOrEqualTo(83));
    });

    test('already passed counts from the first day', () {
      for (final weeks in [0, 8]) {
        final run =
            _forecast(goalKg: 81, goalStartKg: 90, plan: plan(weeks: weeks))
                .plan!
                .middle;
        expect(run.goalDay, 0);
        expect(run.stages.map((stage) => stage.phase),
            [ForecastPhase.present, ForecastPhase.upkeep]);
      }
    });

    test('leads into upkeep without a jump', () {
      final run = _forecast(
        goalKg: 75,
        plan: plan(weeks: 8, surplus: 150),
      ).plan!.middle;
      expect([
        for (final stage in run.stages) stage.phase
      ], [
        ForecastPhase.present,
        ForecastPhase.plan,
        ForecastPhase.transition,
        ForecastPhase.upkeep,
      ]);
      expect(run.stages[3].day - run.stages[2].day, 56);
      for (var day = 11; day < run.days.length; day++) {
        expect(run.days[day].intakeKcal - run.days[day - 1].intakeKcal,
            inInclusiveRange(-1, 13));
        expect((run.days[day].weightKg - run.days[day - 1].weightKg).abs(),
            lessThan(0.09));
      }
      expect(run.days.last.weightKg,
          greaterThan(run.days[run.stages.last.day].weightKg));
    });

    test('is where the transition ends', () {
      for (final (startKg, goalKg, intakeKcal) in [
        (80.0, 72.0, 1900.0),
        (80.0, 86.0, 3000.0),
      ]) {
        final course = _forecast(
          startKg: startKg,
          goalKg: goalKg,
          plan: ForecastPlan(
            intakeKcal: intakeKcal,
            start: _today,
            end: PlanEnd.atGoal,
            transitionWeeks: 8,
          ),
        ).plan!;
        for (final run in course.runs) {
          expect(run.days[run.goalDay!].weightKg, closeTo(goalKg, 0.03));
        }
        final run = course.middle;
        final [_, transition, upkeep] = run.stages;
        expect(upkeep.day - transition.day, 56);
        expect(upkeep.day, run.goalDay);
        expect(transition.fromKcal, intakeKcal);
        expect(upkeep.weightKg, closeTo(goalKg, 1e-5));
        expect(run.days.last.weightKg, closeTo(goalKg, 1e-5));
      }
    });

    test('closer than the transition makes it shorter', () {
      final run = _forecast(
        goalKg: 79,
        plan: ForecastPlan(
          intakeKcal: 1900,
          start: _today,
          end: PlanEnd.atGoal,
          transitionWeeks: 8,
        ),
      ).plan!.middle;
      expect(run.stages.map((stage) => stage.phase),
          [ForecastPhase.transition, ForecastPhase.upkeep]);
      expect(run.stages.last.day, inExclusiveRange(14, 56));
      expect(run.days.last.weightKg, closeTo(79, 1e-5));
    });

    test('is the lowest point when more is eaten afterwards', () {
      final run = _forecast(
        goalKg: 75,
        plan: plan(weeks: 8, surplus: 300),
      ).plan!.middle;
      expect(run.days.map((day) => day.weightKg).min, closeTo(75, 1e-5));
      expect(run.goalDay, lessThan(run.stages.last.day));
    });

    test('at a BMI of 18.5 is reached and never undershot', () {
      final limitKg = weightForBmi(18.5, 170)!;
      for (final weeks in [0, 8]) {
        final course = _forecast(
          startKg: 58,
          intakeKcal: 2000,
          goalKg: limitKg,
          plan: ForecastPlan(
            intakeKcal: 1600,
            start: _today,
            end: PlanEnd.atGoal,
            transitionWeeks: weeks,
          ),
        ).plan!;
        expect(course.goalDays.last, isNotNull, reason: '$weeks');
        expect(course.middle.endsAtLimit, isFalse);
        expect(course.middle.days.length, Forecast.days + 1);
        for (final run in course.runs) {
          expect(run.days.map((day) => day.weightKg).min,
              inInclusiveRange(limitKg - 1e-5, limitKg + 0.03));
        }
      }
    });
  });

  group('a BMI of 18.5', () {
    final limitKg = weightForBmi(18.5, 170)!;

    test('is the lowest goal with a forecast', () {
      final below = _forecast(goalKg: limitKg - 0.1);
      expect(below.isBelowLimit, isTrue);
      expect(below.course, isNull);
      expect(_forecast(goalKg: limitKg).present, isNotNull);
    });

    test('ends a course that falls below it', () {
      final forecast = _forecast(
        startKg: 56,
        intakeKcal: 2000,
        plan: ForecastPlan(intakeKcal: 1400, start: _today),
      );
      final plan = forecast.plan!;
      expect(plan.endsAtLimit, isTrue);
      expect(plan.middle.days.length, lessThan(100));
      for (final run in plan.runs) {
        expect(run.days.map((day) => day.weightKg),
            everyElement(greaterThanOrEqualTo(limitKg)));
      }
      expect(plan.rangeAt(700, (day) => day.weightKg).low,
          greaterThanOrEqualTo(limitKg));
    });

    test('leaves a course that rises towards it alone', () {
      final forecast = _forecast(
        startKg: 50,
        intakeKcal: 1900,
        plan: ForecastPlan(intakeKcal: 2400, start: _today),
      );
      expect(forecast.plan!.middle.endsAtLimit, isFalse);
      expect(forecast.plan!.middle.days.length, Forecast.days + 1);
      final falling = _forecast(
        startKg: 50,
        intakeKcal: 1900,
        plan: ForecastPlan(intakeKcal: 1700, start: _today),
      );
      expect(falling.plan!.middle.days.length, 1);
    });
  });

  test('a plan from the past goes on where it stands', () {
    final running = _forecast(
      plan: ForecastPlan(intakeKcal: 1900, start: _in(-40)),
    ).plan!.middle;
    expect(running.stages.single.phase, ForecastPhase.plan);

    final leaving = _forecast(
      plan: ForecastPlan(
        intakeKcal: 1900,
        start: _in(-40),
        end: PlanEnd.onDate,
        endDate: _in(-7),
        transitionWeeks: 2,
      ),
    ).plan!.middle;
    expect(leaving.stages.map((stage) => (stage.phase, stage.day)), [
      (ForecastPhase.transition, 0),
      (ForecastPhase.upkeep, 7),
    ]);
    expect(leaving.days.first.intakeKcal, closeTo((1900 + 2400) / 2, 1e-6));
  });

  test('extra activity counts only as far as it was not measured yet', () {
    double weightAfter(int ago, {double activityKcal = 280}) => _forecast(
          plan: ForecastPlan(
            intakeKcal: 2400,
            activityKcal: activityKcal,
            start: _in(-ago),
          ),
        ).plan!.middle.days[100].weightKg;
    expect(weightAfter(0), lessThan(79));
    expect(weightAfter(14), closeTo(weightAfter(0, activityKcal: 140), 1e-9));
    expect(weightAfter(28), closeTo(80, 1e-6));
    expect(weightAfter(200), closeTo(80, 1e-6));
  });

  test('hormones that start later change nothing before', () {
    ForecastRun run(Date since) => _forecast(
          plan: ForecastPlan(
            intakeKcal: 2400,
            start: _today,
            hormones: HormoneTherapy.transWomen,
          ),
          hormonesSince: since,
        ).plan!.middle;
    final later = run(_in(100));
    expect(later.days[100].fatKg, closeTo(20, 1e-6));
    expect(later.days[200].fatKg, greaterThan(20.5));
    expect(run(_in(-2000)).days[200].fatKg, closeTo(20, 1e-6));
  });

  test('fat never falls to nothing', () {
    final forecast = _forecast(
      startKg: 70,
      fatPct: 3,
      plan: ForecastPlan(
        intakeKcal: 2400,
        start: _today,
        hormones: HormoneTherapy.transMen,
      ),
      hormonesSince: _today,
    );
    final run = forecast.plan!.middle;
    expect(run.days.length, lessThan(Forecast.days));
    expect(run.endsAtLimit, isFalse);
    expect(run.days.map((day) => day.fatKg), everyElement(greaterThan(0)));
  });

  test('what is missing is named and nothing is made up', () {
    expect(_forecast(heightCm: null).gaps, {ForecastGap.height});
    expect(_forecast(lastFood: 14).gaps, isEmpty);
    expect(_forecast(lastFood: 15).gaps, {ForecastGap.recentFood});
    expect(_forecast(intakeKcal: 1700).gaps, {ForecastGap.restingEnergy});
    final hormones = ForecastPlan(
      intakeKcal: 2000,
      start: _today,
      hormones: HormoneTherapy.transWomen,
    );
    expect(_forecast(plan: hormones).gaps, {ForecastGap.hormoneStart});
    for (final forecast in [
      _forecast(heightCm: null),
      _forecast(lastFood: 15),
      _forecast(intakeKcal: 1700),
      _forecast(plan: hormones),
    ]) {
      expect(forecast.course, isNull);
    }
    final empty = buildBodyReport(const []);
    final nothing = buildForecast(
      empty,
      buildFoodReport(const [], const [], empty, today: _today),
      heightCm: 170,
    );
    expect(nothing.course, isNull);
    expect(nothing.basis, isNull);
  });

  test('a plan is read back as it was written', () {
    final plan = ForecastPlan(
      intakeKcal: 1850,
      activityKcal: 120,
      start: _today,
      end: PlanEnd.onDate,
      endDate: _in(90),
      transitionWeeks: 4,
      surplusKcal: 100,
      hormones: HormoneTherapy.transMen,
    );
    final read = ForecastPlan.parse(plan.toJson())!;
    expect(read.toJson(), plan.toJson());
    expect(read.endDate, plan.endDate);
    for (final broken in [
      '',
      '[]',
      '{}',
      plan.toJson().replaceFirst('onDate', 'someday'),
      plan.toJson().replaceFirst('2027-03-10', 'yesterday'),
    ]) {
      expect(ForecastPlan.parse(broken), isNull, reason: broken);
    }
  });
}
