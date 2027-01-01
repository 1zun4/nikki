import 'dart:io';

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/services/compound_store.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/people_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';
import '../../fixtures.dart';
import '../import/mona_backups.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  tzdata.initializeTimeZones();

  Future<Database> emptyDatabase([int version = currentDatabaseVersion]) async {
    final db = await openDatabase(inMemoryDatabasePath, singleInstance: false);
    addTearDown(db.close);
    for (final statement in historicalSchemaFor(version)) {
      await db.execute(statement);
    }
    return db;
  }

  Future<List<Object?>> steps(Database db) async =>
      [for (final row in await db.query('nikki_schema')) row['name']];

  test('every step is applied once', () async {
    final db = await emptyDatabase();

    await applyNikkiSteps(db);
    await applyNikkiSteps(db);

    expect(await steps(db), unorderedEquals(nikkiSteps.keys));
    expect(await db.query('nikki_people'), [
      {'id': 0, 'name': ''},
    ]);
  });

  test('a step that comes later finds the tables of the others', () async {
    final db = await emptyDatabase();
    await applyNikkiSteps(db, only: ['people', 'settings']);
    await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});

    await applyNikkiSteps(db);

    expect(await steps(db), unorderedEquals(nikkiSteps.keys));
    expect(await db.query('nikki_people'), hasLength(2));
  });

  test('a step that fails leaves nothing behind', () async {
    final db = await emptyDatabase();
    await db.execute('CREATE TABLE nikki_imported_rows(id INTEGER)');

    await expectLater(applyNikkiSteps(db), throwsA(isA<DatabaseException>()));

    expect(await diaryTables(db), isNot(contains('nikki_people')));
  });

  test('the diary opens with all tables and foreign keys on', () async {
    final db = await AppDatabase.getInstance().database;

    expect(
      await diaryTables(db),
      containsAll([
        'nikki_people',
        'nikki_owners',
        'nikki_settings',
        'nikki_imported_rows',
        'nikki_supply_adjustments',
        'nikki_measurements',
        'nikki_compounds',
        'nikki_schedule_states',
        'nikki_schedule_changes',
        'nikki_skipped_doses',
        'nikki_intake_details',
        'nikki_vials',
        'nikki_mixing_liquids',
        'nikki_vial_liquids',
        'nikki_intake_supplies',
        'nikki_batches',
        'nikki_files',
        'nikki_symptom_checks',
        'nikki_symptoms',
        'nikki_lab_results',
        'nikki_photos',
      ]),
    );
    expect(await db.rawQuery('PRAGMA foreign_keys'), [
      {'foreign_keys': 1},
    ]);
  });

  test("Mona's upgrades keep what is in Nikki's tables", () async {
    for (var version = 21; version < currentDatabaseVersion; version++) {
      final db = await emptyDatabase(version);
      final backup = monaBackup(version);
      for (final table in [
        'supply_items',
        'medication_schedules',
        'medication_intakes'
      ]) {
        for (final row in rowsOf(backup, table)) {
          await db.insert(table, row);
        }
      }
      await applyNikkiSteps(db);
      await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      await db.insert('nikki_owners', {
        'id': 1,
        'tableName': 'medication_intakes',
        'rowId': pill,
        'person': 7
      });
      await db.insert('nikki_settings',
          {'id': 2, 'person': 7, 'key': 'height', 'value': '170'});
      await db.insert('nikki_imported_rows', {
        'id': 3,
        'source': 'mona',
        'person': 0,
        'tableName': 'supply_items',
        'key': '$vial',
        'rowId': vial,
        'contentHash': '',
      });
      await db.insert('nikki_supply_adjustments', {
        'id': 4,
        'supplyItemId': vial,
        'change': '-36',
        'reason': 'import',
        'dateTime': '2026-01-20T18:30:00.000Z',
      });
      await db.insert('nikki_measurements', {
        'id': 5,
        'time': '2026-01-20T08:00:00.000',
        'kind': 'weight',
        'value': 74.5,
        'unit': 'kg',
        'source': 'manual',
        'key': null,
      });
      await db.insert('nikki_compounds', {
        'id': 5,
        'name': 'CustomMed',
        'normalizedName': 'custommed',
        'moleculeName': 'CustomMed',
        'synonyms': '["CM"]',
        'unit': 'mg',
        'displayUnit': 'mg',
        'parts': '[]',
        'halfLifeHours': null,
        'notes': null,
        'rateUnit': null,
      });
      await db.insert('nikki_schedule_states', {
        'id': pills,
        'mealTiming': 'withMeal',
      });
      await db.insert('nikki_schedule_changes', {
        'id': 6,
        'scheduleId': pills,
        'dateTime': '2026-01-20T18:30:00.000Z',
        'date': '2026-01-20T00:00:00.000Z',
        'status': 'paused',
        'startDate': '2026-01-01T00:00:00.000Z',
        'dose': '2',
        'scheduling': '{"type":"asNeeded"}',
      });
      await db.insert('nikki_skipped_doses', {
        'id': 7,
        'scheduleId': pills,
        'date': '2026-01-19T00:00:00.000Z',
        'state': 'skipped',
      });
      await db
          .insert('nikki_intake_details', {'id': pill, 'extraDoseCounts': 1});
      await db.insert('nikki_vials', {
        'id': vial,
        'supplyItemId': vial,
        'stage': 'inUse',
        'parts': '[]',
        'startStrength': '40',
      });
      await db.insert('nikki_mixing_liquids', {'id': 8, 'volume': '30'});
      await db.insert('nikki_batches', {'id': 10, 'name': 'March order'});
      await db.update('nikki_vials', {'batchId': 10});
      await db.insert('nikki_files', {
        'id': 11,
        'supplyItemId': vial,
        'name': 'certificate.pdf',
        'type': 'pdf',
        'addedOn': '2026-01-21T00:00:00.000Z',
      });
      await db.insert('nikki_vial_liquids', {
        'id': 9,
        'vialId': vial,
        'bottleId': 8,
        'volume': '0.4',
        'time': '2026-01-21T18:30:00.000Z',
      });
      await db.insert('nikki_symptom_checks', {
        'id': 8,
        'firstDay': '2026-01-13T00:00:00.000Z',
        'lastDay': '2026-01-20T00:00:00.000Z',
        'feltFine': 0,
        'answeredAt': '2026-01-20T18:30:00.000Z',
      });
      await db.insert('nikki_symptoms', {
        'id': 9,
        'name': 'nausea',
        'days': '["2026-01-19T00:00:00.000Z"]',
        'checkId': 8,
        'enteredAt': '2026-01-20T18:30:00.000Z',
      });
      await db.insert('nikki_photos', {
        'id': 12,
        'pose': 'front',
        'takenOn': '2026-01-21T00:00:00.000Z',
        'enteredAt': '2026-01-21T18:30:00.000Z',
      });
      await db.insert('nikki_files', {
        'id': 13,
        'photoId': 12,
        'name': '',
        'type': 'jpg',
        'addedOn': '2026-01-21T00:00:00.000Z',
        'hash': 'ab',
      });
      Future<Map<String, Object?>> own() async => (await db.dump())
        ..removeWhere((table, _) => !table.startsWith('nikki_'));
      final before = await own();

      await AppDatabase.getInstance()
          .applyAppUpgrades(db, version, currentDatabaseVersion);
      await applyNikkiSteps(db);
      await db.execute('PRAGMA foreign_keys = ON');

      expect(await own(), before, reason: 'from $version');
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect((await db.intakes())[firstDose]!.medicationSupplyItemId, vial);
      await db.delete('supply_items', where: 'id = ?', whereArgs: [vial]);
      expect(await db.query('nikki_supply_adjustments'), isEmpty);
      expect(await db.query('nikki_vials'), isEmpty);
      expect(await db.query('nikki_vial_liquids'), isEmpty);
      expect(await db.query('nikki_mixing_liquids'), hasLength(1));
      expect(
        await db.query('nikki_intake_supplies',
            where: 'intakeId = ? AND supplyItemId IS NULL '
                'AND strength IS NOT NULL',
            whereArgs: [firstDose]),
        hasLength(1),
      );
    }
  });

  test('forgetOwnersOfDeletedRows can run more than once on one connection',
      () async {
    final db = await AppDatabase.getInstance().database;

    await forgetOwnersOfDeletedRows(db);
    await forgetOwnersOfDeletedRows(db);
  });

  test(
      'AppDatabase opens with foreign keys off during Nikki steps and on after',
      () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final previousPath = await databaseFactory.getDatabasesPath();
    final tempDir = await Directory.systemTemp.createTemp('nikki_fk_test_');
    addTearDown(() async {
      await AppDatabase.getInstance().close();
      AppDatabase.reset();
      await databaseFactory.setDatabasesPath(previousPath);
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    await AppDatabase.getInstance().close();
    AppDatabase.reset();
    await databaseFactory.setDatabasesPath(tempDir.path);

    final setupDb = await openDatabase(
      p.join(tempDir.path, 'app_database.db'),
      version: currentDatabaseVersion,
      singleInstance: false,
      onCreate: (db, _) async {
        for (final statement in historicalSchemaFor(currentDatabaseVersion)) {
          await db.execute(statement);
        }
        await db.execute('CREATE TABLE nikki_schema(name TEXT PRIMARY KEY)');
        await db.execute('CREATE TABLE _fk_parent(id INTEGER PRIMARY KEY)');
        await db.execute(
            'CREATE TABLE _fk_child(id INTEGER PRIMARY KEY, p INTEGER REFERENCES _fk_parent(id))');
        await db.insert('_fk_parent', {'id': 1});
        await db.insert('_fk_child', {'id': 1, 'p': 1});
        await db.execute('''
          CREATE TRIGGER _check_fk_off AFTER INSERT ON nikki_schema
          WHEN NEW.name = 'people'
          BEGIN
            DELETE FROM _fk_parent WHERE id = 1;
          END
        ''');
      },
    );
    await setupDb.close();

    final db = await AppDatabase.getInstance().database;

    expect(await db.query('_fk_parent'), isEmpty);
    expect(await db.rawQuery('PRAGMA foreign_keys'), [
      {'foreign_keys': 1},
    ]);
  });

  test('notes come to a diary that is already full', () async {
    final db = await emptyDatabase();
    await applyNikkiSteps(db,
        only: nikkiSteps.keys.takeWhile((step) => step != 'notes'));
    final tables = [
      'nikki_schedule_states',
      'nikki_vials',
      'nikki_mixing_liquids',
    ];
    for (final table in ['medication_schedules', 'supply_items', ...tables]) {
      for (final line
          in File('scripts/update_test/$table.sql').readAsLinesSync()) {
        if (line.trim().isNotEmpty) await db.execute(line);
      }
    }
    final before = {for (final table in tables) table: await db.query(table)};

    await applyNikkiSteps(db, only: ['notes']);

    for (final table in tables) {
      expect(before[table], isNotEmpty);
      expect(await db.query(table), [
        for (final row in before[table]!) {...row, 'note': null},
      ]);
    }
  });

  test('a schedule gets the kind of injection of its last dose', () async {
    final db = await emptyDatabase();
    await applyNikkiSteps(db,
        only: nikkiSteps.keys.takeWhile((step) => step != 'injection types'));
    const injection = AdministrationRoute.injection;
    for (final (id, route) in const [
      (1, injection),
      (2, injection),
      (3, injection),
      (4, AdministrationRoute.oral),
      (5, injection),
    ]) {
      await db.insert('medication_schedules',
          aMedicationSchedule(id: id, administrationRoute: route).toMap());
    }
    await db.insert('nikki_schedule_states', {'id': 2, 'draw': '10 units'});
    await db.insert('nikki_schedule_states', {'id': 3, 'draw': '20 units'});
    for (final (id, schedule, day, type) in const [
      (1, 1, 5, InjectionType.intramuscular),
      (2, 1, 9, InjectionType.subcutaneous),
      (3, 1, 11, null),
      (4, 2, 3, InjectionType.intravenous),
      (5, 3, 3, null),
      (6, 4, 3, InjectionType.subcutaneous),
      (7, null, 20, InjectionType.intramuscular),
    ]) {
      await db.insert(
        'medication_intakes',
        aMedicationIntake(
          id: id,
          takenDateTime: DateTime.utc(2026, 1, day),
          administrationRoute: injection,
          injectionType: type,
        ).copyWith(scheduleId: schedule).toMap(),
      );
    }

    await applyNikkiSteps(db);

    expect(
      [
        for (final row in await db.query('nikki_schedule_states'))
          (row['id'], row['draw'], row['injectionType']),
      ],
      [
        (1, null, 'subcutaneous'),
        (2, '10 units', 'intravenous'),
        (3, '20 units', null),
      ],
    );
  });

  test('a deleted schedule takes its meal timing with it', () async {
    final db = await AppDatabase.getInstance().database;
    final schedule =
        rowsOf(monaBackup(currentDatabaseVersion), 'medication_schedules')
            .first;
    await db.insert('medication_schedules', schedule);
    await db.insert('nikki_schedule_states',
        {'id': schedule['id'], 'mealTiming': 'withMeal'});

    await db.delete('medication_schedules');

    expect(await db.query('nikki_schedule_states'), isEmpty);
  });

  test('upgrade to v26 uses logical_day_start_minutes from preferences',
      () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final previousPath = await databaseFactory.getDatabasesPath();
    final tempDir = await Directory.systemTemp.createTemp('nikki_v26_test_');
    addTearDown(() async {
      logicalDayStartMinutes = 240;
      await AppDatabase.getInstance().close();
      AppDatabase.reset();
      await databaseFactory.setDatabasesPath(previousPath);
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    await AppDatabase.getInstance().close();
    AppDatabase.reset();
    await databaseFactory.setDatabasesPath(tempDir.path);
    logicalDayStartMinutes = 240;

    final setupDb = await openDatabase(
      p.join(tempDir.path, 'app_database.db'),
      version: 25,
      singleInstance: false,
      onCreate: (db, _) async {
        for (final statement in historicalSchemaFor(25)) {
          await db.execute(statement);
        }
        final b25 = monaBackup(25);
        for (final table in [
          'supply_items',
          'medication_schedules',
          'medication_intakes',
        ]) {
          for (final row in rowsOf(b25, table)) {
            await db.insert(table, row);
          }
        }
        await db.update(
          'medication_intakes',
          {
            'scheduledTime': '05:00',
            'takenDateTime': '2026-01-05T04:00:00.000Z',
            'takenTimeZone': 'Europe/Paris',
          },
          where: 'id = ?',
          whereArgs: [firstDose],
        );
      },
    );
    await setupDb.close();

    SharedPreferences.setMockInitialValues({'logical_day_start_minutes': 360});
    await PreferencesService.init();
    final db = await AppDatabase.getInstance().database;
    final rows = await db
        .query('medication_intakes', where: 'id = ?', whereArgs: [firstDose]);

    expect(rows.single['scheduledDate'], '2026-01-04T00:00:00.000Z');
  });

  test(
      'upgrade reads logical_day_start_minutes from nikki_settings when present',
      () async {
    logicalDayStartMinutes = 240;
    addTearDown(() => logicalDayStartMinutes = 240);
    final db = await emptyDatabase(25);
    final b25 = monaBackup(25);
    for (final table in [
      'supply_items',
      'medication_schedules',
      'medication_intakes',
    ]) {
      for (final row in rowsOf(b25, table)) {
        await db.insert(table, row);
      }
    }
    await db.update(
      'medication_intakes',
      {
        'scheduledTime': '05:00',
        'takenDateTime': '2026-01-05T04:00:00.000Z',
        'takenTimeZone': 'Europe/Paris',
      },
      where: 'id = ?',
      whereArgs: [firstDose],
    );
    await applyNikkiSteps(db, only: ['people', 'settings']);
    await db.insert('nikki_settings', {
      'id': 1,
      'person': 0,
      'key': 'logical_day_start_minutes',
      'value': '360',
    });

    await AppDatabase.getInstance()
        .applyAppUpgrades(db, 25, currentDatabaseVersion);
    final rows = await db
        .query('medication_intakes', where: 'id = ?', whereArgs: [firstDose]);

    expect(rows.single['scheduledDate'], '2026-01-04T00:00:00.000Z');
  });

  group('the vials step', () {
    final before = nikkiSteps.keys.takeWhile((step) => step != 'vials');

    test('fills the strength of every dose of the test diary', () async {
      final db = await emptyDatabase();
      await applyNikkiSteps(db, only: before);
      for (final table in [
        'medication_schedules',
        'supply_items',
        'medication_intakes'
      ]) {
        for (final line
            in File('scripts/update_test/$table.sql').readAsLinesSync()) {
          if (line.trim().isNotEmpty) await db.execute(line);
        }
      }
      final diary = await db.dump()
        ..remove('nikki_schedule_states');

      await applyNikkiSteps(db);
      await db.execute('PRAGMA foreign_keys = ON');

      final after = await db.dump();
      expect({for (final table in diary.keys) table: after[table]}, diary);
      final supplies = await db.supplies();
      final doses = [
        for (final intake in (await db.intakes()).values)
          if (supplies[intake.medicationSupplyItemId]
              case final MedicationSupplyItem supply)
            {
              'id': intake.id,
              'intakeId': intake.id,
              'supplyItemId': supply.id,
              'amount': '${intake.takenDose}',
              'strength': '${supply.dosePerUnit}',
              'measure': null,
            },
      ]..sort((a, b) => (a['id']! as int).compareTo(b['id']! as int));
      expect(doses, isNotEmpty);
      expect(after['nikki_intake_supplies'], doses);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('does not hang with 10,000 doses', () async {
      final db = await emptyDatabase();
      await applyNikkiSteps(db, only: before);
      await db.insert(
          'supply_items',
          aMedicationSupplyItem(id: 1, dosePerUnit: Decimal.parse('40'))
              .toMap());
      final batch = db.batch();
      for (var id = 1; id <= 10000; id++) {
        batch.insert(
            'medication_intakes',
            aMedicationIntake(
              id: id,
              medicationSupplyItemId: 1,
              takenDateTime: DateTime.utc(2000).add(Duration(days: id)),
            ).toMap());
      }
      await batch.commit(noResult: true);

      final watch = Stopwatch()..start();
      await applyNikkiSteps(db);
      final step = watch.elapsed;
      expect(await db.query('nikki_intake_supplies'), hasLength(10000));
      expect(step, lessThan(const Duration(seconds: 20)));

      watch.reset();
      await settleStock(db, {1});
      printOnFailure('step $step, settle ${watch.elapsed}');
      expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
    });
  });

  for (final (release, missing) in [
    (
      '0.4.0',
      {
        'batches',
        'files',
        'symptoms',
        'lab results',
        'pens',
        'photos',
        'notes',
        'injection types',
        'colors',
        'adjustment notes',
        'half-lives of esters',
      }
    ),
    (
      '0.5.0',
      {
        'batches',
        'files',
        'lab results',
        'pens',
        'photos',
        'notes',
        'injection types',
        'colors',
        'adjustment notes',
        'half-lives of esters',
      }
    ),
  ]) {
    test('a diary of $release can be shared by two people', () async {
      final db = await emptyDatabase();
      await applyNikkiSteps(db,
          only: nikkiSteps.keys.toSet().difference(missing));
      for (final {'name': table} in await db.query('sqlite_master',
          columns: ['name'], where: "type = 'table'")) {
        final file = File('scripts/update_test/$table.sql');
        if (!file.existsSync()) continue;
        for (final line in file.readAsLinesSync()) {
          if (line.trim().isNotEmpty) await db.execute(line);
        }
      }
      await applyNikkiSteps(db);
      await forgetOwnersOfDeletedRows(db);
      await db.execute('PRAGMA foreign_keys = ON');
      final store = PeopleStore(db);
      final schedules = (await db.schedules()).keys.toSet();
      final sam = await store.add('Sam');
      final before = await db.dump();

      final handed = await store.handOverOf(schedules);
      expect(handed.doses, greaterThan(10));
      await store.handOver(schedules, handed.supplies, to: sam);
      expect((await store.belongingsOf(sam)).schedules, schedules.length);
      expect((await store.belongingsOf(sam)).doses, handed.doses);
      await store.handOver(schedules, const {}, to: yourself);
      for (final id in handed.supplies) {
        await keepFor(db, 'supply_items', id, person: null);
      }
      expect(
        {...await db.dump()}
          ..remove('nikki_settings')
          ..remove('nikki_owners'),
        {...before}
          ..remove('nikki_settings')
          ..remove('nikki_owners'),
      );
      expect(await ownersIn(db, 'supply_items'), isNot(containsValue(sam)));

      await store.handOver(schedules, handed.supplies, to: sam);
      await store.delete(sam);
      expect(await db.schedules(), isEmpty);
      expect(await db.query('blood_tests'), before['blood_tests']);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('update_test SQL files fit the tables of $release', () async {
      final db = await emptyDatabase();
      await applyNikkiSteps(db,
          only: nikkiSteps.keys.toSet().difference(missing));
      final tables = await db.query('sqlite_master',
          columns: ['name'], where: "type = 'table'");

      var read = 0;
      for (final {'name': table} in tables) {
        final file = File('scripts/update_test/$table.sql');
        if (!file.existsSync()) continue;
        read++;
        for (final line in file.readAsLinesSync()) {
          if (line.trim().isNotEmpty) await db.execute(line);
        }
      }

      expect(read, greaterThan(15));

      final before = await db.query('blood_tests');
      expect(before, isNotEmpty);
      await applyNikkiSteps(db);
      await db.execute('PRAGMA foreign_keys = ON');
      expect(await db.query('blood_tests'), before);
      expect(await db.query('nikki_lab_results'), isEmpty);
      for (final line in File('scripts/update_test/nikki_lab_results.sql')
          .readAsLinesSync()) {
        await db.execute(line);
      }
      await db.delete('blood_tests', where: 'id = 880');
      expect(
        [
          for (final row in await db.query('nikki_lab_results'))
            row['bloodTestId'],
        ],
        [881, 881],
      );
      expect(
          await db.query('nikki_files', where: 'bloodTestId = 880'), isEmpty);
    });
  }

  test('a diary of 0.7.0 keeps every value', () async {
    final db = await emptyDatabase();
    final added = {
      'injection types',
      'colors',
      'adjustment notes',
      'half-lives of esters',
    };
    await applyNikkiSteps(db, only: nikkiSteps.keys.toSet().difference(added));
    final tables = await diaryTables(db);
    for (final column in [false, true]) {
      for (final table in tables) {
        for (final name in [
          if (!column)
            table
          else
            for (final it in await db.rawQuery('PRAGMA table_info($table)'))
              '$table.${it['name']}',
        ]) {
          final file = File('scripts/update_test/$name.sql');
          if (!file.existsSync()) continue;
          for (final line in file.readAsLinesSync()) {
            if (line.trim().isNotEmpty) await db.execute(line);
          }
        }
      }
    }
    final before = await db.dump();
    await applyNikkiSteps(db);
    await applyNikkiSteps(db);
    final after = await db.dump();

    var compared = 0;
    for (final MapEntry(key: table, value: rows) in before.entries) {
      if (table == 'nikki_schema') continue;
      final kept = {for (final row in after[table]!) row['id']: row};
      for (final row in rows) {
        expect(
          {for (final column in row.keys) column: kept[row['id']]?[column]},
          row,
          reason: table,
        );
        compared++;
      }
    }
    expect(compared, greaterThan(100));
    for (final row in after['medication_schedules']!) {
      final types = [
        for (final dose in after['medication_intakes']!)
          if (dose['scheduleId'] == row['id'] &&
              dose['administrationRoute'] == 'injection' &&
              dose['injectionType'] != null &&
              dose['takenDateTime'] != null)
            dose,
      ].sortedBy((it) => it['takenDateTime'] as String);
      final state = after['nikki_schedule_states']!
          .firstWhereOrNull((it) => it['id'] == row['id']);
      expect(
        state?['injectionType'],
        types.isEmpty || row['administrationRoute'] != 'injection'
            ? null
            : types.last['injectionType'],
      );
    }
    expect(
      [for (final it in after['nikki_schedule_states']!) it['injectionType']],
      contains(isNotNull),
    );
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });

  test('update_test SQL files seed every column and parse cleanly', () async {
    final db = await emptyDatabase();
    await applyNikkiSteps(db);
    await db.execute('PRAGMA foreign_keys = ON');

    for (final file in [
      'scripts/update_test/nikki_people.sql',
      'scripts/update_test/nikki_owners.sql',
      'scripts/update_test/medication_schedules.sql',
      'scripts/update_test/nikki_compounds.sql',
      'scripts/update_test/nikki_schedule_states.sql',
      'scripts/update_test/nikki_schedule_changes.sql',
      'scripts/update_test/supply_items.sql',
      'scripts/update_test/medication_intakes.sql',
      'scripts/update_test/nikki_skipped_doses.sql',
      'scripts/update_test/nikki_intake_details.sql',
      'scripts/update_test/nikki_site_groups.sql',
      'scripts/update_test/nikki_vials.sql',
      'scripts/update_test/nikki_mixing_liquids.sql',
      'scripts/update_test/nikki_vial_liquids.sql',
      'scripts/update_test/nikki_intake_supplies.sql',
      'scripts/update_test/nikki_vials.pen.sql',
      'scripts/update_test/nikki_intake_supplies.measure.sql',
      'scripts/update_test/nikki_batches.sql',
      'scripts/update_test/blood_tests.sql',
      'scripts/update_test/nikki_lab_results.sql',
      'scripts/update_test/nikki_files.sql',
      'scripts/update_test/nikki_symptom_checks.sql',
      'scripts/update_test/nikki_symptoms.sql',
      'scripts/update_test/nikki_photos.sql',
      'scripts/update_test/nikki_schedule_states.note.sql',
      'scripts/update_test/nikki_vials.note.sql',
      'scripts/update_test/nikki_mixing_liquids.note.sql',
      'scripts/update_test/nikki_schedule_states.injectionType.sql',
      'scripts/update_test/nikki_schedule_states.color.sql',
      'scripts/update_test/nikki_supply_adjustments.note.sql',
      'scripts/update_test/nikki_compounds.halfLivesOfEsters.sql',
    ]) {
      for (final line in File(file).readAsLinesSync()) {
        if (line.trim().isNotEmpty) await db.execute(line);
      }
    }

    for (final table in [
      'nikki_people',
      'nikki_owners',
      'nikki_compounds',
      'nikki_schedule_states',
      'nikki_schedule_changes',
      'nikki_skipped_doses',
      'nikki_intake_details',
      'nikki_site_groups',
      'nikki_vials',
      'nikki_mixing_liquids',
      'nikki_vial_liquids',
      'nikki_intake_supplies',
      'nikki_batches',
      'nikki_files',
      'nikki_symptom_checks',
      'nikki_symptoms',
      'nikki_lab_results',
      'nikki_photos',
      'nikki_supply_adjustments',
    ]) {
      final info = await db.rawQuery("PRAGMA table_info('$table')");
      final rows = await db.query(table);
      expect(rows, isNotEmpty, reason: table);
      for (final col in info) {
        final name = col['name'] as String;
        expect(
          rows.any((row) => row[name] != null),
          isTrue,
          reason: '$table.$name never filled',
        );
      }
    }

    final store = CompoundStore(db);
    await store.load();
    expect(store.byKey('daily a-z')?.parts, hasLength(2));
    expect(store.byKey('vitamin d3')?.displayUnit, DoseUnit.iu);
    expect(store.byKey('repair mix')?.knowsShares, isTrue);

    final states = ScheduleStateProvider(db: db);
    await states.fetchStates();
    expect(states.mealTimingOf(56), MealTiming.withMeal);
    expect(states.mealTimingOf(582), MealTiming.afterMeal);
    expect(states.mealTimingOf(725), MealTiming.beforeMeal);
    expect(states.mealTimingOf(794), MealTiming.independent);
    final schedules = await db.schedules();
    expect(
      [
        for (final id in [25, 56, 582, 794, 930001])
          states.regimenOf(schedules[id]!),
      ].map((it) => (
            it.changes.length,
            it.state.endDate != null,
            it.state.reminderOnly,
            it.state.draw,
          )),
      [
        (0, false, false, '12.5 units'),
        (1, false, false, null),
        (2, true, false, null),
        (0, false, true, null),
        (0, false, false, null),
      ],
    );
    expect(states.regimenOf(schedules[25]!).siteGroup?.name, 'Legs');
    expect(schedules[930001]!.scheduling, isA<WashoutSchedule>());

    await db.delete('medication_schedules', where: 'id = ?', whereArgs: [56]);
    final remainingStates = await db.query(
      'nikki_schedule_states',
      where: 'id = ?',
      whereArgs: [56],
    );
    expect(remainingStates, isEmpty);
    expect(
      await db.query(
        'nikki_schedule_changes',
        where: 'scheduleId = ?',
        whereArgs: [56],
      ),
      isEmpty,
    );
    expect(
      await db.query(
        'nikki_skipped_doses',
        where: 'scheduleId = ?',
        whereArgs: [56],
      ),
      isEmpty,
    );
    await db.delete('medication_intakes', where: 'id = ?', whereArgs: [23]);
    expect(await db.query('nikki_intake_details'), hasLength(1));
    states.pruneMissing({582, 725, 794});
    expect(states.mealTimingOf(56), isNull);
  });
}
