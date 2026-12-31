import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

const _measurements = 'nikki_measurements';
const _meals = 'nikki_meals';
const _readings = 'readings';

/// @agent claude-opus-5-6
String contentOf(Object? content) =>
    '${sha256.convert(utf8.encode(jsonEncode(content)))}';

/// @agent claude-opus-5-6
class FetchedDay {
  final String day;
  final Set<MeasurementKind> kinds;
  final List<Measurement> measurements;
  final String? measured;
  final List<Meal> meals;
  final String? eaten;

  const FetchedDay(
    this.day, {
    this.kinds = const {},
    this.measurements = const [],
    this.measured,
    this.meals = const [],
    this.eaten,
  });
}

/// @agent claude-opus-5-6
class FetchedDays {
  final Database _db;
  final String _source;
  bool _isStopped = false;

  FetchedDays(this._db, this._source);

  bool get isStopped => _isStopped;

  void stop() => _isStopped = true;

  Future<Map<String, String>> measured() => _contents(_measurements);

  Future<Map<String, String>> eaten() => _contents(_meals);

  Future<Map<String, String>> readings() => _contents(_readings);

  Future<void> rememberReadings(Map<String, String> readings) async {
    if (_isStopped) throw AppProblem.signedOut;
    final batch = _db.batch();
    for (final MapEntry(key: name, value: content) in readings.entries) {
      _remember(batch, _readings, name, content);
    }
    try {
      await batch.commit(noResult: true);
    } on DatabaseException {
      throw AppProblem.notStored;
    }
  }

  Future<Map<int, DateTime>> weighInTimes() async => {
        for (final row in await _db.query(
          _measurements,
          columns: ['key', 'time'],
          where: "source IN (?, 'manual') AND key IS NOT NULL "
              'AND ${_yours(_measurements)}',
          whereArgs: [_source],
          orderBy: "source = 'manual' DESC",
        ))
          if (int.tryParse('${row['key']}'.split('/').first)
              case final seconds?)
            seconds: DateTime.parse(row['time'] as String),
      };

  Future<Map<String, Food>> foods() async => {
        for (final row in await _db
            .query('nikki_foods', where: 'source = ?', whereArgs: [_source]))
          row['key'] as String: Food.fromMap(row),
      };

  Future<void> store(List<FetchedDay> days,
      {Iterable<Food> foods = const []}) async {
    if (_isStopped) throw AppProblem.signedOut;
    try {
      await _db.transaction((txn) async {
        final corrected = {
          for (final row in await txn.query(
            _measurements,
            columns: ['key'],
            where: "source = 'manual' AND key IS NOT NULL "
                'AND ${_yours(_measurements)}',
          ))
            row['key'],
        };
        final remembered = await _remembered(txn, _measurements);
        final incoming = {
          for (final day in days)
            for (final it in day.measurements) _idOf(_measurements, it.key!),
        };
        final brought = {
          for (final day in remembered.values)
            for (final id in day.ids)
              if (incoming.contains(id)) id,
        };
        final stored = await _kindsOf(txn, {
          ...brought,
          for (final day in days) ...?remembered[day.day]?.ids,
        });
        final deleted = brought.difference({...stored.keys});
        final batch = txn.batch();
        for (final food in foods) {
          batch.insert('nikki_foods', food.toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
        for (final day in days) {
          if (day.measured case final content?) {
            final earlier = remembered[day.day]?.ids ?? const <int>[];
            batch.delete(
              _measurements,
              where: 'kind IN (${[for (final _ in day.kinds) '?'].join(', ')}) '
                  'AND time >= ? AND time < ? AND source = ? '
                  'AND ${_yours(_measurements)}',
              whereArgs: [
                for (final kind in day.kinds) kind.dbName,
                day.day,
                '${day.day}U',
                _source,
              ],
            );
            for (final it in day.measurements) {
              if (corrected.contains(it.key) ||
                  deleted.contains(_idOf(_measurements, it.key!))) {
                continue;
              }
              _insert(batch, _measurements, it.key!, it.toMap());
            }
            _remember(batch, _measurements, day.day, content, {
              for (final id in earlier)
                if (!day.kinds.contains(stored[id])) id,
              for (final it in day.measurements) _idOf(_measurements, it.key!),
            });
          }
          if (day.eaten case final content?) {
            batch.delete(
              _meals,
              where: 'day = ? AND source = ? AND ${_yours(_meals)}',
              whereArgs: [day.day, _source],
            );
            for (final it in day.meals) {
              _insert(batch, _meals, it.key, it.toMap());
            }
            _remember(batch, _meals, day.day, content);
          }
        }
        await batch.commit(noResult: true);
      });
    } on DatabaseException {
      throw AppProblem.notStored;
    }
  }

  Future<void> forget({required bool withData}) => _db.transaction((txn) async {
        await txn.delete('nikki_imported_rows',
            where: 'source = ? AND person = ?', whereArgs: [_source, yourself]);
        if (!withData) return;
        for (final table in [_measurements, _meals]) {
          await txn.delete(table,
              where: 'source = ? AND ${_yours(table)}', whereArgs: [_source]);
        }
        await txn.delete('nikki_foods',
            where: 'source = ? AND NOT EXISTS (SELECT 1 FROM nikki_meals '
                'WHERE nikki_meals.source = nikki_foods.source '
                'AND nikki_meals.food = nikki_foods.key)',
            whereArgs: [_source]);
      });

  Future<Map<int, MeasurementKind?>> _kindsOf(
          DatabaseExecutor db, Set<int> ids) async =>
      {
        for (final some in ids.slices(500))
          for (final row in await db.query(
            _measurements,
            columns: ['id', 'kind'],
            where: 'id IN (${some.join(', ')})',
          ))
            row['id'] as int: MeasurementKind.fromDbName(row['kind'] as String),
      };

  Future<Map<String, String>> _contents(String table) async =>
      (await _remembered(_db, table))
          .map((day, it) => MapEntry(day, it.content));

  Future<Map<String, ({String content, List<int> ids})>> _remembered(
          DatabaseExecutor db, String table) async =>
      {
        for (final row in await db.query(
          'nikki_imported_rows',
          columns: ['key', 'contentHash'],
          where: 'source = ? AND person = ? AND tableName = ?',
          whereArgs: [_source, yourself, table],
        ))
          if ((row['contentHash'] as String).split(' ')
              case [final content, ...final ids])
            row['key'] as String: (
              content: content,
              ids: [...ids.map(int.parse)],
            ),
      };

  String _yours(String table) => visibleRows(table, person: yourself);

  int _idOf(String table, String key) =>
      idFor('$_source/$yourself/$table', key);

  void _insert(
          Batch batch, String table, String key, Map<String, Object?> row) =>
      batch.insert(
        table,
        {...row, 'id': _idOf(table, key)},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

  void _remember(Batch batch, String table, String day, String content,
      [Set<int> ids = const {}]) {
    final id = idFor('nikki_imported_rows', '$_source/$yourself/$table/$day');
    batch.insert(
      'nikki_imported_rows',
      {
        'id': id,
        'source': _source,
        'person': yourself,
        'tableName': table,
        'key': day,
        'rowId': id,
        'contentHash': [content, ...ids].join(' '),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
