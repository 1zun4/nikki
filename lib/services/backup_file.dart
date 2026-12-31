import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/person.dart';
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

/// @agent gemini-4-neon
Future<
    ({
      Map<String, List<Map<String, Object?>>> tables,
      Map<String, int> unknownParts,
    })> _readCurrentMona(
  Map<String, Object?> data,
  Map<String, Map<String, String>> schema,
  Map<String, int> baseUnknown,
) async {
  final unknownParts = Map<String, int>.from(baseUnknown);
  final out = <String, List<Map<String, Object?>>>{
    for (final table in schema.keys) table: [],
  };
  final normalize = MonaRowNormalizer();
  var processed = 0;
  for (final MapEntry(key: table, value: rows) in data.entries) {
    final columnTypes = schema[table];
    if (columnTypes == null) {
      unknownParts[table] = rows == null
          ? 0
          : rows is List
              ? rows.length
              : 1;
      continue;
    }
    final list = rows as List<Object?>? ?? const [];
    final seenIds = <int>{};
    final parsed = out[table]!;
    for (final row in list.cast<Map<String, Object?>>()) {
      final id = row['id'];
      if (id is! int) throw FormatException('$table: $id');
      if (!seenIds.add(id)) {
        throw FormatException('UNIQUE constraint failed: $table.id');
      }
      final known = <String, Object?>{};
      for (final MapEntry(key: field, :value) in row.entries) {
        final type = columnTypes[field];
        if (type == null) {
          if (value == null) continue;
          unknownParts['$table.$field'] =
              (unknownParts['$table.$field'] ?? 0) + 1;
        } else if (value == null || _matchesColumnType(type, value)) {
          known[field] = value;
        } else {
          throw FormatException('$table.$field: $value');
        }
      }
      parsed.add(normalize(table, known));
      if (++processed % 1000 == 0) await Future<void>.delayed(Duration.zero);
    }
  }
  return (tables: out, unknownParts: unknownParts);
}

/// @agent gemini-4-neon
Object? _decodeJson(Uint8List bytes) {
  try {
    return jsonDecode(utf8.decode(bytes));
  } on FormatException {
    return null;
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class BackupFile {
  final Map<String, Object?> _content;
  final Map<String, Object?> _metadata;
  final Map<String, Object?> _data;

  final int version;

  final Map<String, int> unknownParts = {};

  BackupFile._(this._content, this._metadata, this._data, this.version);

  static BackupFile? _fromDecoded(Object? content) => switch (content) {
        {
          'metadata': {'database_version': int version} &&
              Map<String, Object?> metadata,
          'data': Map<String, Object?> data,
        } =>
          BackupFile._(
              content as Map<String, Object?>, metadata, data, version),
        _ => null,
      };

  static BackupFile? parse(Uint8List bytes) => _fromDecoded(_decodeJson(bytes));

  static Future<BackupFile?> parseAsync(Uint8List bytes) async =>
      _fromDecoded(await Isolate.run(() => _decodeJson(bytes)));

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

  List<String>? get _nikkiSteps {
    final raw = _metadata['nikki_schema'];
    if (raw is! List<Object?> || !raw.every((step) => step is String)) {
      return null;
    }
    return raw.cast<String>();
  }

  bool get isTooOld => version < oldestImportableVersion;

  bool get isTooNew =>
      version > currentDatabaseVersion ||
      (isNikkis && !(_nikkiSteps ?? const []).every(nikkiSteps.containsKey));

  void checkNikkis() {
    if (isTooOld) {
      throw FormatException(
          t.backupDamaged(error: 'database_version $version'));
    }
    final steps = _nikkiSteps;
    if (steps == null) {
      throw FormatException(t.backupDamaged(error: 'nikki_schema'));
    }
    if (isTooNew) throw FormatException(t.restoreNewerNikki);
    if (_content['preferences'] is! Map<String, Object?>) {
      throw FormatException(t.backupDamaged(error: 'preferences'));
    }
  }

  Future<Map<String, List<Map<String, Object?>>>> read({int? dayStart}) async {
    if (isNikkis) checkNikkis();
    final savedDayStart = logicalDayStartMinutes;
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
      if (!isNikkis && version == currentDatabaseVersion) {
        final schema = {
          for (final table in await diaryTables(db))
            table: {
              for (final column
                  in await db.rawQuery('PRAGMA table_info($table)'))
                column['name'] as String:
                    (column['type'] as String? ?? '').toUpperCase(),
            },
        };
        final result =
            await _readCurrentMona(_data, schema, _topUnknownParts());
        unknownParts
          ..clear()
          ..addAll(result.unknownParts);
        return result.tables;
      }
      final steps = isNikkis ? _nikkiSteps! : const <String>[];
      await applyNikkiSteps(db, only: steps);
      await _insertRows(db);
      if (isNikkis && unknownParts.isNotEmpty) {
        throw FormatException('unknown ${unknownParts.keys.first}');
      }
      if (dayStart != null) logicalDayStartMinutes = dayStart;
      await AppDatabase.getInstance()
          .applyAppUpgrades(db, version, currentDatabaseVersion);
      await applyNikkiSteps(db);
      if (isNikkis) {
        final self = await db.query('nikki_people',
            columns: ['id'], where: 'id = ?', whereArgs: [yourself]);
        if (self.isEmpty) {
          throw const FormatException('nikki_people: missing 0');
        }
      }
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
      logicalDayStartMinutes = savedDayStart;
      await db?.close();
    }
  }

  Map<String, int> _topUnknownParts() => {
        for (final part in _content.keys)
          if (!_knownParts.contains(part) ||
              (!isNikkis && part == 'preferences'))
            part: 1,
        for (final field in _metadata.keys)
          if (!_knownMetadata.contains(field)) 'metadata.$field': 1,
      };

  Future<void> _insertRows(Database db) async {
    unknownParts
      ..clear()
      ..addAll(_topUnknownParts());

    final tables = (await diaryTables(db)).toSet();
    if (isNikkis) {
      for (final table in tables) {
        if (_data[table] is! List<Object?>) {
          throw FormatException('missing $table');
        }
      }
    }

    final batch = db.batch();
    for (final MapEntry(key: table, value: rows) in _data.entries) {
      if (!tables.contains(table)) {
        unknownParts[table] = rows == null
            ? 0
            : rows is List
                ? rows.length
                : 1;
        continue;
      }
      final list = rows as List<Object?>? ?? const [];
      final columnTypes = {
        for (final column in await db.rawQuery('PRAGMA table_info($table)'))
          column['name'] as String:
              (column['type'] as String? ?? '').toUpperCase(),
      };
      batch.delete(table);
      for (final row in list.cast<Map<String, Object?>>()) {
        if (row['id'] is! int) throw FormatException('$table: ${row['id']}');
        final known = <String, Object?>{};
        for (final MapEntry(key: field, :value) in row.entries) {
          final type = columnTypes[field];
          if (type == null) {
            if (value == null) continue;
            unknownParts['$table.$field'] =
                (unknownParts['$table.$field'] ?? 0) + 1;
          } else if (value == null || _matchesColumnType(type, value)) {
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

/// @agent gemini-4-neon
bool _matchesColumnType(String type, Object value) => switch (type) {
      'INTEGER' => value is int,
      'TEXT' => value is String,
      'REAL' => value is num,
      _ => value is num || value is String,
    };
