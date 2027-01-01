import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';

const swallowedAlongsideTag = 'swallowed';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class FactProvider extends ChangeNotifier {
  List<FactTopic> _topics = [];
  Map<String, Fact> _byId = const {};
  Map<String, List<Fact>> _byName = const {};
  bool _isLoading = true;

  FactProvider({List<FactTopic>? topics}) {
    if (topics != null) {
      _take(topics);
    } else {
      _init();
    }
  }

  bool get isLoading => _isLoading;
  List<FactTopic> get topics => _topics;

  List<Fact> get allFacts => [for (final topic in _topics) ...topic.facts];

  Fact? factById(String id) => _byId[id];

  List<Fact> factsNaming(String compound) => _byName[compound] ?? const [];

  List<Fact> factsOn(Compound compound, {Set<String> parts = const {}}) => {
        for (final name in {
          compound.key,
          ...CompoundCatalogue.partsOf(compound),
          ...parts,
        })
          ...factsNaming(name),
      }.toList();

  FactTopic? topicForFact(Fact fact) =>
      _topics.firstWhereOrNull((topic) => topic.facts.contains(fact));

  Future<void> _init() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    _take([
      for (final asset in manifest.listAssets())
        if (asset.startsWith('assets/facts/') && asset.endsWith('.json'))
          FactTopicMapper.fromJson(_decoded(await rootBundle.load(asset))),
    ]);
    notifyListeners();
  }

  String _decoded(ByteData bytes) => utf8.decode(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));

  void _take(List<FactTopic> topics) {
    _topics = topics;
    _byId = {for (final fact in allFacts) fact.id: fact};
    _byName = {};
    for (final fact in allFacts) {
      for (final name in {...fact.compounds, ...fact.alongside}) {
        _byName.putIfAbsent(name, () => []).add(fact);
      }
    }
    _isLoading = false;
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
/// @agent claude-opus-5-6
List<Fact> factsForSchedule({
  required Iterable<Fact> allFacts,
  required Set<String> scheduleCompounds,
  required Set<String> otherActiveCompounds,
  bool isTablet = false,
  bool countsAsMultivitamin = false,
  String? compoundKey,
  AdministrationRoute? route,
  bool isIntravenous = false,
}) {
  final singleTargets = isTablet
      ? {
          if (compoundKey != null) compoundKey.trim().toLowerCase(),
          if (countsAsMultivitamin) 'multivitamin',
        }
      : scheduleCompounds;
  final routeName = route?.nameInFacts(isIntravenous: isIntravenous);
  final matched = <Fact>[];
  for (final fact in allFacts) {
    if (fact.compounds.isEmpty || !fact.holdsFor(routeName)) continue;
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
/// @agent claude-opus-5-6
List<Fact> factsForBloodTest({
  required Iterable<Fact> allFacts,
  required DateTime testLocalDateTime,
  required Iterable<MedicationSchedule> schedules,
  Iterable<MedicationIntake> intakes = const [],
  required Compound? Function(Molecule) compoundFor,
  Regimen Function(MedicationSchedule) regimenOf = Regimen.new,
  Set<String> markers = const {},
}) {
  bool isTaken(String compound, {required int withinDays}) {
    final windowStart = testLocalDateTime.subtract(Duration(days: withinDays));
    bool holds(Molecule molecule) =>
        scheduleCompoundsOf(molecule, compoundFor).contains(compound);

    return intakes.any((intake) {
          if (!intake.isTaken) return false;
          final takenAt = intake.takenLocalDateTime;
          if (takenAt == null) return false;
          if (takenAt.isAfter(testLocalDateTime) ||
              takenAt.isBefore(windowStart)) {
            return false;
          }
          return holds(intake.molecule);
        }) ||
        schedules.any((schedule) =>
            holds(schedule.molecule) &&
            _hasDueTimeInWindow(
              regimenOf(schedule),
              windowStart: windowStart,
              windowEnd: testLocalDateTime,
              intakes: intakes,
            ));
  }

  final hasBiotin = isTaken('biotin', withinDays: 7);
  return [
    for (final fact in allFacts)
      if (fact.aspect == FactAspect.labs)
        if (hasBiotin && fact.compounds.contains('biotin') ||
            fact.markers.any(markers.contains) &&
                fact.compounds.any((it) => isTaken(it, withinDays: 30)))
          fact,
  ];
}

/// @agent claude-opus-5-6
bool _hasDueTimeInWindow(
  Regimen regimen, {
  required DateTime windowStart,
  required DateTime windowEnd,
  required Iterable<MedicationIntake> intakes,
}) {
  final schedule = regimen.schedule;
  final firstDay = windowStart.toDate;
  final lastDay = windowEnd.toDate;
  final due = switch (schedule.scheduling) {
    DynamicIntervalSchedule(:final intakeDate) => [
        for (final time in _reminderTimes(schedule.scheduling))
          (
            intakeDate(
              schedule.startDate,
              maxBy(
                [
                  for (final intake in intakes)
                    if (intake.scheduleId == schedule.id && intake.isTaken)
                      if (intake.takenLocalDateTime case final takenAt?)
                        if (!takenAt.isAfter(windowEnd)) takenAt,
                ],
                (takenAt) => takenAt,
              )?.toDate,
            ),
            time,
          ),
      ].where((it) => regimen.isPlannedOn(it.$1)),
    _ => [
        for (final (date, due) in regimen.dosesBetween(
            firstDay, lastDay.add(const Duration(days: 1))))
          for (final time in due.time != null
              ? [due.time]
              : _reminderTimes(regimen.ruleOn(date).scheduling))
            (date, time),
      ],
  };
  return due.any((it) {
    final (date, time) = it;
    if (time == null) return !date.isBefore(firstDay) && !date.isAfter(lastDay);
    final dateTime = date.toDateTimeAt(time);
    return !dateTime.isBefore(windowStart) && !dateTime.isAfter(windowEnd);
  });
}

/// @agent claude-opus-5-6
List<TimeOfDay?> _reminderTimes(SchedulingStrategy scheduling) =>
    switch (scheduling) {
      WeeklySchedule(:final notificationTimes) ||
      IntervalDaysSchedule(:final notificationTimes) ||
      MonthlySchedule(:final notificationTimes) ||
      DynamicIntervalSchedule(:final notificationTimes)
          when notificationTimes.isNotEmpty =>
        notificationTimes,
      _ => const [null],
    };
