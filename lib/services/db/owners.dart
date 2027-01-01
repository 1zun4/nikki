import 'package:mona/data/model/person.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

const ownedTables = [
  'medication_schedules',
  'supply_items',
  'medication_intakes',
  'blood_tests',
  'nikki_measurements',
  'nikki_site_groups',
  'nikki_vials',
  'nikki_mixing_liquids',
  'nikki_batches',
  'nikki_symptom_checks',
  'nikki_symptoms',
  'nikki_meals',
  'nikki_photos',
];

const _shared = {
  'supply_items',
  'nikki_vials',
  'nikki_mixing_liquids',
  'nikki_batches',
};

String _ownerOf(String table, String rowId) =>
    "(SELECT person FROM nikki_owners WHERE tableName = '$table' "
    'AND rowId = $rowId)';

/// @agent claude-opus-5-6
String visibleRows(String table, {required int person}) => 'COALESCE('
    "${table == 'nikki_vials' ? '${_ownerOf('supply_items', 'nikki_vials.supplyItemId')}, ' : ''}"
    '${_ownerOf(table, '$table.id')}, '
    '${_shared.contains(table) ? person : yourself}'
    ') = $person';

/// @agent claude-opus-5-6
bool hasOwner(String table) =>
    ownedTables.contains(table) && !_shared.contains(table);

/// @agent claude-opus-5-6
bool canBeKept(String table) => _shared.contains(table);

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> setOwner(
  DatabaseExecutor db,
  String table,
  int rowId, {
  required int person,
}) async {
  if (_shared.contains(table)) return;
  final batch = db.batch();
  batchSetOwner(batch, table, rowId, person: person);
  await batch.commit(noResult: true);
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
void batchSetOwner(
  Batch batch,
  String table,
  int rowId, {
  required int person,
}) {
  if (_shared.contains(table)) return;
  batch.delete(
    'nikki_owners',
    where: 'tableName = ? AND rowId = ?',
    whereArgs: [table, rowId],
  );
  final id = idFor('nikki_owners', '$table/$rowId');
  if (table == 'medication_intakes') {
    batch.rawInsert('''
      INSERT INTO nikki_owners(id, tableName, rowId, person)
      SELECT ?, 'medication_intakes', id, person FROM (
        SELECT intake.id AS id, CASE WHEN schedule.id IS NULL THEN ?
          ELSE COALESCE(${_ownerOf('medication_schedules', 'schedule.id')}, $yourself)
        END AS person
        FROM medication_intakes AS intake
        LEFT JOIN medication_schedules AS schedule
          ON schedule.id = intake.scheduleId
        WHERE intake.id = ?
      ) WHERE person != $yourself
      ''', [id, person, rowId]);
  } else if (person != yourself) {
    batch.insert('nikki_owners',
        {'id': id, 'tableName': table, 'rowId': rowId, 'person': person});
  }
}

/// @agent claude-opus-5-6
Future<void> keepFor(
  DatabaseExecutor db,
  String table,
  int rowId, {
  required int? person,
}) async {
  final batch = db.batch();
  batchKeepFor(batch, table, rowId, person: person);
  await batch.commit(noResult: true);
}

/// @agent claude-opus-5-6
void batchKeepFor(
  Batch batch,
  String table,
  int rowId, {
  required int? person,
}) {
  batch.delete(
    'nikki_owners',
    where: 'tableName = ? AND rowId = ?',
    whereArgs: [table, rowId],
  );
  if (person == null) return;
  batch.insert('nikki_owners', {
    'id': idFor('nikki_owners', '$table/$rowId'),
    'tableName': table,
    'rowId': rowId,
    'person': person,
  });
}

/// @agent claude-opus-5-6
Future<Map<int, int>> ownersIn(DatabaseExecutor db, String table) async => {
      for (final row in await db.query(
        'nikki_owners',
        where: 'tableName = ?',
        whereArgs: [table],
      ))
        row['rowId'] as int: row['person'] as int,
    };

/// @agent claude-opus-5-6
Future<int> ownerOfSchedule(DatabaseExecutor db, int scheduleId) async {
  final rows = await db.query(
    'nikki_owners',
    columns: ['person'],
    where: "tableName = 'medication_schedules' AND rowId = ?",
    whereArgs: [scheduleId],
  );
  return rows.isEmpty ? yourself : rows.first['person'] as int;
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> forgetOwnersOfDeletedRows(Database db) async {
  for (final table in ownedTables) {
    await db.execute('''
      CREATE TEMP TRIGGER IF NOT EXISTS nikki_forget_owner_$table AFTER DELETE ON $table
      BEGIN
        DELETE FROM nikki_owners
        WHERE tableName = '$table' AND rowId = OLD.id;
      END
      ''');
  }
}
