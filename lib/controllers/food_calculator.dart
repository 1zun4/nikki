import 'dart:collection';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/controllers/body_formulas.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';

({
  List<Measurement> dayTotals,
  List<Meal> meals,
  BodyReport body,
  FoodReport report,
})? _reportCache;

/// @agent claude-opus-5-6
FoodReport cachedFoodReport(
  List<Measurement> dayTotals,
  List<Meal> meals,
  BodyReport body,
) {
  final now = clock.now();
  final today = Date(year: now.year, month: now.month, day: now.day);
  final cached = _reportCache;
  if (cached != null &&
      identical(cached.dayTotals, dayTotals) &&
      identical(cached.meals, meals) &&
      identical(cached.body, body) &&
      cached.report.today == today) {
    return cached.report;
  }
  final report = buildFoodReport(dayTotals, meals, body, today: today);
  _reportCache =
      (dayTotals: dayTotals, meals: meals, body: body, report: report);
  return report;
}

/// @agent claude-opus-5-6
FoodReport buildFoodReport(
  List<Measurement> dayTotals,
  List<Meal> meals,
  BodyReport body, {
  required Date today,
}) {
  final days = foodDays(dayTotals, meals);
  final byDate = {for (final day in days) day.date: day};
  final bodyByDate = {for (final day in body.days) day.date: day};
  final whole = [...days.where((day) => day.date.isBefore(today))];
  final averageWindow = _lastDays(whole, FoodReport.averageDays);
  final patternWindow = _lastDays(whole, FoodReport.patternDays);
  final lastLogged = whole.lastWhereOrNull((day) => day.isLogged)?.date;
  final weeks = _weeksOf(whole, body.weeks);

  EnergyPeriod periodUntil(Date end) => _energyPeriod(end, byDate, bodyByDate);

  return FoodReport(
    today: today,
    days: days,
    byDate: byDate,
    weeks: weeks,
    averageWindow: averageWindow,
    patternWindow: patternWindow,
    averages: averagesOf(averageWindow),
    goalDays: _goalDays(averageWindow),
    goalRuns: _goalRuns(whole),
    mealShares: mealSharesOf(patternWindow),
    weekdays: [
      for (var weekday = 1; weekday <= 7; weekday++)
        averagesOf(patternWindow.where((day) => day.date.weekday == weekday)),
    ],
    topFoods: eatenFoods(patternWindow),
    calendar: _calendar(byDate, bodyByDate, today),
    energy: lastLogged == null ? null : periodUntil(lastLogged),
    energyWeeks: [
      for (final week in weeks)
        if (week.sunday.isBefore(today)) periodUntil(week.sunday),
    ],
  );
}

/// @agent claude-opus-5-6
List<FoodDay> foodDays(List<Measurement> dayTotals, List<Meal> meals) {
  final totals = <Date, List<Measurement>>{};
  for (final total in dayTotals) {
    (totals[total.calendarDay] ??= []).add(total);
  }
  final eaten = <Date, List<Meal>>{};
  final dates = <String, Date>{};
  for (final meal in meals) {
    (eaten[dates[meal.day] ??= meal.date] ??= []).add(meal);
  }
  return [
    for (final date in {...totals.keys, ...eaten.keys})
      _foodDay(date, totals[date] ?? const [], eaten[date] ?? const []),
  ]..sort((a, b) => a.date.value.compareTo(b.date.value));
}

/// @agent claude-opus-5-6
FoodDay _foodDay(Date date, List<Measurement> rows, List<Meal> eaten) {
  final rank = eaten.map((meal) => rankOfSource(meal.source)).minOrNull;
  final meals = [
    ...eaten.where((meal) => rankOfSource(meal.source) == rank),
  ];
  mergeSort(meals,
      compare: (a, b) =>
          (a.time ?? date.value).compareTo(b.time ?? date.value));

  final totals = <MeasurementKind, double>{};
  final ranks = <MeasurementKind, int>{};
  for (final it in bestSourceOf(rows)) {
    if (it.value > 0 || _macros.contains(it.kind)) {
      totals.putIfAbsent(it.kind, () => it.value);
      ranks[it.kind] = it.sourceRank;
    }
  }
  if (meals.isNotEmpty) {
    for (final (kind, column) in _fromMeals) {
      if (ranks[kind] case final known? when known <= rank!) continue;
      final (:value, :without) = sumOf(meals, column);
      if (value != null && value > 0 && without == 0) totals[kind] = value;
    }
  }
  return FoodDay(date: date, totals: totals, meals: meals);
}

const _macros = {
  MeasurementKind.carbs,
  MeasurementKind.protein,
  MeasurementKind.fat,
};

const _fromMeals = [
  (MeasurementKind.energy, 'energy_kcal'),
  (MeasurementKind.carbs, 'carbs_g'),
  (MeasurementKind.protein, 'protein_g'),
  (MeasurementKind.fat, 'fat_g'),
];

/// @agent claude-opus-5-6
NutrientSum sumOf(Iterable<Meal> meals, String nutrient) {
  double? value;
  var without = 0;
  for (final meal in meals) {
    if (meal.nutrients[nutrient] case final eaten?) {
      value = (value ?? 0) + eaten;
    } else {
      without++;
    }
  }
  return (value: value, without: without);
}

/// @agent claude-opus-5-6
MacroShares? macroSharesOf({double? carbsG, double? proteinG, double? fatG}) {
  if (carbsG == null || proteinG == null || fatG == null) return null;
  final total = carbsG * 4 + proteinG * 4 + fatG * 9;
  if (total <= 0) return null;
  final carbs = (100 * carbsG * 4 / total).round();
  final protein = (100 * proteinG * 4 / total).round();
  return (
    carbs: carbs,
    protein: protein,
    fat: math.max(0, 100 - carbs - protein),
  );
}

/// @agent claude-opus-5-6
MacroShares? sharesOfTotals(double? Function(MeasurementKind kind) valueOf) =>
    macroSharesOf(
      carbsG: valueOf(MeasurementKind.carbs),
      proteinG: valueOf(MeasurementKind.protein),
      fatG: valueOf(MeasurementKind.fat),
    );

/// @agent claude-opus-5-6
FoodAverages averagesOf(Iterable<FoodDay> days) {
  final values = <MeasurementKind, List<double>>{};
  for (final day in days) {
    for (final MapEntry(key: kind, :value) in day.totals.entries) {
      if (day.isLogged || !_ofLoggedDays.contains(kind)) {
        (values[kind] ??= []).add(value);
      }
    }
  }
  return FoodAverages(
    loggedDays: days.where((day) => day.isLogged).length,
    values: values.map((kind, list) => MapEntry(kind, list.average)),
    daysWithValue: values.map((kind, list) => MapEntry(kind, list.length)),
  );
}

const _ofLoggedDays = {..._macros, MeasurementKind.energyGoal};

/// @agent claude-opus-5-6
List<MealShare> mealSharesOf(Iterable<FoodDay> days) {
  final perDay = <Daytime, List<double>>{};
  for (final day in days) {
    final byDaytime = groupBy(day.meals, (meal) => Daytime.parse(meal.daytime));
    for (final MapEntry(key: daytime, value: meals) in byDaytime.entries) {
      if (sumOf(meals, 'energy_kcal').value case final kcal?) {
        (perDay[daytime] ??= []).add(kcal);
      }
    }
  }
  final total = perDay.values.map((list) => list.sum).sum;
  if (total <= 0) return const [];
  return [
    for (final daytime in Daytime.values)
      if (perDay[daytime] case final list?)
        (
          daytime: daytime,
          averageKcal: list.average,
          sharePct: 100 * list.sum / total,
          days: list.length,
        ),
  ];
}

/// @agent claude-opus-5-6
List<EatenFood> eatenFoods(Iterable<FoodDay> days) {
  final byKey = <String, List<Meal>>{};
  var total = 0.0;
  for (final day in days) {
    for (final meal in day.meals) {
      total += meal.energyKcal ?? 0;
      if (meal.name case final name?) {
        (byKey[meal.food ?? name] ??= []).add(meal);
      }
    }
  }
  final foods = [
    for (final MapEntry(:key, value: meals) in byKey.entries)
      _eatenFood(key, meals, total),
  ];
  return foods
    ..sort((a, b) {
      final byEnergy = (b.energyKcal ?? -1).compareTo(a.energyKcal ?? -1);
      return byEnergy != 0 ? byEnergy : a.name.compareTo(b.name);
    });
}

/// @agent claude-opus-5-6
EatenFood _eatenFood(String key, List<Meal> meals, double totalKcal) {
  final energy = sumOf(meals, 'energy_kcal').value;
  return EatenFood(
    key: key,
    name: meals.last.name!,
    producer: meals.last.producer,
    meals: meals,
    energyKcal: energy,
    sharePct:
        energy == null || totalKcal <= 0 ? null : 100 * energy / totalKcal,
  );
}

/// @agent claude-opus-5-6
List<EatenFood> searchFoods(List<EatenFood> foods, String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+'));
  return [
    for (final food in foods)
      if ('${food.name} ${food.producer ?? ''}'.toLowerCase() case final text
          when words.every(text.contains))
        food,
  ];
}

/// @agent claude-opus-5-6
List<FoodDay> _lastDays(List<FoodDay> whole, int count) {
  final end = whole.lastWhereOrNull((day) => day.hasFood)?.date;
  if (end == null) return const [];
  final before = end.subtract(Duration(days: count));
  return [
    for (final day in whole)
      if (day.date.isAfter(before) && !day.date.isAfter(end)) day,
  ];
}

/// @agent claude-opus-5-6
({int within, int days})? _goalDays(List<FoodDay> days) {
  final compared = [...days.map((day) => day.isWithinGoal).nonNulls];
  if (compared.isEmpty) return null;
  return (
    within: compared.where((isWithin) => isWithin).length,
    days: compared.length,
  );
}

/// @agent claude-opus-5-6
({int longest, int current}) _goalRuns(List<FoodDay> days) {
  var longest = 0;
  var current = 0;
  for (final isWithin in days.map((day) => day.isWithinGoal).nonNulls) {
    current = isWithin ? current + 1 : 0;
    longest = math.max(longest, current);
  }
  return (longest: longest, current: current);
}

/// @agent claude-opus-5-6
List<FoodWeek> _weeksOf(List<FoodDay> whole, List<BodyWeek> bodyWeeks) {
  final weights = {for (final week in bodyWeeks) week.monday: week.weightKg};
  final byMonday = groupBy(whole, (day) => _mondayOf(day.date));
  return [
    for (final MapEntry(key: monday, value: days) in byMonday.entries)
      FoodWeek(
        monday: monday,
        averages: averagesOf(days),
        weightKg: weights[monday],
      ),
  ];
}

/// @agent claude-opus-5-6
Date _mondayOf(Date date) => date.subtract(Duration(days: date.weekday - 1));

/// @agent claude-opus-5-6
List<({Date date, TrackedDay state})> _calendar(
    Map<Date, FoodDay> food, Map<Date, BodyDay> body, Date today) {
  final start = _mondayOf(today).subtract(const Duration(days: 7 * 25));
  return [
    for (var i = 0; i < 7 * 26; i++)
      if (start.add(Duration(days: i)) case final date)
        (
          date: date,
          state: date.isAfter(today)
              ? TrackedDay.future
              : food[date]?.hasFood ?? false
                  ? TrackedDay.food
                  : body[date]?.weightKg != null
                      ? TrackedDay.weightOnly
                      : TrackedDay.nothing,
        ),
  ];
}

/// @agent claude-opus-5-6
EnergyPeriod _energyPeriod(
    Date end, Map<Date, FoodDay> food, Map<Date, BodyDay> body) {
  const length = EnergyPeriod.days;
  final start = end.subtract(const Duration(days: length - 1));
  final intakes = <double>[];
  final fatPcts = <double>[];
  final weights = <(int, double)>[];
  for (var i = 0; i < length; i++) {
    final date = start.add(Duration(days: i));
    if (food[date]?.energyKcal case final kcal?) intakes.add(kcal);
    final day = body[date];
    if (day?.weightKg case final kg?) weights.add((i, kg));
    if (day?.fatPct case final pct? when pct > 0 && pct < 100) fatPcts.add(pct);
  }

  final weighInSpan = weights.isEmpty ? 0 : weights.last.$1 - weights.first.$1;
  final hasWeighIns = weights.length >= EnergyPeriod.weighInDaysNeeded &&
      weighInSpan >= EnergyPeriod.weighInSpanNeeded;
  final line = hasWeighIns ? _lineThrough(weights) : null;
  final fatPct = fatPcts.isEmpty ? null : fatPcts.average;
  final intake = intakes.isEmpty ? null : intakes.average;
  final gaps = {
    if (intakes.length < EnergyPeriod.loggedDaysNeeded) EnergyGap.food,
    if (line == null) EnergyGap.weighIns,
    if (fatPct == null) EnergyGap.bodyFat,
  };
  final changeKg = line == null ? null : line.perDay * length;
  EnergyBalance? balance;
  if (gaps.isEmpty) {
    balance = energyBalance(
      intakeKcal: intake!,
      startKg: line!.start,
      changeKg: changeKg!,
      fatPct: fatPct!,
      days: length,
    );
    if (balance == null) gaps.add(EnergyGap.contradiction);
  }
  return EnergyPeriod(
    end: end,
    loggedDays: intakes.length,
    weighInDays: weights.length,
    weighInSpan: weighInSpan,
    intakeKcal: intake,
    startKg: line?.start,
    changeKg: changeKg,
    fatPct: fatPct,
    balance: balance,
    gaps: gaps,
  );
}

/// @agent claude-opus-5-6
EnergyBalance? energyBalance({
  required double intakeKcal,
  required double startKg,
  required double changeKg,
  required double fatPct,
  required int days,
}) {
  final fatKg = startKg * fatPct / 100;
  final leanKg = startKg - fatKg;
  final change =
      splitWeightChange(fatKg: fatKg, leanKg: leanKg, changeKg: changeKg);
  if (change == null) return null;
  final kcalPerDay =
      energyOfTissueKcal(fatKg: change.fatKg, leanKg: change.leanKg) / days;
  final expenditure = intakeKcal - kcalPerDay;
  if (expenditure <= 0) return null;
  return (
    fatKg: fatKg,
    leanKg: leanKg,
    fatChangeKg: change.fatKg,
    leanChangeKg: change.leanKg,
    kcalPerDay: kcalPerDay,
    expenditureKcal: expenditure,
    restingKcal: restingEnergyKcal(leanKg: leanKg, fatKg: fatKg),
  );
}

/// @agent claude-opus-5-6
({double start, double perDay}) _lineThrough(List<(int, double)> points) {
  final meanX = points.map((point) => point.$1).average;
  final meanY = points.map((point) => point.$2).average;
  var up = 0.0;
  var across = 0.0;
  for (final (x, y) in points) {
    up += (x - meanX) * (y - meanY);
    across += (x - meanX) * (x - meanX);
  }
  final perDay = up / across;
  return (start: meanY - perDay * meanX, perDay: perDay);
}
