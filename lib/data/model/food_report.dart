import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';

/// @agent claude-opus-5-6
enum Daytime {
  breakfast,
  lunch,
  dinner,
  snack,
  other;

  static Daytime parse(String raw) =>
      values.asNameMap()[raw.trim().toLowerCase()] ?? other;
}

/// @agent claude-opus-5-6
typedef NutrientSum = ({double? value, int without});

/// @agent claude-opus-5-6
typedef MacroShares = ({int carbs, int protein, int fat});

/// @agent claude-opus-5-6
class FoodDay {
  final Date date;
  final Map<MeasurementKind, double> totals;
  final List<Meal> meals;

  const FoodDay({
    required this.date,
    this.totals = const {},
    this.meals = const [],
  });

  double? operator [](MeasurementKind kind) => totals[kind];

  double? get energyKcal => this[MeasurementKind.energy];

  double? get goalKcal => this[MeasurementKind.energyGoal];

  bool get isLogged => energyKcal != null;

  bool get hasFood => isLogged || meals.isNotEmpty;

  bool? get isWithinGoal => switch ((energyKcal, goalKcal)) {
        (final energy?, final goal?) => energy.round() <= goal.round(),
        _ => null,
      };
}

/// @agent claude-opus-5-6
class FoodAverages {
  final int loggedDays;
  final Map<MeasurementKind, double> values;
  final Map<MeasurementKind, int> daysWithValue;

  const FoodAverages({
    required this.loggedDays,
    required this.values,
    required this.daysWithValue,
  });

  double? operator [](MeasurementKind kind) => values[kind];
}

/// @agent claude-opus-5-6
class FoodWeek {
  final Date monday;
  final FoodAverages averages;
  final double? weightKg;

  const FoodWeek({
    required this.monday,
    required this.averages,
    this.weightKg,
  });

  Date get sunday => monday.add(const Duration(days: 6));
}

/// @agent claude-opus-5-6
typedef MealShare = ({
  Daytime daytime,
  double averageKcal,
  double sharePct,
  int days,
});

/// @agent claude-opus-5-6
class EatenFood {
  final String key;
  final String name;
  final String? producer;
  final List<Meal> meals;
  final double? energyKcal;
  final double? sharePct;

  const EatenFood({
    required this.key,
    required this.name,
    this.producer,
    required this.meals,
    this.energyKcal,
    this.sharePct,
  });
}

/// @agent claude-opus-5-6
enum TrackedDay { food, weightOnly, nothing, future }

/// @agent claude-opus-5-6
enum EnergyGap { food, weighIns, bodyFat, contradiction }

/// @agent claude-opus-5-6
typedef EnergyBalance = ({
  double fatKg,
  double leanKg,
  double fatChangeKg,
  double leanChangeKg,
  double kcalPerDay,
  double expenditureKcal,
  double restingKcal,
});

/// @agent claude-opus-5-6
class EnergyPeriod {
  static const days = 28;
  static const loggedDaysNeeded = 20;
  static const weighInDaysNeeded = 8;
  static const weighInSpanNeeded = 21;

  final Date end;
  final int loggedDays;
  final int weighInDays;
  final int weighInSpan;
  final double? intakeKcal;
  final double? startKg;
  final double? changeKg;
  final double? fatPct;
  final EnergyBalance? balance;
  final Set<EnergyGap> gaps;

  const EnergyPeriod({
    required this.end,
    required this.loggedDays,
    required this.weighInDays,
    required this.weighInSpan,
    this.intakeKcal,
    this.startKg,
    this.changeKg,
    this.fatPct,
    this.balance,
    this.gaps = const {},
  });

  Date get start => end.subtract(const Duration(days: days - 1));
}

/// @agent claude-opus-5-6
class FoodReport {
  static const averageDays = 30;
  static const patternDays = 90;

  final Date today;
  final List<FoodDay> days;
  final Map<Date, FoodDay> byDate;
  final List<FoodWeek> weeks;
  final List<FoodDay> averageWindow;
  final List<FoodDay> patternWindow;
  final FoodAverages averages;
  final ({int within, int days})? goalDays;
  final ({int longest, int current}) goalRuns;
  final List<MealShare> mealShares;
  final List<FoodAverages> weekdays;
  final List<EatenFood> topFoods;
  final List<({Date date, TrackedDay state})> calendar;
  final EnergyPeriod? energy;
  final List<EnergyPeriod> energyWeeks;

  const FoodReport({
    required this.today,
    required this.days,
    required this.byDate,
    required this.weeks,
    required this.averageWindow,
    required this.patternWindow,
    required this.averages,
    required this.goalDays,
    required this.goalRuns,
    required this.mealShares,
    required this.weekdays,
    required this.topFoods,
    required this.calendar,
    required this.energy,
    required this.energyWeeks,
  });

  bool get hasFood => days.any((day) => day.hasFood);

  FoodDay? get latestDay {
    for (final day in days.reversed) {
      if (day.hasFood && !day.date.isAfter(today)) return day;
    }
    return null;
  }
}
