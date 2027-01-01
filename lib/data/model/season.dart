import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/night_sky.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/symptom.dart';

/// @agent claude-opus-5-6
@immutable
class Season {
  final Date firstDay;

  const Season._(this.firstDay);

  Season.of(Date date)
      : firstDay = Date(year: date.year, month: date.month ~/ 3 * 3);

  Season get previous => Season._(firstDay.addMonths(-3));

  Season get next => Season._(firstDay.addMonths(3));

  Date get lastDay => next.firstDay.subtract(const Duration(days: 1));

  bool contains(Date date) =>
      !date.isBefore(firstDay) && !date.isAfter(lastDay);

  @override
  bool operator ==(Object other) =>
      other is Season && other.firstDay == firstDay;

  @override
  int get hashCode => firstDay.hashCode;
}

/// @agent claude-opus-5-6
class Recap {
  final int dosesTaken;
  final Star? longestRun;
  final List<(Placement, int)> sites;
  final List<(Molecule, int)> compounds;
  final BodyDay? firstWeighIn;
  final BodyDay? lastWeighIn;
  final List<(Symptom, int)> symptoms;
  final List<BloodTest> bloodTests;

  const Recap._({
    required this.dosesTaken,
    required this.longestRun,
    required this.sites,
    required this.compounds,
    required this.firstWeighIn,
    required this.lastWeighIn,
    required this.symptoms,
    required this.bloodTests,
  });

  bool get isEmpty =>
      dosesTaken == 0 &&
      longestRun == null &&
      firstWeighIn == null &&
      symptoms.isEmpty &&
      bloodTests.isEmpty;
}

/// @agent claude-opus-5-6
class Seasons {
  final NightSky sky;
  final List<MedicationIntake> intakes;
  final List<BodyDay> weighIns;
  final List<Symptom> symptoms;
  final List<BloodTest> bloodTests;

  Seasons({
    required this.sky,
    required this.intakes,
    required Iterable<BodyDay> bodyDays,
    required this.symptoms,
    required this.bloodTests,
  }) : weighIns = [
          for (final day in bodyDays)
            if (day.weightKg != null) day,
        ];

  Season get running => Season.of(Date.today());

  late final Season first = Season.of([
    Date.today(),
    for (final intake in intakes) intake.day,
    for (final day in weighIns) day.date,
    for (final symptom in symptoms) ..._daysOf(symptom),
    for (final test in bloodTests) test.localDate,
  ].reduce((a, b) => b.isBefore(a) ? b : a));

  Recap recapOf(Season season) {
    final taken = intakes.where((it) => season.contains(it.day)).toList();
    final weighed =
        weighIns.where((it) => season.contains(it.date)).sortedBy(_dateOf);
    return Recap._(
      dosesTaken: taken.length,
      longestRun: maxBy(
        sky.stars.where((it) => season.contains(it.date)),
        (it) => it.run,
      ),
      sites: _counted(taken.expand((it) => it.placements), (it) => it)
          .take(3)
          .toList(),
      compounds:
          _counted(taken.map((it) => it.molecule), (it) => it.normalizedName),
      firstWeighIn: weighed.firstOrNull,
      lastWeighIn: weighed.lastOrNull,
      symptoms: _counted(
        symptoms.where((it) => _daysOf(it).any(season.contains)),
        (it) => it.name,
      ),
      bloodTests: bloodTests
          .where((it) => season.contains(it.localDate))
          .sortedBy((it) => it.dateTime),
    );
  }

  static DateTime _dateOf(BodyDay day) => day.date.value;

  static List<Date> _daysOf(Symptom symptom) =>
      symptom.days.isEmpty ? [symptom.lastDay] : symptom.days;

  static List<(T, int)> _counted<T>(
    Iterable<T> items,
    Object Function(T item) keyOf,
  ) {
    final counts = [
      for (final same in items.groupListsBy(keyOf).values)
        (same.first, same.length),
    ];
    mergeSort(counts, compare: (a, b) => b.$2.compareTo(a.$2));
    return counts;
  }
}
