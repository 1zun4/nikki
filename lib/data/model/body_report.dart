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
  final double? muscleKg;
  final double? musclePct;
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
    this.muscleKg,
    this.musclePct,
    this.waterPct,
    this.visceralFat,
    this.boneKg,
    this.tapeCm = const {},
    this.weighInCount = 0,
  });

  double? muscleIn(WeightUnit unit) =>
      muscleKg != null ? unit.fromKg(muscleKg!) : null;

  bool get hasScaleValues =>
      fatPct != null ||
      muscleKg != null ||
      musclePct != null ||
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
  final double? muscleKg;
  final double? musclePct;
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
    this.muscleKg,
    this.musclePct,
    this.waterPct,
    this.visceralFat,
    this.boneKg,
    this.weighInDays = 0,
  });
}

/// @agent gemini-4-neon
class GoalProgress {
  final bool isGaining;
  final double goalKg;
  final double startKg;
  final double currentKg;
  final double remainingKg;
  final double pctDone;
  final double? bmiAtGoal;

  const GoalProgress({
    required this.isGaining,
    required this.goalKg,
    required this.startKg,
    required this.currentKg,
    required this.remainingKg,
    required this.pctDone,
    this.bmiAtGoal,
  });
}

/// @agent gemini-4-neon
class LossPhase {
  final Date start;
  final Date end;
  final int weeks;
  final double lossKg;
  final List<({int week, Date date, double lossKg})> series;

  const LossPhase({
    required this.start,
    required this.end,
    required this.weeks,
    required this.lossKg,
    required this.series,
  });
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
class BodyReport {
  final List<BodyDay> days;
  final List<BodyWeek> weeks;
  final BodyDay? latestWeightDay;
  final BodyDay? latestScaleDay;
  final BodyDay? peakDay;
  final BodyDay? lowestDay;
  final ({
    Date date,
    double trendKg,
    double rawKg,
    double diffRawKg,
    double? delta7dKg,
    double? delta30dKg,
  })? trend;
  final double? changeFromPeakKg;
  final double? pace8wKgPerWeek;
  final double? bmi;
  final double? bmi25Kg;
  final GoalProgress? goalProgress;
  final ({LossPhase current, LossPhase? previous})? phases;
  final List<BodyMilestone> milestones;
  final List<({int year, int weightDays, int scaleDays, int tapeDays})>
      yearlyCoverage;
  final ({
    List<({Date date, Map<MeasurementKind, double> valuesCm})> sessions,
    Map<MeasurementKind, double> deltasCm,
    double? whr,
    Date? whrDate,
    ({Date date, NavyEstimate men, NavyEstimate women})? navy,
  }) tape;

  const BodyReport({
    required this.days,
    required this.weeks,
    this.latestWeightDay,
    this.latestScaleDay,
    this.peakDay,
    this.lowestDay,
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
