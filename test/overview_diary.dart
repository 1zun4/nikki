import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/units.dart';
import 'package:sqflite/sqlite_api.dart';

const _morning = TimeOfDay(hour: 8, minute: 0);
const _semaglutide = Molecule(name: 'Semaglutide', massUnit: 'mg');
const _biotin = Molecule(name: 'Biotin', massUnit: 'mg');

const estradiolId = 11;
const semaglutideId = 12;
const biotinId = 13;

/// @agent claude-opus-5-6
Future<void> fillDiary(
  Database db,
  DateTime now, {
  int days = 120,
  int mealsPerDay = 1,
}) async {
  final today = Date(year: now.year, month: now.month, day: now.day);
  final start = today.subtract(Duration(days: days));
  final batch = db.batch();
  var id = 100;

  MedicationSchedule schedule(
    int id,
    String name,
    Molecule molecule,
    AdministrationRoute route,
    SchedulingStrategy scheduling, {
    Ester? ester,
  }) {
    final schedule = MedicationSchedule(
      id: id,
      name: name,
      dose: Decimal.fromInt(4),
      startDate: start,
      scheduling: scheduling,
      molecule: molecule,
      administrationRoute: route,
      ester: ester,
      dosingBasis: DosingBasis.mass,
    );
    batch.insert('medication_schedules', schedule.toMap());
    return schedule;
  }

  void take(MedicationSchedule schedule, Date day, TimeOfDay? time) =>
      batch.insert(
        'medication_intakes',
        MedicationIntake(
          id: id++,
          takenDose: schedule.dose,
          takenDateTime: DateTime(day.year, day.month, day.day, 8, 5).toUtc(),
          takenTimeZone: 'Europe/Paris',
          scheduledDate: day,
          scheduledTime: time,
          scheduleId: schedule.id,
          molecule: schedule.molecule,
          administrationRoute: schedule.administrationRoute,
          ester: schedule.ester,
          dosingBasis: schedule.dosingBasis,
        ).toMap(),
      );

  final estradiol = schedule(
    estradiolId,
    'Estradiol',
    KnownMolecules.estradiol,
    AdministrationRoute.injection,
    const IntervalDaysSchedule(intervalDays: 7, notificationTimes: []),
    ester: Ester.enanthate,
  );
  final semaglutide = schedule(
    semaglutideId,
    'Semaglutide',
    _semaglutide,
    AdministrationRoute.injection,
    const WashoutSchedule(
      weeksOn: 8,
      weeksOff: 3,
      scheduling: IntervalDaysSchedule(intervalDays: 7, notificationTimes: []),
    ),
  );
  final biotin = schedule(
    biotinId,
    'Biotin',
    _biotin,
    AdministrationRoute.oral,
    const DailySchedule(intakeTimes: [_morning], notify: false),
  );
  for (final (ago, status) in const [
    (20, RegimenStatus.paused),
    (10, RegimenStatus.active),
  ]) {
    batch.insert(
      'nikki_schedule_changes',
      ScheduleChange(
        id: id++,
        before: biotin,
        dateTime: DateTime(now.year, now.month, now.day - ago, 12),
        status: status,
      ).toMap(),
    );
  }

  void measure(Date day, MeasurementKind kind, double value, String unit) =>
      batch.insert(
        'nikki_measurements',
        Measurement(
          id: id++,
          time: DateTime(day.year, day.month, day.day, 7),
          kind: kind,
          value: value,
          unit: unit,
          source: kind == MeasurementKind.weight ? 'scale' : 'yazio',
        ).toMap(),
      );

  for (var index = 0; index <= days; index++) {
    final day = start.add(Duration(days: index));
    final ago = days - index;
    if (index % 7 == 0 && ago != 15) take(estradiol, day, null);
    if (index % 7 == 0 && index ~/ 7 % 11 < 8) take(semaglutide, day, null);
    if ((ago > 20 || ago < 10) && index % 13 != 5) take(biotin, day, _morning);
    if (index % 9 != 4) {
      measure(day, MeasurementKind.weight,
          74 - index * 4 / days + (index * 7 % 5) * 0.12, 'kg');
    }
    measure(day, MeasurementKind.systolic, 112.0 + index * 5 % 11, 'mmHg');
    measure(day, MeasurementKind.diastolic, 71.0 + index * 3 % 8, 'mmHg');
    if (index % 3 != 1) {
      measure(day, MeasurementKind.steps, 6000.0 + index * 977 % 5000, '');
    }
    for (var meal = 0; meal < mealsPerDay; meal++) {
      batch.insert(
        'nikki_meals',
        Meal(
          day: '${day.value}'.substring(0, 10),
          time: DateTime(day.year, day.month, day.day, 12),
          daytime: 'lunch',
          name: 'Lentil soup',
          food: 'Lentil soup',
          amount: 1,
          unit: 'portion',
          nutrients: {
            'energy_kcal': 500.0 + index * 37 % 90,
            'fiber_g': 8.0 + index % 5
          },
          source: 'yazio',
          key: '$index/$meal',
        ).toMap(),
      );
    }
  }

  for (final (name, impact, daysAgo) in const [
    ('nausea', SymptomImpact.noticed, [34, 33, 32]),
    ('headache', SymptomImpact.gotInTheWay, [12, 11]),
    ('headache', null, [3]),
  ]) {
    batch.insert(
      'nikki_symptoms',
      Symptom(
        id: id++,
        name: name,
        impact: impact,
        days: [for (final ago in daysAgo) today.subtract(Duration(days: ago))],
        enteredAt: now,
      ).toMap(),
    );
  }

  for (final (ago, estradiol, ferritin, bound) in const [
    (90, 410, '7', LabBound.below),
    (40, 620, '18', LabBound.exact),
    (6, 540, '31', LabBound.exact),
  ]) {
    final test = BloodTest(
      id: id++,
      dateTime: DateTime(now.year, now.month, now.day - ago, 9, 30).toUtc(),
      timeZone: 'Europe/Paris',
      estradiolLevels:
          UnitValue(Decimal.fromInt(estradiol), EstradiolUnit.pmol_L),
      testosteroneLevels: UnitValue(
        Decimal.fromInt(20),
        TestosteroneUnit.ng_dL,
        comparison: ValueComparison.below,
      ),
    );
    batch.insert('blood_tests', test.toMap());
    batch.insert('nikki_lab_results', {
      ...LabResult(
        id: id++,
        marker: 'ferritin',
        bound: bound,
        value: ferritin,
        unit: 'ng/mL',
      ).toMap(),
      'bloodTestId': test.id,
      'position': 0,
    });
  }
  await batch.commit(noResult: true);
}
