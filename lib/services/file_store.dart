import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/util/ids.dart';
import 'package:mona/util/photo_location.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
class FileStore {
  final Database _db;
  final Directory folder;

  const FileStore(this._db, this.folder);

  static Future<FileStore> open(Database db) async => FileStore(
        db,
        Directory(join((await getApplicationSupportDirectory()).path, 'files')),
      );

  File on(StoredFile file) => File(join(folder.path, file.fileName));

  Future<List<StoredFile>> files() async => [
        for (final row in await _db.query('nikki_files', orderBy: 'id'))
          StoredFile.fromMap(row),
      ];

  Future<StoredFile?> add(
    FileHolder holder,
    int holderId, {
    required String path,
    required String name,
  }) async {
    final source = File(path);
    final start = await source.openRead(0, 16).expand((it) => it).toList();
    final type = StoredFileType.of(Uint8List.fromList(start));
    if (type == null) return null;
    final file = StoredFile(
      id: randomId(),
      holder: holder,
      holderId: holderId,
      name: name,
      type: type,
      addedOn: Date.today(),
    );
    final copy = on(file);
    try {
      await _db.transaction((txn) async {
        await folder.create(recursive: true);
        await _copy(path, copy.path, type);
        await txn.insert('nikki_files', file.toMap());
      });
    } catch (_) {
      if (copy.existsSync()) copy.deleteSync();
      rethrow;
    }
    return file;
  }

  static Future<void> _copy(String from, String to, StoredFileType type) =>
      Isolate.run(() {
        if (!type.isPhoto) {
          File(from).copySync(to);
          return;
        }
        final photo = File(from).readAsBytesSync();
        eraseLocation(photo);
        File(to).writeAsBytesSync(photo, flush: true);
      });

  Future<void> write(StoredFile file, Uint8List content) async {
    await folder.create(recursive: true);
    final part = File('${on(file).path}.part');
    await part.writeAsBytes(content, flush: true);
    await part.rename(on(file).path);
  }

  Future<void> delete(StoredFile file) async {
    await _db.delete('nikki_files', where: 'id = ?', whereArgs: [file.id]);
    await sweep();
  }

  Future<void> sweep() => _db.transaction((txn) async {
        if (!folder.existsSync()) return;
        final kept = {
          for (final row in await txn.query('nikki_files'))
            StoredFile.fromMap(row).fileName,
        };
        for (final file in folder.listSync().whereType<File>()) {
          if (!kept.contains(basename(file.path))) file.deleteSync();
        }
      });
}
