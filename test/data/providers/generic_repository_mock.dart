// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:mockito/mockito.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/repository.dart';
import 'package:sqflite/sqlite_api.dart';

class GenericRepositoryMock<T extends dynamic> extends Mock
    implements Repository<T> {
  final List<T> _items = [];

  List<T> get items => _items;

  /// @agent claude-opus-5-6
  @override
  int get person => yourself;

  /// @agent claude-opus-5-6
  @override
  Future<Database> get database => AppDatabase.getInstance().database;

  @override
  Future<int> insert(T item, {Transaction? txn}) async {
    _items.add(item);
    return (item as dynamic).id;
  }

  @override
  Future<void> update(T item, int id, {Transaction? txn}) async {
    final index = _items.indexWhere((i) => (i as dynamic).id == id);
    if (index != -1) _items[index] = item;
  }

  @override
  Future<void> delete(int id, {Transaction? txn}) async {
    _items.removeWhere((i) => (i as dynamic).id == id);
  }

  @override
  Future<List<T>> getAll() async {
    return List.from(_items);
  }
}
