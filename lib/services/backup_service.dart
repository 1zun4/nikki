// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Hexyliae
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;
import 'package:clock/clock.dart';
import 'package:file_selector/file_selector.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/distribution.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_file.dart';
import 'package:mona/services/backup_folder.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/mona_diary.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqlite_api.dart';

const _metaTables = {
  'nikki_people',
  'nikki_settings',
  'nikki_owners',
  'nikki_imported_rows',
};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class BackupService {
  final PreferencesService _preferences;

  BackupService(this._preferences);

  Future<bool> hasDiaryEntries() async {
    final db = await AppDatabase.getInstance().database;
    for (final table in await diaryTables(db)) {
      if (_metaTables.contains(table)) continue;
      final rows = await db.query(table, columns: ['id'], limit: 1);
      if (rows.isNotEmpty) return true;
    }
    return false;
  }

  Future<String> backupJson() async {
    final db = await AppDatabase.getInstance().database;
    return db.transaction((txn) async => _jsonOf(txn, await _rowsIn(txn)));
  }

  Future<Map<String, List<Map<String, Object?>>>> _rowsIn(
    Transaction txn,
  ) async {
    final leftOut =
        await _photosLeftOut(txn, settings: await txn.query('nikki_settings'));
    bool isKept(String table, Map<String, Object?> row) =>
        !leftOut.contains(switch (table) {
          'nikki_photos' => row['id'],
          'nikki_files' => row['photoId'],
          'nikki_owners' when row['tableName'] == 'nikki_photos' =>
            row['rowId'],
          _ => null,
        });
    return {
      for (final table in await diaryTables(txn))
        table: [
          for (final row in await txn.query(table))
            if (isKept(table, row)) row,
        ],
    };
  }

  Future<Set<int>> _photosLeftOut(
    DatabaseExecutor db, {
    required Iterable<Map<String, Object?>> settings,
  }) async {
    final people = PreferencesService.peopleWithPhotosInBackups(settings);
    final owners = {
      for (final row in await db.query('nikki_owners',
          where: 'tableName = ?', whereArgs: ['nikki_photos']))
        row['rowId'] as int: row['person'] as int,
    };
    return {
      for (final row in await db.query('nikki_photos', columns: ['id']))
        if (row['id'] case final int id
            when !people.contains(owners[id] ?? yourself))
          id,
    };
  }

  Future<String> _jsonOf(
    Transaction txn,
    Map<String, List<Map<String, Object?>>> rows, {
    Map<String, String>? besides,
  }) async {
    final packageInfo = await PackageInfo.fromPlatform();
    return const JsonEncoder.withIndent('  ').convert({
      'metadata': {
        'app': 'nikki',
        'app_version': packageInfo.version,
        'database_version': currentDatabaseVersion,
        'nikki_schema': [
          for (final step in await txn.query('nikki_schema')) step['name'],
        ],
        'export_date': clock.now().toIso8601String(),
        if (besides != null) 'files': besides,
      },
      'data': rows,
      'preferences': _preferences.deviceSettings,
    });
  }

  Future<File> writeBackup(String kind) async {
    final db = await AppDatabase.getInstance().database;
    final files = await FileStore.open(db);
    final path = join(await _emptyFolder(kind), fileName(kind));
    final attached = <String, String>{};
    final json = await db.transaction((txn) async {
      final rows = await _rowsIn(txn);
      for (final file in _filesIn(rows['nikki_files']!)) {
        attached[file.fileName] = files.on(file).path;
      }
      return _jsonOf(txn, rows);
    });
    await writeBackupZip(path, json, attached);
    return File(path);
  }

  Future<({File diary, Map<String, String> besides})> writeDailyBackup(
    String folderId,
  ) async {
    final db = await AppDatabase.getInstance().database;
    final files = await FileStore.open(db);
    await files.hashFiles();
    final path = join(await _emptyFolder('daily'), fileName('daily'));
    final besides = <String, String>{};
    final json = await db.transaction((txn) async {
      final rows = await _rowsIn(txn);
      final names = <String, String>{};
      for (final row in rows['nikki_files']!) {
        final file = StoredFile.fromMap(row);
        final hash = file.hash;
        if (hash == null) continue;
        final name = names[file.fileName] = besideName(folderId, hash);
        besides[name] = files.on(file).path;
      }
      return _jsonOf(txn, rows, besides: names);
    });
    await writeBackupZip(path, json, const {});
    return (diary: File(path), besides: besides);
  }

  Future<String> _emptyFolder(String kind) async {
    final folder =
        Directory(join((await getTemporaryDirectory()).path, 'backup_$kind'));
    if (folder.existsSync()) folder.deleteSync(recursive: true);
    folder.createSync();
    return folder.path;
  }

  static String get _timestamp =>
      clock.now().toIso8601String().split('.').first.replaceAll(':', '-');

  static String fileName(String kind) => 'nikki_${kind}_$_timestamp.zip';

  Future<File> writeForMona(MonaDiary diary) async {
    final folder = await _emptyFolder('for_mona');
    return File(join(folder, 'mona_backup_$_timestamp.json'))
        .writeAsString(diary.json(clock.now()));
  }

  Future<bool> exportData({Rect? sharePositionOrigin}) async => _share(
        await writeBackup('backup'),
        mimeType: 'application/zip',
        sharePositionOrigin: sharePositionOrigin,
      );

  Future<bool> exportForMona(
    MonaDiary diary, {
    Rect? sharePositionOrigin,
  }) async =>
      _share(
        await writeForMona(diary),
        mimeType: 'application/json',
        sharePositionOrigin: sharePositionOrigin,
      );

  Future<bool> _share(
    File file, {
    required String mimeType,
    Rect? sharePositionOrigin,
  }) async {
    final result = await Share.shareXFiles(
      [XFile(file.path, mimeType: mimeType)],
      subject: basename(file.path),
      sharePositionOrigin: sharePositionOrigin,
    );

    return result.status == ShareResultStatus.success;
  }

  static Future<Uint8List?> pickFile({bool includeCsv = false}) async {
    const jsonGroup = XTypeGroup(
      label: 'JSON',
      extensions: ['json'],
      uniformTypeIdentifiers: ['public.json'],
    );
    const csvGroup = XTypeGroup(
      label: 'CSV',
      extensions: ['csv'],
      uniformTypeIdentifiers: ['public.comma-separated-values-text'],
    );
    const zipGroup = XTypeGroup(
      label: 'ZIP',
      extensions: ['zip'],
      uniformTypeIdentifiers: ['public.zip-archive'],
    );
    final file = await openFile(
      acceptedTypeGroups: isAndroid
          ? const []
          : [
              jsonGroup,
              zipGroup,
              if (includeCsv) csvGroup,
            ],
    );
    return file?.readAsBytes();
  }

  static Future<File?> pickBackup() async {
    final path = isAndroid
        ? await BackupFolder.pickFile()
        : (await openFile(acceptedTypeGroups: const [
            XTypeGroup(
              label: 'ZIP, JSON',
              extensions: ['zip', 'json'],
              uniformTypeIdentifiers: ['public.zip-archive', 'public.json'],
            ),
          ]))
            ?.path;
    return path == null ? null : File(path);
  }

  static BackupFile restorable(Uint8List file) =>
      _checked(BackupFile.parse(file));

  static BackupFile restorableIn(File file) => _checked(BackupFile.open(file));

  static BackupFile _checked(BackupFile? backup) {
    if (backup == null) throw FormatException(t.restoreNoBackup);
    if (!backup.isNikkis) throw FormatException(t.restoreIsMonaBackup);
    backup.checkNikkis();
    return backup;
  }

  Future<Map<StoredFile, String>> missingBesides(BackupFile backup) async {
    final names = backup.besides;
    if (names.isEmpty) return const {};
    final tables = await backup.read();
    final files =
        await FileStore.open(await AppDatabase.getInstance().database);
    final missing = <StoredFile, String>{};
    for (final file in _filesIn(tables['nikki_files']!)) {
      final name = names[file.fileName];
      if (name == null) continue;
      final there = files.on(file);
      if (there.existsSync() &&
          await FileStore.hashOf(there.path) == hashInName(name)) {
        continue;
      }
      missing[file] = name;
    }
    return missing;
  }

  Future<int> restore(
    BackupFile backup, {
    Map<StoredFile, String> besides = const {},
  }) async {
    final tables = await backup.read();
    final db = await AppDatabase.getInstance().database;
    final files = await FileStore.open(db);
    final folder = await _emptyFolder('restored');
    try {
      final fetched = <int, File>{};
      for (final MapEntry(key: file, value: uri) in besides.entries) {
        final copy = File(join(folder, file.fileName));
        try {
          await BackupFolder.read(uri, to: copy.path);
          final hash = hashInName(backup.besides[file.fileName]!);
          if (await FileStore.hashOf(copy.path) == hash) {
            fetched[file.id] = copy;
          }
        } on Exception {
          continue;
        }
      }
      await _replaceRows(db, tables, files, backup, fetched);
    } finally {
      Directory(folder).deleteSync(recursive: true);
      await files.sweep();
    }
    await _preferences.setDeviceSettings(backup.preferences);
    await _preferences.reload();
    return (await files.files())
        .where((it) => !files.on(it).existsSync())
        .length;
  }

  Future<void> _replaceRows(
    Database db,
    Map<String, List<Map<String, Object?>>> tables,
    FileStore files,
    BackupFile backup,
    Map<int, File> fetched,
  ) async {
    final attached = _filesIn(tables['nikki_files']!);
    await db.transaction((txn) async {
      for (final file in attached) {
        if (fetched[file.id] case final copy?) {
          await files.takeOver(file, copy);
        } else if (backup.contentOf(file) case final content?) {
          await files.write(file, content);
        }
      }
      final staying = await _photosStaying(txn, tables);
      await txn.execute('PRAGMA defer_foreign_keys = ON');
      final batch = txn.batch();
      tables.keys.forEach(batch.delete);
      for (final rows in [tables, staying]) {
        for (final MapEntry(key: table, value: rows) in rows.entries) {
          for (final row in rows) {
            batch.insert(table, row);
          }
        }
      }
      await batch.commit(noResult: true);

      final broken = await txn.rawQuery('PRAGMA foreign_key_check');
      if (broken.isNotEmpty) {
        throw FormatException(t.backupDamaged(error: broken.first));
      }
    });
  }

  Future<Map<String, List<Map<String, Object?>>>> _photosStaying(
    Transaction txn,
    Map<String, List<Map<String, Object?>>> tables,
  ) async {
    final people = {for (final row in tables['nikki_people']!) row['id']};
    final owners = await txn.query('nikki_owners',
        where: 'tableName = ?', whereArgs: ['nikki_photos']);
    final strangers = {
      for (final row in owners)
        if (!people.contains(row['person'])) row['rowId'],
    };
    final staying =
        (await _photosLeftOut(txn, settings: tables['nikki_settings']!))
            .difference(strangers);
    return {
      'nikki_photos': [
        for (final row in await txn.query('nikki_photos'))
          if (staying.contains(row['id'])) row,
      ],
      'nikki_files': [
        for (final row in await txn.query('nikki_files'))
          if (staying.contains(row['photoId'])) row,
      ],
      'nikki_owners': [
        for (final row in owners)
          if (staying.contains(row['rowId'])) row,
      ],
    };
  }

  List<StoredFile> _filesIn(List<Map<String, Object?>> rows) {
    try {
      return rows.map(StoredFile.fromMap).toList();
    } on Error {
      throw FormatException(t.backupDamaged(error: 'nikki_files'));
    }
  }
}
