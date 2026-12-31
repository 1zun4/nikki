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
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/distribution.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_file.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/file_store.dart';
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
    return db.transaction(_jsonOf);
  }

  Future<String> _jsonOf(Transaction txn) async {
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
      },
      'data': {
        for (final table in await diaryTables(txn))
          table: await txn.query(table),
      },
      'preferences': _preferences.deviceSettings,
    });
  }

  Future<File> writeBackup(String kind) async {
    final db = await AppDatabase.getInstance().database;
    final files = await FileStore.open(db);
    final folder =
        Directory(join((await getTemporaryDirectory()).path, 'backup_$kind'));
    if (folder.existsSync()) folder.deleteSync(recursive: true);
    folder.createSync();
    final path = join(folder.path, fileName(kind));
    await db.transaction((txn) async {
      final json = await _jsonOf(txn);
      final attached = {
        for (final row in await txn.query('nikki_files'))
          if (StoredFile.fromMap(row) case final file)
            file.fileName: files.on(file).path,
      };
      await writeBackupZip(path, json, attached);
    });
    return File(path);
  }

  static String fileName(String kind) {
    final ts =
        clock.now().toIso8601String().split('.').first.replaceAll(':', '-');
    return 'nikki_${kind}_$ts.zip';
  }

  Future<bool> exportData({Rect? sharePositionOrigin}) async {
    final file = await writeBackup('backup');
    final result = await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/zip')],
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

  static BackupFile restorable(Uint8List file) {
    final backup = BackupFile.parse(file);
    if (backup == null) throw FormatException(t.restoreNoBackup);
    if (!backup.isNikkis) throw FormatException(t.restoreIsMonaBackup);
    backup.checkNikkis();
    return backup;
  }

  Future<void> restore(BackupFile backup) async {
    final tables = await backup.read();
    final db = await AppDatabase.getInstance().database;
    final files = await FileStore.open(db);
    try {
      await _replaceRows(db, tables, files, backup);
    } finally {
      await files.sweep();
    }
    await _preferences.setDeviceSettings(backup.preferences);
    await _preferences.reload();
  }

  Future<void> _replaceRows(
    Database db,
    Map<String, List<Map<String, Object?>>> tables,
    FileStore files,
    BackupFile backup,
  ) async {
    final attached = _filesIn(tables['nikki_files']!);
    await db.transaction((txn) async {
      for (final file in attached) {
        if (backup.contentOf(file) case final content?) {
          await files.write(file, content);
        }
      }
      await txn.execute('PRAGMA defer_foreign_keys = ON');
      final batch = txn.batch();
      tables.keys.forEach(batch.delete);
      for (final MapEntry(key: table, value: rows) in tables.entries) {
        for (final row in rows) {
          batch.insert(table, row);
        }
      }
      await batch.commit(noResult: true);

      final broken = await txn.rawQuery('PRAGMA foreign_key_check');
      if (broken.isNotEmpty) {
        throw FormatException(t.backupDamaged(error: broken.first));
      }
    });
  }

  List<StoredFile> _filesIn(List<Map<String, Object?>> rows) {
    try {
      return rows.map(StoredFile.fromMap).toList();
    } on Error {
      throw FormatException(t.backupDamaged(error: 'nikki_files'));
    }
  }
}
