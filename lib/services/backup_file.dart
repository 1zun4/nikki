import 'dart:convert';
import 'dart:typed_data';

import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/db/mona_rows.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:sqflite/sqflite.dart';

const _knownParts = {'metadata', 'data', 'preferences'};
const _knownMetadata = {
  'app',
  'app_version',
  'database_version',
  'nikki_schema',
  'export_date',
};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class BackupFile {
  final Map<String, Object?> _content;
  final Map<String, Object?> _metadata;
  final Map<String, Object?> _data;

  final int version;

  final Map<String, int> unknownParts = {};

  BackupFile._(this._content, this._metadata, this._data, this.version);

  static BackupFile? parse(Uint8List bytes) {
    final Object? content;
    try {
      content = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return null;
    }
    return switch (content) {
      {
        'metadata':
            {'database_version': int version} && Map<String, Object?> metadata,
        'data': Map<String, Object?> data,
      } =>
        BackupFile._(content as Map<String, Object?>, metadata, data, version),
      _ => null,
    };
  }

  bool get isNikkis => _metadata['app'] == 'nikki';

  String? get appVersion => switch (_metadata['app_version']) {
        final String version => version,
        _ => null,
      };

  DateTime? get savedAt => DateTime.tryParse('${_metadata['export_date']}');

  Map<String, Object?> get preferences => switch (_content['preferences']) {
        final Map<String, Object?> preferences => preferences,
        _ => const {},
      };

  List<Object?> get _steps => switch (_metadata['nikki_schema']) {
        final List<Object?> steps => steps,
        _ => const [],
      };

  bool get isTooOld => version < oldestImportableVersion;

  bool get isTooNew =>
      version > currentDatabaseVersion || !_steps.every(nikkiSteps.containsKey);

  Future<Map<String, List<Map<String, Object?>>>> read() async {
    Database? db;
    try {
      db = await openDatabase(
        inMemoryDatabasePath,
        version: version,
        singleInstance: false,
        onCreate: (db, version) async {
          for (final statement in historicalSchemaFor(version)) {
            await db.execute(statement);
          }
        },
      );
      await applyNikkiSteps(db, only: _steps);
      await _insertRows(db);
      await AppDatabase.getInstance()
          .applyAppUpgrades(db, version, currentDatabaseVersion);
      await applyNikkiSteps(db);
      return {
        for (final table in await diaryTables(db))
          table: [
            for (final row in await db.query(table)) asMonaWrites(table, row),
          ],
      };
    } catch (error) {
      final reason = '$error'.split(RegExp("\n| sql '")).first;
      throw FormatException(t.backupDamaged(error: reason));
    } finally {
      await db?.close();
    }
  }

  Future<void> _insertRows(Database db) async {
    unknownParts
      ..clear()
      ..addAll({
        for (final part in _content.keys)
          if (!_knownParts.contains(part) ||
              (!isNikkis && part == 'preferences'))
            part: 1,
        for (final field in _metadata.keys)
          if (!_knownMetadata.contains(field)) 'metadata.$field': 1,
      });

    final tables = await diaryTables(db);
    final batch = db.batch();
    for (final MapEntry(key: table, value: rows) in _data.entries) {
      final list = rows as List<Object?>? ?? const [];
      if (!tables.contains(table)) {
        unknownParts[table] = list.length;
        continue;
      }
      final columns = {
        for (final column in await db.rawQuery('PRAGMA table_info($table)'))
          column['name'],
      };
      batch.delete(table);
      for (final row in list.cast<Map<String, Object?>>()) {
        if (row['id'] is! int) throw FormatException('$table: ${row['id']}');
        final known = <String, Object?>{};
        for (final MapEntry(key: field, :value) in row.entries) {
          if (!columns.contains(field)) {
            if (value == null) continue;
            unknownParts['$table.$field'] =
                (unknownParts['$table.$field'] ?? 0) + 1;
          } else if (value is num? || value is String?) {
            known[field] = value;
          } else {
            throw FormatException('$table.$field: $value');
          }
        }
        batch.insert(table, known);
      }
    }
    await batch.commit(noResult: true);
  }
}
