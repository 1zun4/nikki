import 'dart:io';

import 'package:mona/services/db/nikki_schema.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
Future<void> insertUpdateDiary(Database db) async {
  final tables = await diaryTables(db);
  final files = [
    for (final table in tables) table,
    for (final table in tables)
      for (final column in await db.rawQuery('PRAGMA table_info($table)'))
        '$table.${column['name']}',
  ].map((name) => File('scripts/update_test/$name.sql'));
  await db.transaction((txn) async {
    await txn.execute('PRAGMA defer_foreign_keys = ON');
    for (final file in files.where((it) => it.existsSync())) {
      for (final line in file.readAsLinesSync()) {
        if (line.trim().isNotEmpty) await txn.execute(line);
      }
    }
  });
}
