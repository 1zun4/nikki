import 'package:mona/data/model/person.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

const _tables = [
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

/// @agent claude-opus-5-6
bool hasOwner(String table) =>
    _tables.contains(table) && !_shared.contains(table);

/// @agent claude-opus-5-6
String visibleRows(String table, {int? person}) {
  final viewer = person ?? selectedPerson;
  return 'COALESCE('
      "(SELECT person FROM nikki_owners WHERE tableName = '$table' "
      'AND rowId = $table.id), '
      '${_shared.contains(table) ? viewer : yourself}'
      ') = $viewer';
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> setOwner(
  DatabaseExecutor db,
  String table,
  int rowId, {
  int? person,
}) async {
  if (_shared.contains(table)) return;
  final batch = db.batch();
  batchSetOwner(batch, table, rowId, person: person);
  await batch.commit(noResult: true);
}

/// @agent gemini-4-neon
void batchSetOwner(
  Batch batch,
  String table,
  int rowId, {
  int? person,
}) {
  if (_shared.contains(table)) return;
  final owner = person ?? selectedPerson;
  if (owner == yourself) {
    batch.delete(
      'nikki_owners',
      where: 'tableName = ? AND rowId = ?',
      whereArgs: [table, rowId],
    );
    return;
  }
  batch.insert(
    'nikki_owners',
    {
      'id': idFor('nikki_owners', '$table/$rowId'),
      'tableName': table,
      'rowId': rowId,
      'person': owner,
    },
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> forgetOwnersOfDeletedRows(Database db) async {
  for (final table in _tables) {
    await db.execute('''
      CREATE TEMP TRIGGER IF NOT EXISTS nikki_forget_owner_$table AFTER DELETE ON $table
      BEGIN
        DELETE FROM nikki_owners
        WHERE tableName = '$table' AND rowId = OLD.id;
      END
      ''');
  }
}
