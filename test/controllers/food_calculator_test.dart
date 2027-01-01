import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/controllers/body_formulas.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';

final _first = DateTime(2026, 3, 1);

DateTime _at(int day, [int hour = 0]) =>
    DateTime(_first.year, _first.month, _first.day + day, hour);

Date _date(int day) => Date(year: 2026, month: 3, day: 1 + day);

String _text(int day) => '${_at(day)}'.substring(0, 10);

Measurement _total(int day, MeasurementKind kind, double value,
        {String source = 'yazio'}) =>
    Measurement(
      time: _at(day),
      kind: kind,
      value: value,
      unit: kind.dayTotalUnit,
      source: source,
    );

Measurement _weight(int day, double kg) => Measurement(
    time: _at(day, 7), kind: MeasurementKind.weight, value: kg, unit: 'kg');

Measurement _fat(int day, double pct) => Measurement(
    time: _at(day, 7), kind: MeasurementKind.fatPct, value: pct, unit: '%');

Meal _meal(
  int day,
  String daytime,
  String name,
  Map<String, double> nutrients, {
  String source = 'yazio',
  String? food,
  int hour = 12,
}) =>
    Meal(
      day: _text(day),
      time: _at(day, hour),
      daytime: daytime,
      name: name,
      food: food,
      nutrients: nutrients,
      source: source,
      key: '$day/$daytime/$name/$hour',
    );

FoodReport _report({
  List<Measurement> totals = const [],
  List<Meal> meals = const [],
  List<Measurement> body = const [],
  required int today,
}) =>
    buildFoodReport(totals, meals, buildBodyReport(body), today: _date(today));

/// @agent claude-opus-5-6
void main() {
  group('formulas', () {
    for (final (fat, change, fatChange, leanChange) in [
      (12.0, -5.0, -2.5336, -2.4664),
      (25.0, -10.0, -6.7354, -3.2646),
      (20.0, 5.0, 3.3773, 1.6227),
    ]) {
      test('splits $change kg at $fat kg of fat', () {
        final split =
            splitWeightChange(fatKg: fat, leanKg: 50, changeKg: change)!;
        expect(split.fatKg, closeTo(fatChange, 5e-5));
        expect(split.leanKg, closeTo(leanChange, 5e-5));
      });
    }

    for (final (fat, change, kcal) in [
      (12.0, -5.0, -28399.0),
      (25.0, -10.0, -69517.0),
      (40.0, -10.0, -77312.0),
    ]) {
      test('energy of $change kg at $fat kg of fat', () {
        final (:fatKg, :leanKg) =
            splitWeightChange(fatKg: fat, leanKg: 50, changeKg: change)!;
        expect(energyOfTissueKcal(fatKg: fatKg, leanKg: leanKg),
            closeTo(kcal, 0.6));
      });
    }

    for (final (lean, fat, kcal) in [
      (45.0, 20.0, 1301.6),
      (60.0, 20.0, 1625.7),
      (62.0, 38.0, 1725.7),
    ]) {
      test('resting energy of $lean kg lean and $fat kg fat', () {
        expect(
            restingEnergyKcal(leanKg: lean, fatKg: fat), closeTo(kcal, 0.05));
      });
    }

    test('a tiny change splits like the curve at that point', () {
      final split = splitWeightChange(fatKg: 20, leanKg: 50, changeKg: -0.001)!;
      expect(split.leanKg / -0.001, closeTo(10.4 / 30.4, 1e-3));
      final none = splitWeightChange(fatKg: 20, leanKg: 50, changeKg: 0)!;
      expect(none.fatKg, closeTo(0, 1e-12));
      expect(none.leanKg, closeTo(0, 1e-12));
    });

    test('says nothing outside of what the split allows', () {
      expect(splitWeightChange(fatKg: 0, leanKg: 50, changeKg: -1), isNull);
      expect(splitWeightChange(fatKg: -3, leanKg: 50, changeKg: -1), isNull);
      expect(splitWeightChange(fatKg: 5, leanKg: 10, changeKg: -60), isNull);
      expect(splitWeightChange(fatKg: double.nan, leanKg: 50, changeKg: 1),
          isNull);
      expect(
          splitWeightChange(fatKg: 200, leanKg: 80, changeKg: 60), isNotNull);
    });
  });

  group('food day', () {
    test('nothing known is nothing, never zero', () {
      final day = foodDays([
        _total(0, MeasurementKind.steps, 5000),
      ], []).single;
      expect(day.energyKcal, isNull);
      expect(day[MeasurementKind.protein], isNull);
      expect(day.isLogged, isFalse);
      expect(day.hasFood, isFalse);
      expect(day.isWithinGoal, isNull);
    });

    test('an energy of zero is a day without entries', () {
      final day = foodDays([
        _total(0, MeasurementKind.energy, 0),
        _total(0, MeasurementKind.water, 0),
      ], [
        _meal(0, 'snack', 'Water', {'energy_kcal': 0}),
      ]).single;
      expect(day.isLogged, isFalse);
      expect(day.totals, isEmpty);
    });

    test('the total of the app counts, not the sum beside it', () {
      final day = foodDays([
        _total(0, MeasurementKind.energy, 1900),
      ], [
        _meal(0, 'lunch', 'Soup', {'energy_kcal': 400, 'protein_g': 12}),
      ]).single;
      expect(day.energyKcal, 1900);
      expect(day[MeasurementKind.protein], 12);
    });

    test('meals make the total only when each has the value', () {
      final day = foodDays([], [
        _meal(0, 'lunch', 'Soup', {'energy_kcal': 400, 'protein_g': 12}),
        _meal(0, 'dinner', 'Curry', {'energy_kcal': 700}),
      ]).single;
      expect(day.energyKcal, 1100);
      expect(day[MeasurementKind.protein], isNull);
      expect(sumOf(day.meals, 'protein_g'), (value: 12.0, without: 1));
      expect(sumOf(day.meals, 'salt_g'), (value: null, without: 2));
    });

    test('two sources are never added together', () {
      final day = foodDays([
        _total(0, MeasurementKind.steps, 8000),
        _total(0, MeasurementKind.steps, 7900, source: 'health_connect'),
        _total(0, MeasurementKind.water, 1500, source: 'health_connect'),
      ], [
        _meal(0, 'lunch', 'Soup', {'energy_kcal': 400}),
        _meal(0, 'lunch', 'Soup', {'energy_kcal': 390},
            source: 'health_connect'),
      ]).single;
      expect(day[MeasurementKind.steps], 8000);
      expect(day[MeasurementKind.water], 1500);
      expect(day.meals, hasLength(1));
      expect(day.energyKcal, 400);
    });

    test('the meals of one source win against the total of a later one', () {
      final totals = [
        _total(0, MeasurementKind.energy, 1750, source: 'health_connect'),
        _total(0, MeasurementKind.protein, 90, source: 'health_connect'),
      ];
      final day = foodDays(totals, [
        _meal(0, 'lunch', 'Soup', {'energy_kcal': 400}),
      ]).single;
      expect(day.energyKcal, 400);
      expect(day[MeasurementKind.protein], 90);
      expect(
          foodDays([
            ...totals,
            _total(0, MeasurementKind.energy, 1900, source: 'manual'),
          ], [
            _meal(0, 'lunch', 'Soup', {'energy_kcal': 400}),
          ]).single.energyKcal,
          1900);
    });

    test('every value takes the first source that has it', () {
      const sources = ['health_connect', 'yazio', 'csv', 'scale', 'manual'];
      for (final kind in MeasurementKind.values.where((it) => !it.isBody)) {
        for (var count = 1; count <= sources.length; count++) {
          final rows = [
            for (final (i, source) in sources.take(count).indexed)
              _total(0, kind, 10.0 + i, source: source),
          ];
          for (final order in [rows, rows.reversed.toList()]) {
            expect(foodDays(order, []).single[kind], 9.0 + count,
                reason: '$kind from ${sources[count - 1]}');
          }
        }
      }
    });

    test('a value typed by hand wins', () {
      final day = foodDays([
        _total(0, MeasurementKind.steps, 8000),
        _total(0, MeasurementKind.steps, 9000, source: 'manual'),
      ], []).single;
      expect(day[MeasurementKind.steps], 9000);
    });

    test('compares with the goal as shown', () {
      FoodDay day(double energy) => FoodDay(date: _date(0), totals: {
            MeasurementKind.energy: energy,
            MeasurementKind.energyGoal: 2000,
          });
      expect(day(2000.4).isWithinGoal, isTrue);
      expect(day(2000.6).isWithinGoal, isFalse);
    });

    test('shares of the macros add up to 100', () {
      expect(macroSharesOf(carbsG: 200, proteinG: 100, fatG: 50),
          (carbs: 48, protein: 24, fat: 28));
      expect(macroSharesOf(carbsG: 200, proteinG: null, fatG: 50), isNull);
      expect(macroSharesOf(carbsG: 0, proteinG: 0, fatG: 0), isNull);
      expect(macroSharesOf(carbsG: 0, proteinG: 0, fatG: 9),
          (carbs: 0, protein: 0, fat: 100));
    });

    test('keeps the local day around the clock change and midnight', () {
      final late = Measurement(
        time: DateTime(2026, 3, 29, 23, 50),
        kind: MeasurementKind.water,
        value: 300,
        unit: 'ml',
      );
      final early = Measurement(
        time: DateTime(2026, 3, 29, 0, 10),
        kind: MeasurementKind.steps,
        value: 40,
        unit: '',
      );
      final day = foodDays([late, early], []).single;
      expect(day.date, Date(year: 2026, month: 3, day: 29));
    });
  });

  group('report', () {
    test('a week with three logged days is an average of three', () {
      final report = _report(totals: [
        for (final (day, kcal) in [(1, 1800.0), (3, 2100.0), (6, 2400.0)])
          _total(day, MeasurementKind.energy, kcal),
        _total(2, MeasurementKind.steps, 9000),
      ], today: 20);
      final week = report.weeks.single;
      expect(week.monday, _date(1));
      expect(week.averages.loggedDays, 3);
      expect(week.averages[MeasurementKind.energy], 2100);
      expect(week.averages[MeasurementKind.steps], 9000);
      expect(week.averages[MeasurementKind.protein], isNull);
    });

    test('runs up to the goal skip days without an entry or a goal', () {
      ({int longest, int current}) runsOf(
        Map<int, double> energy, {
        Set<int> withoutGoal = const {},
        int today = 30,
      }) =>
          _report(totals: [
            for (final MapEntry(key: day, value: kcal) in energy.entries) ...[
              _total(day, MeasurementKind.energy, kcal),
              if (!withoutGoal.contains(day))
                _total(day, MeasurementKind.energyGoal, 2000),
            ],
          ], today: today)
              .goalRuns;

      expect(runsOf({}), (longest: 0, current: 0));
      expect(
        runsOf({1: 1900, 2: 2000, 4: 1800, 5: 2100, 6: 1500, 9: 1700}),
        (longest: 3, current: 2),
      );
      expect(runsOf({1: 1900, 2: 2500}), (longest: 1, current: 0));
      expect(
        runsOf({1: 1900, 2: 9000, 3: 1900}, withoutGoal: {2}),
        (longest: 2, current: 2),
      );
      expect(
        runsOf({1: 1900, 2: 1900, 3: 2500}, today: 3),
        (longest: 2, current: 2),
      );
    });

    test('today and planned days are in no average', () {
      final report = _report(totals: [
        _total(8, MeasurementKind.energy, 2000),
        _total(9, MeasurementKind.energy, 300),
        _total(9, MeasurementKind.energyGoal, 2000),
        _total(10, MeasurementKind.energy, 900),
      ], meals: [
        _meal(8, 'lunch', 'Soup', {'energy_kcal': 2000}),
        _meal(9, 'breakfast', 'Oats', {'energy_kcal': 300}),
        _meal(10, 'dinner', 'Curry', {'energy_kcal': 900}),
      ], today: 9);
      expect(report.averages[MeasurementKind.energy], 2000);
      expect(report.goalDays, isNull);
      expect(report.weeks.last.averages.loggedDays, 1);
      expect(report.mealShares.single.daytime, Daytime.lunch);
      expect(report.topFoods.single.name, 'Soup');
      expect(report.latestDay!.date, _date(9));
      expect(report.byDate[_date(10)]!.energyKcal, 900);
    });

    test('the same input gives the known numbers', () {
      final totals = <Measurement>[];
      final meals = <Meal>[];
      final body = <Measurement>[];
      for (var i = 0; i < 120; i++) {
        final isLogged = i % 9 != 4;
        if (i.isEven) {
          body.add(_weight(i, 75 - i * 0.05 + ((i * 7 % 11) - 5) * 0.06));
        }
        if (i % 5 != 0) totals.add(_total(i, MeasurementKind.energyGoal, 2000));
        if (i % 4 != 3) {
          totals.add(_total(i, MeasurementKind.steps, 4000 + i * 911 % 7000));
        }
        if (!isLogged) continue;
        totals.addAll([
          _total(i, MeasurementKind.energy, 1700 + i * 7 % 4 * 150),
          _total(i, MeasurementKind.carbs, 180 + i * 17 % 90),
          _total(i, MeasurementKind.protein, 60 + i * 31 % 50),
          _total(i, MeasurementKind.fat, 50 + i * 13 % 40),
        ]);
        void add(String daytime, String name, double kcal) =>
            meals.add(_meal(i, daytime, name, {'energy_kcal': kcal}));
        add('breakfast', 'Oats', 300 + i % 7 * 10);
        i.isEven
            ? add('lunch', 'Pasta', 640 + i % 5 * 20)
            : add('lunch', 'Soup', 410 + i % 3 * 35);
        if (i % 3 != 0) add('dinner', 'Curry', 700 + i % 4 * 25);
        if (i % 6 == 1) {
          add('snack', 'Apple', 80);
          add('snack', 'Nuts', 190);
        }
      }
      final report =
          _report(totals: totals, meals: meals, body: body, today: 120);

      List<int?> weekdays(MeasurementKind kind) =>
          [for (final day in report.weekdays) day[kind]?.round()];
      expect(weekdays(MeasurementKind.energy),
          [1905, 1925, 1918, 1913, 1973, 1950, 1918]);
      expect(weekdays(MeasurementKind.protein), [76, 87, 91, 89, 82, 83, 82]);
      expect(weekdays(MeasurementKind.steps),
          [7599, 7479, 7503, 7527, 7225, 7623, 7258]);
      expect([for (final day in report.weekdays) day.loggedDays],
          [11, 12, 11, 12, 11, 12, 11]);

      expect([
        for (final it in report.mealShares)
          (
            it.daytime,
            it.averageKcal.round(),
            it.sharePct.toStringAsFixed(1),
            it.days
          ),
      ], [
        (Daytime.breakfast, 330, '23.8', 80),
        (Daytime.lunch, 563, '40.5', 80),
        (Daytime.dinner, 739, '33.2', 50),
        (Daytime.snack, 270, '2.4', 10),
      ]);

      final averages = report.averages;
      expect(averages.loggedDays, 27);
      expect(averages[MeasurementKind.energy]!.round(), 1933);
      expect(averages[MeasurementKind.energyGoal], 2000);
      expect(
        macroSharesOf(
          carbsG: averages[MeasurementKind.carbs],
          proteinG: averages[MeasurementKind.protein],
          fatG: averages[MeasurementKind.fat],
        ),
        (carbs: 48, protein: 18, fat: 34),
      );
      expect(report.goalDays, (within: 15, days: 21));

      expect([
        for (final food in eatenFoods(report.days))
          (
            food.name,
            food.energyKcal,
            food.meals.length,
            food.sharePct!.toStringAsFixed(1)
          ),
      ], [
        ('Curry', 49450.0, 67, '33.3'),
        ('Pasta', 36000.0, 53, '24.2'),
        ('Oats', 35270.0, 107, '23.7'),
        ('Soup', 24030.0, 54, '16.2'),
        ('Nuts', 2660.0, 14, '1.8'),
        ('Apple', 1120.0, 14, '0.8'),
      ]);

      expect([
        for (final week in report.weeks.take(4))
          (
            week.averages[MeasurementKind.energy]!.toStringAsFixed(2),
            week.averages[MeasurementKind.protein]!.toStringAsFixed(2),
            week.averages[MeasurementKind.steps]!.toStringAsFixed(1),
            week.weightKg!.toStringAsFixed(2),
            week.averages.loggedDays,
          ),
      ], [
        ('1700.00', '60.00', '4000.0', '74.70', 1),
        ('2000.00', '84.00', '7279.6', '74.86', 6),
        ('1900.00', '90.67', '7021.0', '74.48', 6),
        ('1914.29', '82.29', '6762.4', '74.10', 7),
      ]);
    });

    test('calendar tells food, a weigh-in alone and nothing apart', () {
      final report = _report(
        totals: [
          _total(100, MeasurementKind.energy, 1900),
          _total(103, MeasurementKind.steps, 1900),
        ],
        body: [_weight(100, 70), _weight(101, 70), _fat(102, 30)],
        today: 103,
      );
      expect(report.calendar, hasLength(182));
      expect(report.calendar.first.date.weekday, 1);
      expect(report.calendar.last.date.weekday, 7);
      final states = {for (final it in report.calendar) it.date: it.state};
      expect(states[_date(100)], TrackedDay.food);
      expect(states[_date(101)], TrackedDay.weightOnly);
      expect(states[_date(102)], TrackedDay.nothing);
      expect(states[_date(103)], TrackedDay.nothing);
      expect(states[_date(104)], TrackedDay.future);
    });

    test('groups a food by its key and leaves unnamed ones out', () {
      final foods = eatenFoods(foodDays([], [
        _meal(0, 'lunch', 'Oats', {'energy_kcal': 200}, food: 'a'),
        _meal(1, 'lunch', 'Rolled oats', {'energy_kcal': 100}, food: 'a'),
        _meal(1, 'dinner', 'Oats', {}, food: 'b'),
        Meal(
          day: _text(1),
          daytime: 'snack',
          nutrients: const {'energy_kcal': 100},
          source: 'yazio',
          key: 'x',
        ),
      ]));
      expect([for (final food in foods) (food.name, food.sharePct)],
          [('Rolled oats', 75.0), ('Oats', null)]);
      expect(searchFoods(foods, ' ROLLED  oa '), hasLength(1));
      expect(searchFoods(foods, ''), hasLength(2));
      expect(searchFoods(foods, 'milk'), isEmpty);
    });

    test('keeps the report until something changes or the day ends', () {
      final totals = [_total(0, MeasurementKind.energy, 1900)];
      final body = buildBodyReport([]);
      final now = _at(0, 23);
      FoodReport at(DateTime time) => withClock(
          Clock.fixed(time), () => cachedFoodReport(totals, const [], body));
      expect(at(now), same(at(now)));
      expect(at(now).averages.loggedDays, 0);
      expect(at(_at(1, 1)).averages.loggedDays, 1);
    });
  });

  group('energy', () {
    FoodReport steady({
      double perDay = -0.05,
      double kcal = 1800,
      bool Function(int day)? isLogged,
      bool Function(int day)? isWeighed,
      bool hasFat = true,
      int days = 56,
    }) =>
        _report(
          totals: [
            for (var i = 0; i < days; i++)
              if (isLogged?.call(i) ?? true)
                _total(i, MeasurementKind.energy, kcal),
          ],
          body: [
            for (var i = 0; i < days; i++)
              if (isWeighed?.call(i) ?? true) ...[
                _weight(i, 80 + perDay * i),
                if (hasFat) _fat(i, 30),
              ],
          ],
          today: days,
        );

    test('a steady diary gives back what the formulas say', () {
      final energy = steady().energy!;
      expect(energy.end, _date(55));
      expect(energy.start, _date(28));
      expect(energy.loggedDays, 28);
      expect(energy.intakeKcal, 1800);
      expect(energy.changeKg, closeTo(-1.4, 1e-9));
      final fat = (80 - 28 * 0.05) * 0.3;
      final split = splitWeightChange(
          fatKg: fat, leanKg: fat / 0.3 * 0.7, changeKg: -1.4)!;
      final kcal = (39500 * split.fatKg + 7600 * split.leanKg) / 4.184 / 28;
      expect(energy.balance!.kcalPerDay, closeTo(kcal, 1e-6));
      expect(energy.balance!.kcalPerDay, inInclusiveRange(-360, -330));
      expect(energy.balance!.expenditureKcal, closeTo(1800 - kcal, 1e-6));
    });

    test('a steady weight means intake equals expenditure', () {
      final balance = steady(perDay: 0).energy!.balance!;
      expect(balance.kcalPerDay, closeTo(0, 1e-6));
      expect(balance.expenditureKcal, closeTo(1800, 1e-6));
    });

    test('a rising weight lowers it below the intake', () {
      expect(steady(perDay: 0.05).energy!.balance!.expenditureKcal,
          lessThan(1800));
    });

    test('says what is missing instead of a number', () {
      expect(steady(hasFat: false).energy!.gaps, {EnergyGap.bodyFat});
      expect(steady(isLogged: (i) => i.isOdd).energy!.gaps, {EnergyGap.food});
      expect(
          steady(isWeighed: (i) => i > 40).energy!.gaps, {EnergyGap.weighIns});
      expect(
          steady(days: 5).energy!.gaps, {EnergyGap.food, EnergyGap.weighIns});
      expect(steady(perDay: 0.4).energy!.gaps, {EnergyGap.contradiction});
      for (final report in [
        steady(hasFat: false),
        steady(perDay: 0.4),
        steady(days: 5),
      ]) {
        expect(report.energy!.balance, isNull);
      }
      expect(_report(today: 3).energy, isNull);
    });

    test('weeks end on whole Sundays', () {
      final report = steady();
      expect(report.energyWeeks.every((it) => it.end.weekday == 7), isTrue);
      expect(report.energyWeeks.last.end.isBefore(_date(56)), isTrue);
      expect(report.energyWeeks.first.balance, isNull);
      expect(report.energyWeeks.last.balance, isNotNull);
    });
  });

  test('500 random diaries agree with a plain count', () {
    final random = Random(11);
    double? maybe(double chance, int from, int range) =>
        random.nextDouble() < chance
            ? (from + random.nextInt(range)).toDouble()
            : null;
    const names = ['Oats', 'Soup', 'Curry', 'Apple', 'Tea'];
    const daytimes = ['breakfast', 'lunch', 'dinner', 'snack', ''];

    for (var round = 0; round < 500; round++) {
      final length = 1 + random.nextInt(130);
      final today = length - random.nextInt(3);
      final energy = <int, double>{};
      final goal = <int, double>{};
      final weight = <int, double>{};
      final fat = <int, double>{};
      final eaten = <(int, String, String, double?)>[];
      final totals = <Measurement>[];
      final meals = <Meal>[];
      final body = <Measurement>[];
      final chance = random.nextDouble();
      for (var i = 0; i < length; i++) {
        final count = random.nextDouble() < chance ? random.nextInt(4) : 0;
        final ofDay = <double?>[];
        for (var n = 0; n < count; n++) {
          final name = names[random.nextInt(names.length)];
          final daytime = daytimes[random.nextInt(daytimes.length)];
          final kcal = maybe(0.9, 0, 900);
          ofDay.add(kcal);
          eaten.add((i, daytime, name, kcal));
          meals.add(_meal(
              i, daytime, name, {if (kcal != null) 'energy_kcal': kcal},
              hour: n));
          if (random.nextInt(9) == 0) {
            meals.add(_meal(i, daytime, name, {'energy_kcal': 5000},
                source: 'health_connect'));
          }
        }
        if (maybe(chance, 900, 2000) case final kcal?) {
          energy[i] = kcal;
          totals.add(_total(i, MeasurementKind.energy, kcal));
          totals.add(_total(i, MeasurementKind.energy, kcal + 77,
              source: 'health_connect'));
        } else if (count > 0 && !ofDay.contains(null)) {
          final sum = ofDay.fold(0.0, (sum, kcal) => sum + kcal!);
          if (sum > 0) energy[i] = sum;
        }
        if (maybe(0.7, 1500, 900) case final kcal?) {
          goal[i] = kcal;
          totals.add(_total(i, MeasurementKind.energyGoal, kcal));
        }
        if (maybe(0.6, 68, 3) case final kg?) {
          weight[i] = kg;
          body.add(_weight(i, kg));
          if (maybe(0.5, 25, 5) case final pct?) {
            fat[i] = pct;
            body.add(_fat(i, pct));
          }
        }
      }
      totals.shuffle(random);
      meals.shuffle(random);
      final report =
          _report(totals: totals, meals: meals, body: body, today: today);

      final foodDays = {
        for (final day in energy.keys)
          if (day < today) day,
        for (final it in eaten)
          if (it.$1 < today) it.$1,
      };
      final last = foodDays.isEmpty ? -1 : foodDays.reduce(max);
      double? mean(Iterable<double> values) => values.isEmpty
          ? null
          : values.reduce((a, b) => a + b) / values.length;
      Matcher near(double? value) =>
          value == null ? isNull : closeTo(value, 1e-6);

      final month = [
        for (var i = last - 29; i <= last; i++)
          if (energy.containsKey(i)) i,
      ];
      expect(report.averages.loggedDays, month.length);
      expect(report.averages[MeasurementKind.energy],
          near(mean(month.map((i) => energy[i]!))));
      final compared = month.where(goal.containsKey);
      expect(
        report.goalDays,
        compared.isEmpty
            ? isNull
            : (
                within: compared.where((i) => energy[i]! <= goal[i]!).length,
                days: compared.length,
              ),
      );

      final window = eaten.where((it) => it.$1 > last - 90 && it.$1 <= last);
      final allKcal = window.fold(0.0, (sum, it) => sum + (it.$4 ?? 0));
      final shares = {
        for (final it in report.mealShares) it.daytime: it.sharePct,
      };
      for (final daytime in daytimes) {
        final kcal = window
            .where((it) => it.$2 == daytime)
            .fold(0.0, (sum, it) => sum + (it.$4 ?? 0));
        expect(shares[Daytime.parse(daytime)] ?? 0,
            closeTo(allKcal == 0 ? 0 : 100 * kcal / allKcal, 1e-6));
      }
      for (final food in report.topFoods) {
        final same = window.where((it) => it.$3 == food.name);
        expect(food.meals, hasLength(same.length));
        final known = same.map((it) => it.$4).nonNulls;
        expect(food.energyKcal,
            near(known.isEmpty ? null : known.fold(0.0, (a, b) => a! + b)));
      }

      for (var weekday = 1; weekday <= 7; weekday++) {
        final days = [
          for (var i = max(0, last - 89); i <= last; i++)
            if (_at(i).weekday == weekday && energy.containsKey(i)) energy[i]!,
        ];
        expect(report.weekdays[weekday - 1].loggedDays, days.length);
        expect(report.weekdays[weekday - 1][MeasurementKind.energy],
            near(mean(days)));
      }

      for (final week in report.weeks) {
        final days = [
          for (final MapEntry(key: i, :value) in energy.entries)
            if (i < today &&
                !_date(i).isBefore(week.monday) &&
                !_date(i).isAfter(week.sunday))
              value,
        ];
        expect(week.averages.loggedDays, days.length);
        expect(week.averages[MeasurementKind.energy], near(mean(days)));
      }

      final lastLogged = [
        for (final i in energy.keys)
          if (i < today) i,
      ].fold(-1, max);
      if (lastLogged < 0) {
        expect(report.energy, isNull);
        continue;
      }
      final from = lastLogged - 27;
      final logged = [
        for (var i = from; i <= lastLogged; i++)
          if (energy[i] case final kcal?) kcal,
      ];
      final x = [
        for (var i = from; i <= lastLogged; i++)
          if (weight.containsKey(i)) i,
      ];
      final fats = [
        for (final i in x)
          if (fat[i] case final pct?) pct,
      ];
      final hasLine = x.length >= 8 && x.last - x.first >= 21;
      expect(report.energy!.gaps.difference({EnergyGap.contradiction}), {
        if (logged.length < 20) EnergyGap.food,
        if (!hasLine) EnergyGap.weighIns,
        if (fats.isEmpty) EnergyGap.bodyFat,
      });
      if (hasLine) {
        final n = x.length;
        final sx = x.fold(0.0, (a, i) => a + i);
        final sy = x.fold(0.0, (a, i) => a + weight[i]!);
        final sxy = x.fold(0.0, (a, i) => a + i * weight[i]!);
        final sxx = x.fold(0.0, (a, i) => a + i * i);
        final slope = (n * sxy - sx * sy) / (n * sxx - sx * sx);
        expect(report.energy!.changeKg, closeTo(slope * 28, 1e-6));
        if (report.energy!.balance case final balance?) {
          final start = (sy - slope * sx) / n + slope * from;
          final before = start * mean(fats)! / 100;
          var low = 1e-9;
          var high = 1000.0;
          for (var i = 0; i < 200; i++) {
            final mid = (low + high) / 2;
            final change = mid - before + 10.4 * log(mid / before);
            change < slope * 28 ? low = mid : high = mid;
          }
          final fatChange = low - before;
          final kj = 39500 * fatChange + 7600 * (slope * 28 - fatChange);
          expect(balance.kcalPerDay, closeTo(kj / 4.184 / 28, 1e-4));
          expect(balance.expenditureKcal,
              closeTo(mean(logged)! - kj / 4.184 / 28, 1e-4));
        }
      }
    }
  });

  test('10,000 meals are worked out quickly', () {
    final meals = [
      for (var i = 0; i < 10000; i++)
        _meal(i ~/ 5, ['breakfast', 'lunch', 'dinner', 'snack'][i % 4],
            'Food ${i % 300}', {'energy_kcal': 100.0 + i % 400}),
    ];
    final body = buildBodyReport([
      for (var i = 0; i < 2000; i++) ...[_weight(i, 75), _fat(i, 28)],
    ]);
    final watch = Stopwatch()..start();
    buildFoodReport(const [], meals, body, today: _date(2000));
    expect(watch.elapsedMilliseconds, lessThan(5000));
  });
}
