import 'package:collection/collection.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';

const swallowedAlongsideTag = 'swallowed';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class FactProvider extends ChangeNotifier {
  List<FactTopic> _topics = [];
  bool _isLoading = true;

  FactProvider({List<FactTopic>? topics}) {
    if (topics != null) {
      _topics = topics;
      _isLoading = false;
    } else {
      _init();
    }
  }

  bool get isLoading => _isLoading;
  List<FactTopic> get topics => _topics;

  List<Fact> get allFacts => [for (final topic in _topics) ...topic.facts];

  Fact? factById(String id) => _topics
      .expand((topic) => topic.facts)
      .firstWhereOrNull((fact) => fact.id == id);

  FactTopic? topicForFact(Fact fact) =>
      _topics.firstWhereOrNull((topic) => topic.facts.contains(fact));

  Future<void> _init() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    _topics = [
      for (final asset in manifest.listAssets())
        if (asset.startsWith('assets/facts/') && asset.endsWith('.json'))
          FactTopicMapper.fromJson(await rootBundle.loadString(asset)),
    ];
    _isLoading = false;
    notifyListeners();
  }
}

/// @agent gemini-4-neon
Set<String> scheduleCompoundsOf(
  Molecule molecule,
  Compound? Function(Molecule) compoundFor, {
  AdministrationRoute? route,
}) {
  final compound = compoundFor(molecule);
  final base = compound != null
      ? {...compound.containedCompounds}
      : {molecule.normalizedName};
  if (route == AdministrationRoute.oral) {
    base.add(swallowedAlongsideTag);
  }
  return base;
}

/// @agent gemini-4-neon
List<Fact> factsForSchedule({
  required Iterable<Fact> allFacts,
  required Set<String> scheduleCompounds,
  required Set<String> otherActiveCompounds,
  bool isTablet = false,
  bool countsAsMultivitamin = false,
  String? compoundKey,
}) {
  final singleTargets = isTablet
      ? {
          if (compoundKey != null) compoundKey.trim().toLowerCase(),
          if (countsAsMultivitamin) 'multivitamin',
        }
      : scheduleCompounds;
  final matched = <Fact>[];
  for (final fact in allFacts) {
    if (fact.compounds.isEmpty) continue;
    if (fact.alongside.isEmpty) {
      final isTimingAspect =
          fact.aspect == null || fact.aspect == FactAspect.taking;
      if (isTimingAspect && fact.compounds.any(singleTargets.contains)) {
        matched.add(fact);
      }
      continue;
    }
    final forward = fact.compounds.any(scheduleCompounds.contains) &&
        fact.alongside.any(otherActiveCompounds.contains);
    final reverse = fact.alongside.any(scheduleCompounds.contains) &&
        fact.compounds.any(otherActiveCompounds.contains);
    if (forward || reverse) matched.add(fact);
  }
  return matched;
}

/// @agent gemini-4-neon
bool hasMoreFactsForCompounds({
  required Iterable<Fact> allFacts,
  required Set<String> compounds,
  required Iterable<Fact> shownFacts,
}) {
  final relevant = {
    for (final name in compounds)
      if (name != swallowedAlongsideTag) name,
  };
  if (relevant.isEmpty) return false;
  final shownIds = {for (final fact in shownFacts) fact.id};
  return allFacts.any((fact) =>
      !shownIds.contains(fact.id) &&
      (fact.compounds.any(relevant.contains) ||
          fact.alongside.any(relevant.contains)));
}

/// @agent gemini-4-neon
List<Fact> factsForBloodTest({
  required Iterable<Fact> allFacts,
  required DateTime testLocalDateTime,
  required Iterable<MedicationSchedule> schedules,
  Iterable<MedicationIntake> intakes = const [],
  required Compound? Function(Molecule) compoundFor,
}) {
  final windowStart = testLocalDateTime.subtract(const Duration(days: 7));
  final hasBiotinIntake = intakes.any((intake) {
    if (!intake.isTaken) return false;
    final takenAt = intake.takenLocalDateTime;
    if (takenAt == null) return false;
    if (takenAt.isAfter(testLocalDateTime) || takenAt.isBefore(windowStart)) {
      return false;
    }
    return scheduleCompoundsOf(intake.molecule, compoundFor).contains('biotin');
  });

  final hasBiotinSchedule = !hasBiotinIntake &&
      schedules.any((schedule) {
        if (!scheduleCompoundsOf(schedule.molecule, compoundFor)
            .contains('biotin')) {
          return false;
        }
        return _hasDueTimeInWindow(
          schedule,
          windowStart: windowStart,
          windowEnd: testLocalDateTime,
          intakes: intakes,
        );
      });

  if (!hasBiotinIntake && !hasBiotinSchedule) return const [];
  return [
    for (final fact in allFacts)
      if (fact.aspect == FactAspect.labs && fact.compounds.contains('biotin'))
        fact,
  ];
}

/// @agent gemini-4-neon
bool _hasDueTimeInWindow(
  MedicationSchedule schedule, {
  required DateTime windowStart,
  required DateTime windowEnd,
  required Iterable<MedicationIntake> intakes,
}) {
  final endDate = Date(
    year: windowEnd.year,
    month: windowEnd.month,
    day: windowEnd.day,
  );
  if (schedule.startDate.isAfter(endDate)) return false;
  final startDate = Date(
    year: windowStart.year,
    month: windowStart.month,
    day: windowStart.day,
  );

  bool hasTimeOn(Date date, List<TimeOfDay> times) {
    if (times.isEmpty) {
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = DateTime(date.year, date.month, date.day, 23, 59, 59);
      return !dayEnd.isBefore(windowStart) && !dayStart.isAfter(windowEnd);
    }
    for (final time in times) {
      final moment = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (!moment.isBefore(windowStart) && !moment.isAfter(windowEnd)) {
        return true;
      }
    }
    return false;
  }

  switch (schedule.scheduling) {
    case AsNeededSchedule():
      return false;
    case DailySchedule(:final intakeTimes):
      for (var d = startDate;
          !d.isAfter(endDate);
          d = d.add(const Duration(days: 1))) {
        if (!d.isBefore(schedule.startDate) && hasTimeOn(d, intakeTimes)) {
          return true;
        }
      }
      return false;
    case WeeklySchedule(:final daysOfWeek, :final notificationTimes):
      for (var d = startDate;
          !d.isAfter(endDate);
          d = d.add(const Duration(days: 1))) {
        if (!d.isBefore(schedule.startDate) &&
            daysOfWeek.contains(d.weekday) &&
            hasTimeOn(d, notificationTimes)) {
          return true;
        }
      }
      return false;
    case IntervalDaysSchedule(:final intervalDays, :final notificationTimes):
      for (var d = startDate;
          !d.isAfter(endDate);
          d = d.add(const Duration(days: 1))) {
        if (d.isBefore(schedule.startDate)) continue;
        final diff = d.differenceInDays(schedule.startDate);
        if (diff % intervalDays == 0 && hasTimeOn(d, notificationTimes)) {
          return true;
        }
      }
      return false;
    case DynamicIntervalSchedule(:final intervalDays, :final notificationTimes):
      Date? lastTaken;
      for (final intake in intakes) {
        if (intake.scheduleId != schedule.id || !intake.isTaken) continue;
        final localDate = intake.takenLocalDate;
        if (localDate == null) continue;
        if (lastTaken == null || localDate.isAfter(lastTaken)) {
          lastTaken = localDate;
        }
      }
      var due = lastTaken == null
          ? schedule.startDate
          : lastTaken.add(Duration(days: intervalDays));
      while (!due.isAfter(endDate)) {
        if (!due.isBefore(startDate) && hasTimeOn(due, notificationTimes)) {
          return true;
        }
        due = due.add(Duration(days: intervalDays));
      }
      return false;
    case MonthlySchedule(
        :final dayOfMonth,
        :final intervalMonths,
        :final notificationTimes,
      ):
      for (var d = startDate;
          !d.isAfter(endDate);
          d = d.add(const Duration(days: 1))) {
        if (d.isBefore(schedule.startDate)) continue;
        final monthsDiff = (d.year - schedule.startDate.year) * 12 +
            (d.month - schedule.startDate.month);
        if (monthsDiff < 0 || monthsDiff % intervalMonths != 0) continue;
        final lastDay = DateTime(d.year, d.month + 1, 0).day;
        final targetDay = dayOfMonth > lastDay ? lastDay : dayOfMonth;
        if (d.day == targetDay && hasTimeOn(d, notificationTimes)) {
          return true;
        }
      }
      return false;
  }
}
