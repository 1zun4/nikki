import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/mona_diary.dart';
import 'package:mona/services/people_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../diary.dart';
import '../fixtures.dart';
import '../schedule_table.dart' show mg;
import '../update_diary.dart';

const _tables = [
  'medication_intakes',
  'medication_schedules',
  'supply_items',
  'blood_tests',
];

const _morning = TimeOfDay(hour: 8, minute: 0);
const _daily = DailySchedule(intakeTimes: [_morning]);

typedef _Rows = Map<String, Map<Object?, Map<String, Object?>>>;

/// @agent claude-opus-5-6
_Rows _byId(Map<String, List<Map<String, Object?>>> tables) => {
      for (final table in _tables)
        table: {for (final row in tables[table]!) row['id']: row},
    };

/// @agent claude-opus-5-6
Future<_Rows> _readByNikki(String json) async {
  final incoming = (await const MonaBackup()
      .read(Uint8List.fromList(utf8.encode(json)), dayStart: 240))!;
  expect(incoming.unknownParts, isEmpty);
  expect(incoming.appVersion, monaVersion);
  Object? plain(Object? value) => switch (value) {
        RowLink(:final key) => int.parse(key),
        final List<RowLink> links =>
          jsonEncode([for (final link in links) int.parse(link.key)]),
        _ => value,
      };
  return {
    for (final table in _tables)
      table: {
        for (final row in incoming.rows)
          if (row.table == table)
            row.id: {
              'id': row.id,
              for (final MapEntry(key: column, :value) in row.values.entries)
                column: plain(value),
            },
      },
  };
}

/// @agent claude-opus-5-6
Future<_Rows> _restoredLikeMona(String json) async {
  final backup = jsonDecode(json) as Map<String, dynamic>;
  expect(backup.keys, ['metadata', 'data']);
  final metadata = backup['metadata'] as Map<String, dynamic>;
  expect(metadata.keys, ['app_version', 'database_version', 'export_date']);
  final db = await openDatabase(
    inMemoryDatabasePath,
    version: metadata['database_version'] as int,
    singleInstance: false,
    onCreate: (db, version) async {
      for (final statement in historicalSchemaFor(version)) {
        await db.execute(statement);
      }
    },
    onOpen: (db) => db.execute('PRAGMA foreign_keys = ON'),
  );
  addTearDown(db.close);
  await db.transaction((txn) async {
    await txn.execute('PRAGMA defer_foreign_keys = ON');
    for (final MapEntry(key: table, value: rows)
        in (backup['data'] as Map<String, dynamic>).entries) {
      for (final row in rows as List) {
        await txn.insert(table, Map<String, Object?>.from(row as Map));
      }
    }
  });
  return _byId({for (final table in _tables) table: await db.query(table)});
}

/// @agent claude-opus-5-6
void main() {
  late Database db;

  setUp(() async {
    db = await AppDatabase.getInstance().database;
  });

  Future<MonaDiary> diaryOf([int person = yourself]) =>
      MonaDiary.of(db, person: person);

  Future<void> addSchedule(
    int id, {
    SchedulingStrategy scheduling = _daily,
    AdministrationRoute route = AdministrationRoute.oral,
    String dose = '1',
  }) =>
      db.insert(
        'medication_schedules',
        aMedicationSchedule(
          id: id,
          name: 'Schedule $id',
          scheduling: scheduling,
          administrationRoute: route,
          dose: mg(dose),
        ).toMap(),
      );

  Future<void> addDose(
    int id, {
    int? schedule,
    int? supply,
    AdministrationRoute route = AdministrationRoute.oral,
    String dose = '1',
    InjectionType? type,
    String? wasted,
    Molecule? molecule,
  }) =>
      db.insert('medication_intakes', {
        ...aMedicationIntake(
          id: id,
          dose: mg(dose),
          medicationSupplyItemId: supply,
          administrationRoute: route,
          injectionType: type,
          wastedAmount: wasted == null ? null : mg(wasted),
        ).copyWith(molecule: molecule ?? KnownMolecules.estradiol).toMap(),
        'scheduleId': schedule,
      });

  Future<void> addSupply(
    int id, {
    AdministrationRoute route = AdministrationRoute.injection,
    PenKind? pen,
    String total = '10',
    Molecule molecule = KnownMolecules.estradiol,
  }) async {
    await db.insert(
      'supply_items',
      aMedicationSupplyItem(
        id: id,
        name: 'Supply $id',
        totalDose: mg(total),
        usedDose: Decimal.zero,
        administrationRoute: route,
        molecule: molecule,
      ).toMap(),
    );
    await db.insert(
        'nikki_vials',
        Vial(id: id, supplyItemId: id, stage: VialStage.inUse, pen: pen)
            .toMap());
  }

  Map<Unreadable, List<Object?>> leftOut(MonaDiary diary) => {
        for (final MapEntry(key: reason, value: rows)
            in diary.unreadable.entries)
          reason: [for (final row in rows) row['id']],
      };

  List<Object?> ids(MonaDiary diary, String table) =>
      [for (final row in diary.tables[table]!) row['id']];

  test('the whole test diary comes back as it went in', () async {
    await insertUpdateDiary(db);
    final before = await db.dump();
    final owners = {
      for (final row in before['nikki_owners']!)
        (row['tableName'], row['rowId']),
    };

    final diary = await diaryOf();
    final json = diary.json(DateTime(2026, 12, 31, 12));

    final left = {
      for (final rows in diary.unreadable.values)
        for (final row in rows) row['id'],
    };
    final expected = {
      for (final table in _tables)
        table: {
          for (final row in before[table]!)
            if (!owners.contains((table, row['id'])) &&
                !left.contains(row['id']))
              row['id']: row,
        },
    };
    final restored = await _restoredLikeMona(json);
    final read = await _readByNikki(json);
    for (final table in _tables) {
      expect(expected[table], isNotEmpty);
      expect(restored[table]!.keys.toSet(), expected[table]!.keys.toSet());
      expect(read[table]!.keys.toSet(), expected[table]!.keys.toSet());
      for (final MapEntry(key: id, value: row) in expected[table]!.entries) {
        expect(restored[table]![id], row);
        final readRow = read[table]![id]!;
        expect(row.keys, containsAll(readRow.keys));
        expect({for (final column in row.keys) column: readRow[column]}, row);
      }
    }
    expect(leftOut(diary), {
      Unreadable.scheduleRhythm: [930001],
      Unreadable.doseIntravenous: [990001],
      Unreadable.supplyRoute: [990002, 990003],
      Unreadable.supplyMeasure: [990001],
    });
    expect(diary.endlessInMona, ['Progesterone']);
    expect(json.toLowerCase(), isNot(contains('nikki')));
    expect(await db.dump(), before);
  });

  test('names every part of the test diary that stays', () async {
    await insertUpdateDiary(db);
    expect((await diaryOf()).staying, {
      NikkisPart.scheduleChanges: 3,
      NikkisPart.scheduleNotes: 1,
      NikkisPart.scheduleColors: 1,
      NikkisPart.scheduleDetails: 5,
      NikkisPart.skippedDoses: 3,
      NikkisPart.doseDetails: 2,
      NikkisPart.siteGroups: 2,
      NikkisPart.vials: 2,
      NikkisPart.pens: 1,
      NikkisPart.sprays: 1,
      NikkisPart.packs: 1,
      NikkisPart.powders: 2,
      NikkisPart.liquids: 2,
      NikkisPart.batches: 1,
      NikkisPart.stockCorrections: 2,
      NikkisPart.supplyNotes: 3,
      NikkisPart.labValues: 5,
      NikkisPart.symptoms: 2,
      NikkisPart.symptomChecks: 2,
      NikkisPart.photos: 2,
      NikkisPart.files: 5,
      NikkisPart.bodyValues: 12,
      NikkisPart.meals: 2,
      NikkisPart.compounds: 5,
      NikkisPart.halfLives: 3,
    });
  });

  test('every table of Nikki is counted or known to hold nothing of a person',
      () async {
    final tables = (await db.dump()).keys.toSet();
    expect(tables.difference(_tables.toSet()), {
      'nikki_schedule_changes',
      'nikki_schedule_states',
      'nikki_skipped_doses',
      'nikki_intake_details',
      'nikki_intake_supplies',
      'nikki_site_groups',
      'nikki_vials',
      'nikki_mixing_liquids',
      'nikki_batches',
      'nikki_supply_adjustments',
      'nikki_lab_results',
      'nikki_symptoms',
      'nikki_symptom_checks',
      'nikki_photos',
      'nikki_files',
      'nikki_measurements',
      'nikki_meals',
      'nikki_compounds',
      'nikki_people',
      'nikki_owners',
      'nikki_settings',
      'nikki_imported_rows',
      'nikki_foods',
      'nikki_vial_liquids',
    });
  });

  test('an empty diary becomes an empty backup', () async {
    final diary = await diaryOf();
    expect(diary.isEmpty, isTrue);
    expect(diary.staying, isEmpty);
    expect(diary.unreadable, isEmpty);
    final data = (jsonDecode(diary.json(DateTime(2026))) as Map)['data'] as Map;
    expect(data, {for (final table in _tables) table: isEmpty});
    final restored = await _restoredLikeMona(diary.json(DateTime(2026)));
    expect(restored.values, everyElement(isEmpty));
  });

  test('a single blood test is enough for a file', () async {
    await db.insert('blood_tests',
        aBloodTest(id: 1, dateTime: DateTime.utc(2026, 1, 2)).toMap());
    final diary = await diaryOf();
    expect(diary.isEmpty, isFalse);
    expect(ids(diary, 'blood_tests'), [1]);
  });

  group('schedules', () {
    final timed = [TimedDose(time: _morning, dose: mg('2'))];
    final rhythms = <String, (SchedulingStrategy, bool)>{
      'daily': (_daily, true),
      'interval': (const IntervalDaysSchedule(intervalDays: 3), true),
      'after the last': (const DynamicIntervalSchedule(intervalDays: 3), true),
      'weekly': (const WeeklySchedule(daysOfWeek: [1, 4]), true),
      'monthly': (const MonthlySchedule(dayOfMonth: 3), true),
      'as needed': (const AsNeededSchedule(), true),
      'cycle': (CycleSchedule(daysOn: 5, daysOff: 2, doses: timed), false),
      'blocks': (
        BlocksSchedule(blocks: [
          WeekdayBlock(daysOfWeek: const [1], doses: timed),
        ]),
        false
      ),
      'steps': (
        TitrationSchedule(steps: [
          TitrationStep(startWeek: 1, dose: mg('1'), scheduling: _daily),
        ]),
        false
      ),
      'breaks': (
        const WashoutSchedule(weeksOn: 8, weeksOff: 4, scheduling: _daily),
        false
      ),
    };
    for (final MapEntry(key: name, value: (rhythm, isMonas))
        in rhythms.entries) {
      test('$name ${isMonas ? 'comes along' : 'stays'}', () async {
        await addSchedule(1, scheduling: rhythm);
        final diary = await diaryOf();
        expect(ids(diary, 'medication_schedules'), isMonas ? [1] : isEmpty);
        expect(
            leftOut(diary),
            isMonas
                ? isEmpty
                : {
                    Unreadable.scheduleRhythm: [1]
                  });
      });
    }

    test('by every route Mona has, and no other', () async {
      for (final route in AdministrationRoute.values) {
        await addSchedule(route.index + 1, route: route);
      }
      final diary = await diaryOf();
      expect(ids(diary, 'medication_schedules'), [
        for (var id = 1; id <= 9; id++) id,
      ]);
      expect(leftOut(diary), {
        Unreadable.scheduleRoute: [
          AdministrationRoute.intranasal.index + 1,
          AdministrationRoute.other.index + 1,
        ],
      });
    });

    test('without an amount stay', () async {
      await addSchedule(1, dose: '0');
      await addSchedule(2);
      await addSchedule(3);
      await db.insert('nikki_schedule_states',
          const ScheduleState(scheduleId: 2, reminderOnly: true).toMap());
      await db.insert(
          'nikki_schedule_states',
          const ScheduleState(scheduleId: 3, color: ScheduleColor.teal)
              .toMap());
      final diary = await diaryOf();
      expect(ids(diary, 'medication_schedules'), [3]);
      expect(leftOut(diary), {
        Unreadable.scheduleAmount: [1, 2],
      });
    });

    test('that are paused, ended or have an end are named', () async {
      var change = 0;
      Future<void> changeTo(int id, List<RegimenStatus> statuses) async {
        for (final status in statuses.reversed.indexed) {
          final row = (await db.query('medication_schedules',
                  where: 'id = ?', whereArgs: [id]))
              .single;
          await db.insert(
            'nikki_schedule_changes',
            ScheduleChange(
              id: ++change,
              before: MedicationScheduleMapper.fromMap(row),
              dateTime: DateTime.utc(2026, 1, 30 - status.$1),
              status: status.$2,
            ).toMap(),
          );
        }
      }

      for (var id = 1; id <= 5; id++) {
        await addSchedule(id);
      }
      await addSchedule(6, route: AdministrationRoute.other);
      await changeTo(1, [RegimenStatus.active, RegimenStatus.paused]);
      await changeTo(2, [RegimenStatus.paused, RegimenStatus.active]);
      await changeTo(3, [RegimenStatus.ended]);
      await changeTo(6, [RegimenStatus.ended]);
      await db.insert(
          'nikki_schedule_states',
          ScheduleState(
            scheduleId: 4,
            endDate: Date(year: 2030, month: 1, day: 1),
          ).toMap());
      final diary = await diaryOf();
      expect(ids(diary, 'medication_schedules'), [1, 2, 3, 4, 5]);
      expect(diary.endlessInMona, ['Schedule 1', 'Schedule 3', 'Schedule 4']);
      expect(diary.staying, {
        NikkisPart.scheduleChanges: 6,
        NikkisPart.scheduleDetails: 1,
      });
    });

    for (final (name, state) in [
      (
        'a meal',
        const ScheduleState(scheduleId: 1, mealTiming: MealTiming.withMeal)
      ),
      ('a draw', const ScheduleState(scheduleId: 1, draw: '10 units')),
      ('a group', const ScheduleState(scheduleId: 1, siteGroup: 7)),
      (
        'a kind of injection',
        const ScheduleState(
            scheduleId: 1, injectionType: InjectionType.intravenous)
      ),
    ]) {
      test('with $name lose it', () async {
        await db.insert(
            'nikki_site_groups', {'id': 7, 'name': 'Legs', 'sites': '[]'});
        await addSchedule(1);
        await db.insert('nikki_schedule_states', state.toMap());
        final diary = await diaryOf();
        expect(ids(diary, 'medication_schedules'), [1]);
        expect(diary.staying, {
          NikkisPart.scheduleDetails: 1,
          NikkisPart.siteGroups: 1,
        });
      });
    }
  });

  group('doses', () {
    test('by a route or a kind of injection Mona lacks stay', () async {
      for (final route in AdministrationRoute.values) {
        await addDose(route.index + 1, route: route);
      }
      const injection = AdministrationRoute.injection;
      for (final type in InjectionType.values) {
        await addDose(type.index + 101, route: injection, type: type);
      }
      final diary = await diaryOf();
      expect(ids(diary, 'medication_intakes'), [
        for (var id = 1; id <= 9; id++) id,
        101,
        102,
      ]);
      expect(leftOut(diary), {
        Unreadable.doseRoute: [10, 11],
        Unreadable.doseIntravenous: [103],
      });
    });

    test('without an amount stay', () async {
      await addDose(1, dose: '0');
      await addDose(2, dose: '0.001');
      final diary = await diaryOf();
      expect(ids(diary, 'medication_intakes'), [2]);
      expect(leftOut(diary), {
        Unreadable.doseAmount: [1],
      });
    });

    test('in any unit come along as they are', () async {
      for (final (index, unit) in ['mg', 'IU', 'pieces', 'drops'].indexed) {
        await addDose(
          index + 1,
          molecule: Molecule(name: 'example', massUnit: unit),
        );
      }
      final diary = await diaryOf();
      expect(ids(diary, 'medication_intakes'), [1, 2, 3, 4]);
      expect([
        for (final row in diary.tables['medication_intakes']!)
          (jsonDecode(row['molecule'] as String) as Map)['massUnit'],
      ], [
        'mg',
        'IU',
        'pieces',
        'drops'
      ]);
      expect(diary.unreadable, isEmpty);
    });

    test('with waste that is not in mL stay', () async {
      const injection = AdministrationRoute.injection;
      await addSupply(1, pen: PenKind.clicks);
      await addSupply(2, pen: PenKind.volume);
      await addSupply(3);
      await addDose(1, supply: 1, route: injection, wasted: '2');
      await addDose(2, supply: 2, route: injection, wasted: '0.1');
      await addDose(3, supply: 3, route: injection, wasted: '0.1');
      await addDose(4, supply: 1, route: injection);
      await addDose(5, supply: 1, route: injection, wasted: '0');
      await addDose(6, route: injection, wasted: '2');
      await addDose(7, route: injection, wasted: '0.1');
      await db.insert(
          'nikki_intake_supplies',
          IntakeSupply(
            id: 6,
            intakeId: 6,
            supplyItemId: null,
            amount: mg('1'),
            measure: Measure.doses,
          ).toMap());
      final diary = await diaryOf();
      expect(ids(diary, 'medication_intakes'), [2, 3, 4, 5, 7]);
      expect(leftOut(diary), {
        Unreadable.supplyMeasure: [1],
        Unreadable.doseWaste: [1, 6],
      });
      expect(diary.dosesWithoutSupply, 2);
    });

    test('lose only the link to what stays', () async {
      await addSchedule(1);
      await addSchedule(2, route: AdministrationRoute.other);
      await addSupply(3);
      await addSupply(4, pen: PenKind.doses);
      await addDose(1, schedule: 1, supply: 3);
      await addDose(2, schedule: 2, supply: 3);
      await addDose(3, schedule: 1, supply: 4);
      await addDose(4, schedule: 2, supply: 4);
      await addDose(5);
      final diary = await diaryOf();
      expect([
        for (final row in diary.tables['medication_intakes']!)
          (row['id'], row['scheduleId'], row['medicationSupplyItemId']),
      ], [
        (1, 1, 3),
        (2, null, 3),
        (3, 1, null),
        (4, null, null),
        (5, null, null),
      ]);
      expect(diary.dosesWithoutSchedule, 2);
      expect(diary.dosesWithoutSupply, 2);
      final before =
          (await db.query('medication_intakes', where: 'id = 4')).single;
      expect(
        (await _restoredLikeMona(
            diary.json(DateTime(2026))))['medication_intakes']![4],
        {...before, 'scheduleId': null, 'medicationSupplyItemId': null},
      );
    });

    test('from more than one vial are counted once', () async {
      await addSupply(1);
      await addSupply(2);
      await addSupply(3);
      await addDose(1, supply: 1);
      await addDose(2, supply: 1);
      for (final (id, intake, supply) in [
        (1, 1, 1),
        (21, 1, 2),
        (22, 1, 3),
        (2, 2, 1),
      ]) {
        await db.insert(
            'nikki_intake_supplies',
            IntakeSupply(
              id: id,
              intakeId: intake,
              supplyItemId: supply,
              amount: mg('1'),
            ).toMap());
      }
      expect((await diaryOf()).staying, {
        NikkisPart.vials: 3,
        NikkisPart.furtherVials: 1,
      });
    });
  });

  group('supplies', () {
    test('that Mona would count in another measure stay', () async {
      const injection = AdministrationRoute.injection;
      const oral = AdministrationRoute.oral;
      for (final (id, route, pen) in [
        (1, injection, null),
        (2, injection, PenKind.volume),
        (3, injection, PenKind.doses),
        (4, injection, PenKind.clicks),
        (5, oral, null),
        (6, oral, PenKind.volume),
        (7, AdministrationRoute.transdermalSpray, null),
        (8, AdministrationRoute.intranasal, null),
        (9, AdministrationRoute.other, null),
        (10, AdministrationRoute.patch, null),
      ]) {
        await addSupply(id, route: route, pen: pen);
      }
      final diary = await diaryOf();
      expect(ids(diary, 'supply_items'), [1, 2, 5, 7, 10]);
      expect(leftOut(diary), {
        Unreadable.supplyMeasure: [3, 4, 6],
        Unreadable.supplyRoute: [8, 9],
      });
      expect(diary.staying, {
        NikkisPart.vials: 1,
        NikkisPart.pens: 4,
        NikkisPart.sprays: 2,
        NikkisPart.packs: 3,
      });
    });

    test('without an amount stay', () async {
      await addSupply(1, total: '0');
      await addSupply(2);
      await db.insert(
          'supply_items', aConsumableSupplyItem(id: 3, amount: 0).toMap());
      final diary = await diaryOf();
      expect(ids(diary, 'supply_items'), [2, 3]);
      expect(leftOut(diary), {
        Unreadable.supplyAmount: [1],
      });
    });

    test('that are only a powder are no supply of Mona', () async {
      await db.insert('nikki_vials',
          const Vial(id: 5, stage: VialStage.powder, note: 'Cold').toMap());
      final diary = await diaryOf();
      expect(diary.isEmpty, isTrue);
      expect(diary.staying, {
        NikkisPart.powders: 1,
        NikkisPart.supplyNotes: 1,
      });
    });
  });

  test('only the person is in the file', () async {
    await addSchedule(1);
    await addSchedule(2);
    await addDose(1, schedule: 1);
    await addDose(2, schedule: 2);
    await addSupply(5);
    await addSupply(6);
    await addSupply(7);
    await db.insert('nikki_schedule_states',
        const ScheduleState(scheduleId: 1, note: 'Yours').toMap());
    await db.insert('nikki_measurements', {
      'id': 1,
      'time': '2026-01-01T08:00:00.000Z',
      'kind': 'weight',
      'value': 70.0,
      'unit': 'kg',
      'source': 'manual',
    });
    final alex =
        await PeopleStore(db).add('Alex', schedules: {2}, supplies: {6});
    final sam = await PeopleStore(db).add('Sam', supplies: {7});

    final yours = await diaryOf();
    expect(ids(yours, 'medication_schedules'), [1]);
    expect(ids(yours, 'medication_intakes'), [1]);
    expect(ids(yours, 'supply_items'), [5]);
    expect(yours.staying, {
      NikkisPart.scheduleNotes: 1,
      NikkisPart.vials: 1,
      NikkisPart.bodyValues: 1,
    });
    final theirs = await diaryOf(alex);
    expect(ids(theirs, 'medication_schedules'), [2]);
    expect(ids(theirs, 'medication_intakes'), [2]);
    expect(ids(theirs, 'supply_items'), [5, 6]);
    expect(theirs.staying, {NikkisPart.vials: 2});
    expect(theirs.json(DateTime(2026)), isNot(contains('Alex')));
    expect(ids(await diaryOf(sam), 'supply_items'), [5, 7]);
  });

  group('the file', () {
    setUp(() => PackageInfo.setMockInitialValues(
        appName: 'Nikki',
        packageName: 'net.ccbluex.nikki',
        version: '0.9.0',
        buildNumber: '900',
        buildSignature: ''));

    test('looks like one of Mona', () async {
      SharedPreferences.setMockInitialValues({});
      await addSchedule(1);
      final backups = BackupService(await PreferencesService.init());
      final diary = await diaryOf();
      final now = DateTime(2026, 12, 31, 9, 5, 7, 123);
      final file =
          await withClock(Clock.fixed(now), () => backups.writeForMona(diary));
      expect(basename(file.path), 'mona_backup_2026-12-31T09-05-07.json');
      final content = jsonDecode(file.readAsStringSync()) as Map;
      expect(content['metadata'], {
        'app_version': '1.28.0',
        'database_version': 27,
        'export_date': '2026-12-31T09:05:07.123',
      });
      expect((content['data'] as Map).keys, _tables);
      expect(() => BackupService.restorable(file.readAsBytesSync()),
          throwsFormatException);
      expect(
          (await _readByNikki(file.readAsStringSync()))['medication_schedules']!
              .keys,
          [1]);
    });

    test('carries the version of Mona that Nikki is built on', () {
      final version = RegExp(r'^version: ([\d.]+)', multiLine: true)
          .firstMatch(File('pubspec.yaml').readAsStringSync())![1];
      expect(monaVersion, version);
    });
  });
}
