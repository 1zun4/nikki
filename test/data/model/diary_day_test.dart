import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/diary_day.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/ui/views/levels/graph_calculator.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../schedule_table.dart';

const _eight = TimeOfDay(hour: 8, minute: 0);

Date _june(int day) => Date(year: 2026, month: 6, day: day);

MedicationIntake _intake(
  int id,
  DateTime taken, {
  int? scheduleId = 1,
  Date? planned,
  Molecule molecule = const Molecule(name: 'vitamin c', massUnit: 'mg'),
  AdministrationRoute route = AdministrationRoute.oral,
  Ester? ester,
  String dose = '100',
}) =>
    MedicationIntake(
      id: id,
      scheduleId: scheduleId,
      scheduledDate: planned,
      scheduledTime: planned == null ? null : _eight,
      takenDateTime: taken.toUtc(),
      takenTimeZone: 'Europe/Paris',
      takenDose: Decimal.parse(dose),
      molecule: molecule,
      ester: ester,
      administrationRoute: route,
      dosingBasis: DosingBasis.mass,
    );

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  tearDown(() => logicalDayStartMinutes = 240);

  final schedule = MedicationSchedule(
    id: 1,
    name: 'Morning C',
    dose: mg('100'),
    scheduling: const DailySchedule(intakeTimes: [_eight]),
    startDate: _june(1),
    molecule: const Molecule(name: 'vitamin c', massUnit: 'mg'),
    administrationRoute: AdministrationRoute.oral,
    dosingBasis: DosingBasis.mass,
  );

  DiaryDay day(
    int date,
    List<MedicationIntake> intakes, {
    List<ScheduleChange> changes = const [],
  }) =>
      DiaryDay(
        _june(date),
        intakes: intakes,
        histories: [
          DoseHistory(
            Regimen(
              schedule,
              changes: changes,
              skippedDoses: [
                SkippedDose(scheduleId: 1, date: _june(3), time: _eight),
              ],
            ),
            intakes.where((it) => it.scheduleId == 1),
          ),
        ],
      );

  void atNoon(void Function() body) =>
      withClock(Clock.fixed(DateTime(2026, 6, 9, 12)), body);

  test('a dose stands on the day it was taken, not the day it was planned for',
      () {
    atNoon(() {
      final late = _intake(1, DateTime(2026, 6, 5, 9), planned: _june(4));
      expect(day(4, [late]).taken, isEmpty);
      expect(day(5, [late]).taken, [late]);
    });
  });

  test('a dose at three in the morning belongs to the day before', () {
    atNoon(() {
      final night = _intake(1, DateTime(2026, 6, 5, 3));
      expect(day(4, [night]).taken, [night]);
      expect(day(5, [night]).taken, isEmpty);

      logicalDayStartMinutes = 0;
      expect(day(5, [night]).taken, [night]);
    });
  });

  test('a dose of a schedule that is gone still counts', () {
    atNoon(() {
      final old = _intake(1, DateTime(2026, 6, 5, 9), scheduleId: null);
      expect(day(5, [old]).taken, [old]);
    });
  });

  test('skipped and missed doses are shown, open and planned ones are not', () {
    atNoon(() {
      expect(day(3, const []).notTaken.single.state, DoseState.skipped);
      expect(day(2, const []).notTaken.single.state, DoseState.missed);
      expect(day(8, const []).isEmpty, isTrue);
      expect(day(9, const []).isEmpty, isTrue);
    });
  });

  test('words written at a change of schedule stand on their day', () {
    ScheduleChange change(int date, String? symptoms) => ScheduleChange(
          before: schedule,
          dateTime: DateTime(2026, 6, date, 9),
          status: RegimenStatus.active,
          symptoms: symptoms,
        );
    atNoon(() {
      final changes = [
        change(4, 'Tired'),
        change(5, null),
        change(5, ' '),
      ];
      final noted = day(4, const [], changes: changes).notedChanges;
      expect(noted.single.$2.symptoms, 'Tired');
      expect(day(5, const [], changes: changes).notedChanges, isEmpty);
    });
  });

  group('the estradiol estimate of a day', () {
    final injection = _intake(
      1,
      DateTime(2026, 6, 3, 8),
      molecule: KnownMolecules.estradiol,
      route: AdministrationRoute.injection,
      ester: Ester.enanthate,
      dose: '5',
    );
    ({double low, double high})? on(int date,
            [EstradiolUnit unit = EstradiolUnit.pg_mL]) =>
        GraphCalculator().rangeOn(_june(date), [injection], unit);

    test('spans the day, from its start to the start of the next', () {
      atNoon(() {
        final range = on(5)!;
        double at(DateTime time) => GraphCalculator()
            .totalConcentrationAtTime(time, [injection], EstradiolUnit.pg_mL);
        final levels = [
          for (var hour = 0; hour <= 24; hour++)
            at(DateTime(2026, 6, 5, 4 + hour)),
        ];
        expect(range.low, closeTo(levels.reduce((a, b) => a < b ? a : b), 1));
        expect(range.high, closeTo(levels.reduce((a, b) => a > b ? a : b), 1));
      });
    });

    test('says nothing before the first dose and about what is to come', () {
      atNoon(() {
        expect(on(2), isNull);
        expect(on(10), isNull);
        expect(GraphCalculator().rangeOn(_june(5), [], EstradiolUnit.pg_mL),
            isNull);
      });
    });

    test('ends now on the day that is still going on', () {
      late double untilNoon;
      withClock(Clock.fixed(DateTime(2026, 6, 3, 14)),
          () => untilNoon = on(3)?.high ?? 0);
      atNoon(() => expect(on(3)!.high, greaterThan(untilNoon)));
    });
  });
}
