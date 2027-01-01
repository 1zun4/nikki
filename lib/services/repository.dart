// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Thomas "Seremptos"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:mona/data/model/person.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/owners.dart';
import 'package:sqflite/sqflite.dart';

/// @agent claude-opus-5-6
class Repository<T> {
  final Future<Database> _dbFuture;
  final String tableName;
  final Map<String, Object?> Function(T) toMap;
  final T? Function(Map<String, Object?>) fromMap;
  final int person;

  Future<Database> get database => _dbFuture;

  Repository({
    Database? db,
    required this.tableName,
    required this.toMap,
    required this.fromMap,
    this.person = yourself,
  }) : _dbFuture =
            db != null ? Future.value(db) : AppDatabase.getInstance().database;

  Future<int> insert(T element, {Transaction? txn}) async {
    if (txn != null) return await _insertIn(txn, element);
    final db = await _dbFuture;
    return await db.transaction((txn) => _insertIn(txn, element));
  }

  Future<void> insertAll(List<T> elements) async {
    final db = await _dbFuture;
    await db.transaction((txn) async {
      for (final element in elements) {
        await _insertIn(txn, element);
      }
    });
  }

  Future<int> _insertIn(Transaction txn, T element) async {
    final id = await txn.insert(
      tableName,
      toMap(element),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await setOwner(txn, tableName, id, person: person);
    return id;
  }

  Future<List<T>> getAll() async {
    final db = await _dbFuture;
    final result = await db.query(
      tableName,
      where: visibleRows(tableName, person: person),
    );
    return [
      for (final row in result)
        if (fromMap(row) case final element?) element,
    ];
  }

  Future<void> update(T element, int id, {Transaction? txn}) async {
    final DatabaseExecutor db = txn ?? await _dbFuture;
    await db.update(
      tableName,
      toMap(element),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id, {Transaction? txn}) async {
    final DatabaseExecutor db = txn ?? await _dbFuture;
    await db.delete(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// @agent gemini-4-neon
  Future<void> saveChanges({
    Iterable<T> insert = const [],
    Iterable<(int, T)> update = const [],
    Iterable<int> deleteIds = const [],
  }) async {
    final db = await _dbFuture;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in deleteIds) {
        batch.delete(tableName, where: 'id = ?', whereArgs: [id]);
      }
      for (final (id, element) in update) {
        batch.update(tableName, toMap(element),
            where: 'id = ?', whereArgs: [id]);
      }
      for (final element in insert) {
        final map = toMap(element);
        batch.insert(tableName, map,
            conflictAlgorithm: ConflictAlgorithm.replace);
        if (map['id'] case final int id) {
          batchSetOwner(batch, tableName, id, person: person);
        }
      }
      await batch.commit(noResult: true);
    });
  }
}
