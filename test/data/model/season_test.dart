import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/night_sky.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/season.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:timezone/data/latest.dart';

import '../../fixtures.dart';

const _left = PresetPlacement(PlacementPreset.leftThigh);
const _right = PresetPlacement(PlacementPreset.rightThigh);
const _belly = CustomPlacement('belly');
const _hip = CustomPlacement('hip');

Date _date(int month, int day, [int year = 2026]) =>
    Date(year: year, month: month, day: day);

Season _summer() => Season.of(_date(6, 1));

MedicationIntake _dose(
  Date date, {
  Molecule molecule = KnownMolecules.estradiol,
  List<Placement> placements = const [],
}) =>
    aMedicationIntake(
      scheduledDate: date,
      takenDateTime: date.toDateTime().toUtc(),
      placements: placements,
    ).copyWith(molecule: molecule);

Seasons _seasons({
  List<MedicationIntake> intakes = const [],
  List<BodyDay> bodyDays = const [],
  List<Symptom> symptoms = const [],
  List<BloodTest> bloodTests = const [],
}) =>
    Seasons(
      sky: NightSky.of(const [], withoutSchedule: intakes),
      intakes: intakes,
      bodyDays: bodyDays,
      symptoms: symptoms,
      bloodTests: bloodTests,
    );

/// @agent claude-opus-5-6
void main() {
  setUpAll(initializeTimeZones);

  T inAugust<T>(T Function() body) =>
      withClock(Clock.fixed(DateTime(2026, 8, 20, 12)), body);

  test('a season is three whole months, winter crosses the year', () {
    expect(Season.of(_date(6, 1)), Season.of(_date(8, 31)));
    expect(_summer().firstDay, _date(6, 1));
    expect(_summer().lastDay, _date(8, 31));
    for (final day in [_date(12, 1), _date(12, 31), _date(1, 15, 2027)]) {
      expect(Season.of(day).firstDay, _date(12, 1));
      expect(Season.of(day).lastDay, _date(2, 28, 2027));
    }
    expect(Season.of(_date(2, 29, 2028)).lastDay, _date(2, 29, 2028));
    expect(_summer().previous.firstDay, _date(3, 1));
    expect(_summer().next.next.firstDay, _date(12, 1));
    expect(_summer().contains(_date(5, 31)), isFalse);
    expect(_summer().contains(_date(6, 1)), isTrue);
    expect(_summer().contains(_date(8, 31)), isTrue);
    expect(_summer().contains(_date(9, 1)), isFalse);
  });

  test('counts doses, compounds and sites of these three months', () {
    const vitamin = Molecule(name: 'vitamin c', massUnit: 'mg');
    final recap = inAugust(() => _seasons(intakes: [
          _dose(_date(8, 31), placements: [_hip]),
          _dose(_date(7, 4), placements: [_right, _belly]),
          _dose(_date(7, 3), placements: [_right]),
          _dose(_date(7, 2), placements: [_left]),
          _dose(_date(7, 1), placements: [_left]),
          _dose(_date(6, 1), placements: [_left]),
          _dose(_date(6, 1), molecule: vitamin),
          _dose(_date(5, 31), placements: [_hip]),
        ]).recapOf(_summer()));

    expect(recap.dosesTaken, 7);
    expect(recap.sites, [(_left, 3), (_right, 2), (_hip, 1)]);
    expect(
      [for (final (it, count) in recap.compounds) (it.name, count)],
      [('estradiol', 6), ('vitamin c', 1)],
    );
  });

  test('a compound written in two ways is counted once', () {
    final recap = inAugust(() => _seasons(intakes: [
          for (final name in ['Estradiol ', 'estradiol'])
            _dose(_date(7, 1), molecule: Molecule(name: name, massUnit: 'mg')),
        ]).recapOf(_summer()));
    expect([for (final (_, count) in recap.compounds) count], [2]);
  });

  test('the longest run also counts the days before these three months', () {
    final recap = inAugust(() => _seasons(intakes: [
          for (var i = 0; i < 5; i++)
            _dose(_date(5, 29).add(Duration(days: i))),
        ]).recapOf(_summer()));
    expect(recap.longestRun, Star(_date(6, 2), 5));
  });

  test('a late dose counts for the season it was due in', () {
    final late = aMedicationIntake(
      scheduledDate: _date(5, 31),
      takenDateTime: DateTime.utc(2026, 6, 1, 10),
    );
    final loose = aMedicationIntake(
      takenDateTime: DateTime.utc(2026, 6, 1, 1),
    );
    final seasons = inAugust(() => _seasons(intakes: [loose, late]));
    expect(seasons.recapOf(_summer()).dosesTaken, 0);
    expect(seasons.recapOf(_summer().previous).dosesTaken, 2);
  });

  test('weight is the first and the last weigh-in, tape days are none', () {
    final seasons = inAugust(() => _seasons(bodyDays: [
          BodyDay(date: _date(5, 31), weightKg: 80),
          BodyDay(date: _date(6, 1)),
          BodyDay(date: _date(6, 3), weightKg: 72.4),
          BodyDay(date: _date(7, 3), weightKg: 75),
          BodyDay(date: _date(8, 19), weightKg: 73.1),
          BodyDay(date: _date(8, 20)),
        ]));
    final recap = seasons.recapOf(_summer());
    expect(recap.firstWeighIn!.weightKg, 72.4);
    expect(recap.lastWeighIn!.weightKg, 73.1);
    expect(recap.isEmpty, isFalse);
  });

  test('symptoms count by entry, also with one day inside', () {
    Symptom symptom(String name, List<Date> days) =>
        Symptom(name: name, days: days, enteredAt: DateTime(2026, 7, 9, 12));
    final seasons = inAugust(() => _seasons(symptoms: [
          symptom('headache', [_date(6, 8)]),
          symptom('nausea', [_date(5, 31), _date(6, 1)]),
          symptom('nausea', []),
          symptom('nausea', [_date(5, 30)]),
        ]));
    List<(String, int)> counted(Season season) => [
          for (final (it, count) in seasons.recapOf(season).symptoms)
            (it.name, count),
        ];
    expect(counted(_summer()), [('nausea', 2), ('headache', 1)]);
    expect(counted(_summer().previous), [('nausea', 2)]);
    expect(seasons.recapOf(_summer()).isEmpty, isFalse);
  });

  test('blood tests stand in their order', () {
    final recap = inAugust(() => _seasons(bloodTests: [
          for (final (month, day) in [(9, 1), (8, 2), (6, 1), (5, 31)])
            aBloodTest(dateTime: DateTime.utc(2026, month, day, 9)),
        ]).recapOf(_summer()));
    expect(
      [for (final it in recap.bloodTests) it.localDate],
      [_date(6, 1), _date(8, 2)],
    );
    expect(recap.isEmpty, isFalse);
  });

  test('three months without an entry are empty', () {
    inAugust(() {
      final seasons = _seasons(intakes: [_dose(_date(1, 5))]);
      expect(seasons.running, _summer());
      expect(seasons.recapOf(_summer()).isEmpty, isTrue);
      expect(seasons.recapOf(Season.of(_date(1, 1))).isEmpty, isFalse);
    });
  });

  test('the first season is the one of the oldest entry of any kind', () {
    inAugust(() {
      expect(_seasons().first, _summer());
      expect(
        _seasons(intakes: [_dose(_date(4, 1))]).first,
        Season.of(_date(3, 1)),
      );
      expect(
        _seasons(bodyDays: [BodyDay(date: _date(1, 3), weightKg: 70)]).first,
        Season.of(_date(1, 1)),
      );
      expect(
        _seasons(symptoms: [
          Symptom(name: 'nausea', days: [_date(9, 9, 2025)]),
        ]).first,
        Season.of(_date(9, 1, 2025)),
      );
      expect(
        _seasons(bloodTests: [
          aBloodTest(dateTime: DateTime.utc(2024, 7, 1, 9)),
        ]).first,
        Season.of(_date(6, 1, 2024)),
      );
    });
  });
}
