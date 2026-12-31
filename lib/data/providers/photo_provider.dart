import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/photo.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/repository.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
class PhotoProvider extends ChangeNotifier {
  final Repository<Photo> _repository;
  FileStore? _fileStore;
  List<Photo> _photos = [];
  Map<int, File> _files = {};
  bool _isLoading = true;

  PhotoProvider({Database? db})
      : _repository = Repository(
          db: db,
          tableName: 'nikki_photos',
          toMap: (it) => it.toMap(),
          fromMap: Photo.fromMap,
        ) {
    fetchPhotos();
  }

  bool get isLoading => _isLoading;

  List<Photo> get photos => _photos;

  List<String> get poses => {for (final photo in _photos) photo.pose}.toList();

  Photo? photoById(int id) => _photos.firstWhereOrNull((it) => it.id == id);

  File? fileOf(Photo photo) => _files[photo.id];

  File? lastOf(String pose) =>
      _photos.where((it) => it.pose == pose).map(fileOf).nonNulls.firstOrNull;

  Future<void> fetchPhotos() async {
    final photos = await _repository.getAll();
    final store = await _store();
    final files = {
      for (final file in await store.files(holder: FileHolder.photo))
        if (store.on(file) case final content when content.existsSync())
          file.holderId: content,
    };
    _photos = photos.sorted((a, b) => b.compareTo(a));
    _files = files;
    _isLoading = false;
    notifyListeners();
  }

  Future<FileStore> _store() async {
    if (_fileStore case final store?) return store;
    final store = _fileStore = await FileStore.open(await _repository.database);
    final cache = await getTemporaryDirectory();
    for (final file in cache.listSync().whereType<File>()) {
      final name = basename(file.path);
      if (name.startsWith('CAP') && name.endsWith('.jpg')) file.deleteSync();
    }
    return store;
  }

  Future<bool> add(Photo photo, {required String path}) async {
    final file = await (await _store()).add(
      FileHolder.photo,
      photo.id,
      path: path,
      name: '',
      insertHolder: (txn) => _repository.insert(photo, txn: txn),
    );
    if (file != null) await fetchPhotos();
    return file != null;
  }

  Future<void> update(Photo photo) async {
    await _repository.update(photo, photo.id);
    await fetchPhotos();
  }

  Future<void> delete(Photo photo) async {
    await _repository.delete(photo.id);
    await _forgetFiles();
  }

  Future<void> deleteAll() async {
    final db = await _repository.database;
    await db.delete('nikki_photos', where: visibleRows('nikki_photos'));
    await _forgetFiles();
  }

  Future<void> _forgetFiles() async {
    try {
      await (await _store()).sweep();
    } finally {
      await fetchPhotos();
    }
  }
}
