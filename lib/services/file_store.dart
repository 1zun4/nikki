import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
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

  Future<List<StoredFile>> files({FileHolder? holder}) async => [
        for (final row in await _db.query(
          'nikki_files',
          where: holder == null ? null : '${holder.column} IS NOT NULL',
          orderBy: 'id',
        ))
          StoredFile.fromMap(row),
      ];

  Future<StoredFile?> add(
    FileHolder holder,
    int holderId, {
    required String path,
    required String name,
    Future<void> Function(Transaction txn)? insertHolder,
  }) async {
    final read = await _read(path, holder);
    if (read == null) return null;
    final (type, content) = read;
    final file = StoredFile(
      id: randomId(),
      holder: holder,
      holderId: holderId,
      name: name,
      type: type,
      addedOn: Date.today(),
      hash: await _hash(content),
    );
    try {
      await _db.transaction((txn) async {
        await insertHolder?.call(txn);
        await write(file, content);
        await txn.insert('nikki_files', file.toMap());
      });
    } catch (_) {
      for (final left in [on(file), _part(file)]) {
        if (left.existsSync()) left.deleteSync();
      }
      rethrow;
    }
    return file;
  }

  static Future<(StoredFileType, Uint8List)?> _read(
    String path,
    FileHolder holder,
  ) async {
    final start = await File(path).openRead(0, 16).expand((it) => it).toList();
    final type = StoredFileType.of(Uint8List.fromList(start));
    if (type == null) return null;
    if (holder != FileHolder.photo) {
      return (type, await _withoutLocation(path, type));
    }
    if (!type.isPhoto) return null;
    if (type == StoredFileType.jpg) {
      final photo = await _withoutMetadata(path);
      if (photo != null) return (type, photo);
    }
    final photo = await redrawn(await File(path).readAsBytes());
    return photo == null ? null : (StoredFileType.png, photo);
  }

  static Future<Uint8List> _withoutLocation(String path, StoredFileType type) =>
      Isolate.run(() {
        final content = File(path).readAsBytesSync();
        if (type.isPhoto) eraseLocation(content);
        return content;
      });

  static Future<Uint8List?> _withoutMetadata(String path) =>
      Isolate.run(() => withoutMetadata(File(path).readAsBytesSync()));

  static Future<String> _hash(Uint8List content) =>
      Isolate.run(() => '${sha256.convert(content)}');

  static Future<void> deletePicked(String path) async {
    final cache = (await getTemporaryDirectory()).path;
    final file = File(path);
    if (isWithin(cache, path) && file.existsSync()) await file.delete();
  }

  static final _copies = RegExp(r'^(CAP.*\.jpg$|picked_backup$|share_plus$'
      r'|backup_(backup|daily|restored|for_mona)$'
      r'|[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12})');

  static Future<void> deleteCopies() async {
    final cache = await getTemporaryDirectory();
    try {
      for (final left in cache.listSync()) {
        if (_copies.hasMatch(basename(left.path))) {
          left.deleteSync(recursive: true);
        }
      }
    } on FileSystemException {
      return;
    }
  }

  Future<void> hashFiles() async {
    for (final file in await files()) {
      final path = on(file).path;
      if (file.hash != null || !File(path).existsSync()) continue;
      await _db.update('nikki_files', {'hash': await hashOf(path)},
          where: 'id = ?', whereArgs: [file.id]);
    }
  }

  static Future<String> hashOf(String path) => Isolate.run(
      () async => '${await sha256.bind(File(path).openRead()).first}');

  File _part(StoredFile file) => File('${on(file).path}.part');

  Future<void> write(StoredFile file, Uint8List content) async {
    await folder.create(recursive: true);
    final part = _part(file);
    await part.writeAsBytes(content, flush: true);
    await part.rename(on(file).path);
  }

  Future<void> takeOver(StoredFile file, File copy) async {
    await folder.create(recursive: true);
    await copy.rename(on(file).path);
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
