import 'package:flutter_test/flutter_test.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';
import '../import/mona_backups.dart';

/// @agent claude-opus-5-6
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
    }
  });
}
