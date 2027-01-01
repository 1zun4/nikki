import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/db/mona_rows.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:sqflite/sqflite.dart';

const _diaryEntry = 'nikki.json';
const _filesFolder = 'files';
const _knownParts = {'metadata', 'data', 'preferences'};
const _knownMetadata = {
  'app',
  'app_version',
  'database_version',
  'nikki_schema',
  'export_date',
  'files',
};
final _besideName = RegExp(r'^nikki_[0-9a-f]+_([0-9a-f]{64})$');

/// @agent claude-opus-5-6
String besideName(String folderId, String hash) => 'nikki_${folderId}_$hash';

/// @agent claude-opus-5-6
String? hashInName(String name) => _besideName.firstMatch(name)?.group(1);

/// @agent gemini-4-neon
Object? _decodeJson(Uint8List bytes) {
  try {
    return jsonDecode(utf8.decode(bytes));
  } on FormatException {
    return null;
  }
}

/// @agent claude-opus-5-6
Archive? _unzip(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) return null;
  try {
    return ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw FormatException(t.backupDamaged(error: 'zip'));
  }
}

/// @agent claude-opus-5-6
Archive _unzipFile(InputFileStream file) {
  try {
    return ZipDecoder().decodeStream(file);
  } catch (_) {
    throw FormatException(t.backupDamaged(error: 'zip'));
  }
}

/// @agent claude-opus-5-6
Uint8List? _contentOf(Archive zip, String name) {
  final entry = zip.find(name);
  if (entry == null) return null;
  try {
    final output = OutputMemoryStream();
    entry.writeContent(output);
    final content = output.getBytes();
    if (getCrc32(content) == entry.crc32) return content;
  } catch (_) {
    throw FormatException(t.backupDamaged(error: name));
  }
  throw FormatException(t.backupDamaged(error: name));
}

/// @agent claude-opus-5-6
Future<void> writeBackupZip(
  String path,
  String json,
  Map<String, String> files,
) =>
    Isolate.run(() => _writeZip(path, json, files));

/// @agent claude-opus-5-6
void _writeZip(String path, String json, Map<String, String> files) {
  final zip = ZipFileEncoder()..create(path);
  try {
    zip.addArchiveFile(ArchiveFile.string(_diaryEntry, json));
    for (final MapEntry(key: name, value: path) in files.entries) {
      final file = File(path);
      if (file.existsSync()) {
        zip.addFileSync(file, '$_filesFolder/$name', ZipFileEncoder.store);
      }
    }
  } finally {
    zip.closeSync();
  }
}

/// @agent gemini-4-neon
Map<String, List<Map<String, Object?>>> _asMonaTables(
  Map<String, List<Map<String, Object?>>> raw,
) =>
    {
      for (final MapEntry(key: table, value: rows) in raw.entries)
        table: [
          for (final row in rows)
            if (table == 'supply_items' && !_isValidSupply(row))
              throw FormatException('supply_items: ${row['id']}')
            else
              asMonaWrites(table, row),
        ],
    };

/// @agent claude-opus-5-6
bool _isValidSupply(Map<String, Object?> row) =>
    switch (SupplyItemMapper.fromMap(row)) {
      final MedicationSupplyItem item => item.isValid(),
      ConsumableSupplyItem(:final amount) => amount >= 0,
      _ => true,
    };

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class BackupFile {
  final Map<String, Object?> _content;
  final Map<String, Object?> _metadata;
  final Map<String, Object?> _data;
  Archive? _zip;
  InputFileStream? _source;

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

  static BackupFile? parse(Uint8List bytes) {
    final zip = _unzip(bytes);
    final json = zip == null ? bytes : _contentOf(zip, _diaryEntry);
    return json == null ? null : (_fromDecoded(_decodeJson(json))?.._zip = zip);
  }

  static BackupFile? open(File file) {
    final start = file.openSync();
    final isZip = start.lengthSync() > 4 &&
        start.readByteSync() == 0x50 &&
        start.readByteSync() == 0x4B;
    start.closeSync();
    if (!isZip) return parse(file.readAsBytesSync());
    final source = InputFileStream(file.path);
    BackupFile? backup;
    try {
      final zip = _unzipFile(source);
      final json = _contentOf(zip, _diaryEntry);
      return backup = json == null
          ? null
          : (_fromDecoded(_decodeJson(json))
            ?.._zip = zip
            .._source = source);
    } finally {
      if (backup == null) source.closeSync();
    }
  }

  void close() => _source?.closeSync();

  static Future<BackupFile?> parseAsync(Uint8List bytes) async {
    final zip = _unzip(bytes);
    final json = zip == null ? bytes : _contentOf(zip, _diaryEntry);
    return json == null
        ? null
        : _fromDecoded(await Isolate.run(() => _decodeJson(json)));
  }

  Uint8List? contentOf(StoredFile file) => switch (_zip) {
        final zip? => _contentOf(zip, '$_filesFolder/${file.fileName}'),
        null => null,
      };

  Map<String, String> get besides => switch (_metadata['files']) {
        final Map<String, Object?> files => {
            for (final MapEntry(key: file, value: name) in files.entries)
              if (name is String && hashInName(name) != null) file: name,
          },
        _ => const {},
      };

  bool hasPhotosOf(int person) => switch (_data['nikki_settings']) {
        final List<Object?> settings =>
          PreferencesService.peopleWithPhotosInBackups(
                  settings.whereType<Map<String, Object?>>())
              .contains(person),
        _ => false,
      };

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
      final raw = {
        for (final table in await diaryTables(db)) table: await db.query(table),
      };
      return await Isolate.run(() => _asMonaTables(raw));
    } catch (error) {
      final reason = '$error'.split(RegExp("\n| sql '")).first;
      throw FormatException(t.backupDamaged(error: reason));
    } finally {
      logicalDayStartMinutes = savedDayStart;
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
