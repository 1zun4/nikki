import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/levels/graph_calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../diary.dart';
import '../../fixtures.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  const sam = 7;
  final left = aPlacement();
  final belly = aCustomPlacement();
  late Database db;
  late PreferencesService preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    await db.insert('nikki_people', {'id': sam, 'name': 'Sam'});
  });

  test('everybody sees their own rows, and supplies are shared', () async {
    await db.scheduleRepository.insert(aMedicationSchedule(id: 1));
    await db.intakeRepository.insert(aMedicationIntake(id: 2, scheduleId: 1));
    await db.supplyRepository.insert(aMedicationSupplyItem(id: 3));
    await db.bloodTestRepository
        .insert(aBloodTest(id: 4, dateTime: DateTime.utc(2026)));

    preferences = preferences.select(sam);
    await db.scheduleRepository.insert(aMedicationSchedule(id: 11));
    await db.intakeRepository.insert(aMedicationIntake(id: 12, scheduleId: 11));
    await db.supplyRepository.insert(aMedicationSupplyItem(id: 13));
    await db.bloodTestRepository
        .insert(aBloodTest(id: 14, dateTime: DateTime.utc(2026)));

    Future<List<Set<int>>> visible() async {
      final (
        :schedules,
        :intakes,
        :supplies,
        :bloodTests,
        measurements: _,
        meals: _
      ) = await db.providers(preferences);
      return [
        {for (final it in schedules.schedules) it.id},
        {for (final it in intakes.intakes) it.id},
        {for (final it in supplies.items) it.id},
        {for (final it in bloodTests.bloodTestsSortedDesc) it.id},
      ];
    }

    expect(await visible(), [
      {11},
      {12},
      {3, 13},
      {14},
    ]);
    preferences = preferences.select(yourself);
    expect(await visible(), [
      {1},
      {2},
      {3, 13},
      {4},
    ]);
  });

  test('a supply can belong to one person', () async {
    await db.supplyRepository.insert(aMedicationSupplyItem(id: 3));
    await db.insert('nikki_owners',
        {'id': 1, 'tableName': 'supply_items', 'rowId': 3, 'person': yourself});

    expect(await db.supplyRepository.getAll(), hasLength(1));
    preferences = preferences.select(sam);
    expect(await db.supplyRepository.getAll(), isEmpty);
  });

  test('the next site and the curve follow the person', () async {
    await preferences.setPlacementsList([left, belly]);
    await db.intakeRepository.insert(anInjection(
        id: 2, takenDateTime: DateTime.utc(2026, 1, 5), placements: [left]));
    preferences = preferences.select(sam);
    await preferences.setPlacementsList([left, belly]);
    await db.intakeRepository.insert(anInjection(
        id: 12,
        takenDateTime: DateTime.utc(2026, 1, 5),
        dose: Decimal.fromInt(8),
        ester: Ester.valerate,
        placements: [belly]));

    Future<(Object?, double)> nextSiteAndLevel() async {
      final (
        :intakes,
        :supplies,
        schedules: _,
        bloodTests: _,
        measurements: _,
        meals: _
      ) = await db.providers(preferences);
      return (
        MedicationIntakeManager(intakes, supplies, preferences)
            .suggestNextPlacement(scheduleId: 1),
        GraphCalculator().totalConcentrationAtTime(
            DateTime.utc(2026, 1, 7), intakes.intakes, EstradiolUnit.pg_mL),
      );
    }

    final (samsSite, samsLevel) = await nextSiteAndLevel();
    preferences = preferences.select(yourself);
    final (site, level) = await nextSiteAndLevel();

    expect([site, samsSite], [belly, left]);
    expect(level, greaterThan(0));
    expect(samsLevel, closeTo(level * 4, 0.001));
  });

  test('a deleted row takes its owner along', () async {
    preferences = preferences.select(sam);
    await db.scheduleRepository.insert(aMedicationSchedule(id: 11));
    await db.scheduleRepository.insert(aMedicationSchedule(id: 12));

    await db.scheduleRepository.delete(11);

    expect(await db.query('nikki_owners', columns: ['rowId']), [
      {'rowId': 12},
    ]);
  });

  test('a person with rows cannot disappear', () async {
    preferences = preferences.select(sam);
    await db.scheduleRepository.insert(aMedicationSchedule(id: 11));

    expect(db.delete('nikki_people', where: 'id = ?', whereArgs: [sam]),
        throwsA(isA<DatabaseException>()));
  });

  test('replacing another person row as yourself clears the old owner',
      () async {
    preferences = preferences.select(sam);
    await db.scheduleRepository.insert(aMedicationSchedule(id: 500));

    preferences = preferences.select(yourself);
    await db.scheduleRepository
        .insert(aMedicationSchedule(id: 500, name: 'Mine'));

    expect(await db.scheduleRepository.getAll(), hasLength(1));
    expect(
      await db.query('nikki_owners',
          where: 'tableName = ? AND rowId = ?',
          whereArgs: ['medication_schedules', 500]),
      isEmpty,
    );
  });

  test('measurements and body settings follow the person and enforce owners',
      () async {
    preferences = preferences.select(yourself);
    await db.measurementRepository.insert(Measurement(
      id: 601,
      time: DateTime(2026, 6, 1, 8),
      kind: MeasurementKind.weight,
      value: 75.0,
      unit: 'kg',
    ));
    await preferences.setHeightCm(170.0);
    await preferences.setWeightUnit(WeightUnit.kg);

    preferences = preferences.select(sam);
    await db.measurementRepository.insert(Measurement(
      id: 602,
      time: DateTime(2026, 6, 1, 8),
      kind: MeasurementKind.weight,
      value: 62.0,
      unit: 'kg',
    ));
    await preferences.setHeightCm(160.0);
    await preferences.setWeightUnit(WeightUnit.lb);

    final samList = (await db.providers(preferences)).measurements.measurements;
    expect(samList.map((m) => m.id), [602]);
    expect(preferences.heightCm, 160.0);
    expect(preferences.weightUnit, WeightUnit.lb);

    await expectLater(
      db.delete('nikki_people', where: 'id = ?', whereArgs: [sam]),
      throwsA(isA<DatabaseException>()),
    );

    await db.measurementRepository.delete(602);
    expect(
      await db.query('nikki_owners',
          where: 'tableName = ? AND rowId = ?',
          whereArgs: ['nikki_measurements', 602]),
      isEmpty,
    );

    preferences = preferences.select(yourself);
    final selfList =
        (await db.providers(preferences)).measurements.measurements;
    expect(selfList.map((m) => m.id), [601]);
    expect(preferences.heightCm, 170.0);
    expect(preferences.weightUnit, WeightUnit.kg);
  });
}
