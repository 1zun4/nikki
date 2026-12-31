// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Thomas "Seremptos"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/owners.dart';
import 'package:sqflite/sqflite.dart';

/// @agent claude-opus-5-6
class Repository<T> {
  final Future<Database> _dbFuture;
  final String tableName;
  final Map<String, Object?> Function(T) toMap;
  final T Function(Map<String, Object?>) fromMap;

  Future<Database> get database => _dbFuture;

  Repository({
    Database? db,
    required this.tableName,
    required this.toMap,
    required this.fromMap,
  }) : _dbFuture =
            db != null ? Future.value(db) : AppDatabase.getInstance().database;

  Future<int> insert(T element) async {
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
    await setOwner(txn, tableName, id);
    return id;
  }

  Future<List<T>> getAll() async {
    final db = await _dbFuture;
    final result = await db.query(tableName, where: visibleRows(tableName));
    return result.map(fromMap).toList();
  }

  Future<void> update(T element, int id) async {
    final db = await _dbFuture;
    await db.update(
      tableName,
      toMap(element),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    final db = await _dbFuture;
    await db.delete(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
