import 'dart:convert';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:mona/data/model/date.dart';

/// @agent claude-opus-5-6
enum HormoneTherapy { none, transWomen, transMen }

/// @agent claude-opus-5-6
typedef BodyChange = ({double fatKg, double leanKg, double weightKg});

/// @agent claude-opus-5-6
enum PlanEnd { atGoal, onDate, never }

/// @agent claude-opus-5-6
class ForecastPlan {
  final double intakeKcal;
  final double activityKcal;
  final Date start;
  final PlanEnd end;
  final Date? endDate;
  final int transitionWeeks;
  final double surplusKcal;
  final HormoneTherapy hormones;

  const ForecastPlan({
    required this.intakeKcal,
    this.activityKcal = 0,
    required this.start,
    this.end = PlanEnd.never,
    this.endDate,
    this.transitionWeeks = 0,
    this.surplusKcal = 0,
    this.hormones = HormoneTherapy.none,
  });

  String toJson() => jsonEncode({
        'intake_kcal': intakeKcal,
        'activity_kcal': activityKcal,
        'start': '$start',
        'end': end.name,
        if (endDate != null) 'end_date': '$endDate',
        'transition_weeks': transitionWeeks,
        'surplus_kcal': surplusKcal,
        'hormones': hormones.name,
      });

  static ForecastPlan? parse(String raw) {
    try {
      final map = jsonDecode(raw);
      if (map
          case {
            'intake_kcal': final num intake,
            'activity_kcal': final num activity,
            'start': final String start,
            'end': final String end,
            'transition_weeks': final int weeks,
            'surplus_kcal': final num surplus,
            'hormones': final String hormones,
          }) {
        final endDate = map['end_date'];
        return ForecastPlan(
          intakeKcal: intake.toDouble(),
          activityKcal: activity.toDouble(),
          start: Date.fromString(start),
          end: PlanEnd.values.byName(end),
          endDate: endDate is String ? Date.fromString(endDate) : null,
          transitionWeeks: weeks,
          surplusKcal: surplus.toDouble(),
          hormones: HormoneTherapy.values.byName(hormones),
        );
      }
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
    return null;
  }
}

/// @agent claude-opus-5-6
enum ForecastGap { height, recentFood, hormoneStart, restingEnergy }

/// @agent claude-opus-5-6
typedef ForecastBasis = ({
  Date start,
  double fatKg,
  double leanKg,
  double otherKg,
  double intakeKcal,
  double expenditureKcal,
  double digestionShare,
  bool hasMacros,
  double activityPerKg,
});

/// @agent claude-opus-5-6
typedef ForecastDay = ({
  double fatKg,
  double leanKg,
  double weightKg,
  double intakeKcal,
});

/// @agent claude-opus-5-6
enum ForecastPhase { present, plan, transition, upkeep }

/// @agent claude-opus-5-6
typedef ForecastStage = ({
  ForecastPhase phase,
  int day,
  double weightKg,
  double fromKcal,
  double toKcal,
});

/// @agent claude-opus-5-6
class ForecastRun {
  final List<ForecastDay> days;
  final List<ForecastStage> stages;
  final int? goalDay;
  final bool endsAtLimit;

  const ForecastRun({
    required this.days,
    required this.stages,
    this.goalDay,
    this.endsAtLimit = false,
  });

  ForecastDay dayAt(int day) => days[math.min(day, days.length - 1)];
}

/// @agent claude-opus-5-6
class ForecastCourse {
  final ForecastRun middle;
  final ForecastRun moreEnergyUsed;
  final ForecastRun lessEnergyUsed;

  const ForecastCourse({
    required this.middle,
    required this.moreEnergyUsed,
    required this.lessEnergyUsed,
  });

  List<ForecastRun> get runs => [middle, moreEnergyUsed, lessEnergyUsed];

  bool get endsAtLimit => runs.any((run) => run.endsAtLimit);

  ({double low, double high}) rangeAt(
      int day, double Function(ForecastDay day) valueOf) {
    final values = [for (final run in runs) valueOf(run.dayAt(day))];
    return (low: values.min, high: values.max);
  }

  ({int? first, int? last}) get goalDays {
    final reached = [...runs.map((run) => run.goalDay).nonNulls];
    return (
      first: reached.minOrNull,
      last: reached.length == runs.length ? reached.max : null,
    );
  }
}

/// @agent claude-opus-5-6
class Forecast {
  static const days = 730 + newestFoodDays;
  static const newestFoodDays = 14;
  static const lowestBmi = 18.5;

  final Set<ForecastGap> gaps;
  final bool isBelowLimit;
  final ForecastBasis? basis;
  final ForecastCourse? present;
  final ForecastCourse? plan;

  const Forecast({
    this.gaps = const {},
    this.isBelowLimit = false,
    this.basis,
    this.present,
    this.plan,
  });

  ForecastCourse? get course => plan ?? present;
}
