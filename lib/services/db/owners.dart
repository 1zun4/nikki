import 'package:mona/data/model/person.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

const _tables = [
  'medication_schedules',
  'supply_items',
  'medication_intakes',
  'blood_tests',
];

const _shared = {'supply_items'};

/// @agent claude-opus-5-6
String visibleRows(String table) => 'COALESCE('
    "(SELECT person FROM nikki_owners WHERE tableName = '$table' "
    'AND rowId = $table.id), '
    '${_shared.contains(table) ? selectedPerson : yourself}'
    ') = $selectedPerson';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> setOwner(DatabaseExecutor db, String table, int rowId) async {
  if (_shared.contains(table)) return;
  if (selectedPerson == yourself) {
    await db.delete(
      'nikki_owners',
      where: 'tableName = ? AND rowId = ?',
      whereArgs: [table, rowId],
    );
    return;
  }
  await db.insert(
    'nikki_owners',
    {
      'id': idFor('nikki_owners', '$table/$rowId'),
      'tableName': table,
      'rowId': rowId,
      'person': selectedPerson,
    },
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
}

/// @agent gemini-4-neon
void batchSetOwner(Batch batch, String table, int rowId) {
  if (_shared.contains(table)) return;
  if (selectedPerson == yourself) {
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
      'person': selectedPerson,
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
