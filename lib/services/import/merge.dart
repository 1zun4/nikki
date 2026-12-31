import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/services/db/mona_rows.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
enum MergeState { added, changed, deletedHere, present }

/// @agent claude-opus-5-6
class MergeRow {
  final IncomingRow _incoming;
  final int id;
  final String _hash;
  final String? _importedHash;
  final Map<String, Object?>? current;
  Map<String, Object?> values;
  MergeState state;

  MergeRow._(this._incoming, this.id, this._hash, this._importedHash,
      this.current, this.values, this.state);

  String get table => _incoming.table;

  bool get _isNews => _hash != _importedHash;

  List<String> get differences => _differences(values, current ?? const {});
}

/// @agent claude-opus-5-6
class Merge {
  final Database _db;
  final String _source;
  final Map<RowLink, MergeRow> _rows = {};
  final Map<int, Decimal> _unexplainedStock = {};

  Merge._(this._db, this._source);

  Iterable<MergeRow> get rows => _rows.values;

  static Future<Merge> prepare(
      Database db, String source, List<IncomingRow> incoming) async {
    final merge = Merge._(db, source);
    final imported = {
      for (final row in await db.query(
        'nikki_imported_rows',
        where: 'source = ? AND person = ?',
        whereArgs: [source, selectedPerson],
      ))
        RowLink(row['tableName'] as String, row['key'] as String): row,
    };
    final diary = {
      for (final table in {for (final row in incoming) row.table})
        table: (
          rows: {
            for (final row in await db.query(table))
              row['id'] as int: asMonaWrites(table, row),
          },
          visible: {
            for (final row in await db.query(table,
                columns: ['id'], where: visibleRows(table)))
              row['id'],
          },
        ),
    };

    for (final row in incoming) {
      final (:rows, :visible) = diary[row.table]!;
      final known = imported[row.link];
      final id = known?['rowId'] as int? ?? merge._newId(row, rows, visible);
      final hash = _contentHash(merge._values(row, id, (_) => true));
      final values = merge._values(
          row, id, (target) => target.state != MergeState.deletedHere);
      final current = rows[id];
      final importedHash = known?['contentHash'] as String?;
      merge._rows[row.link] = MergeRow._(
        row,
        id,
        hash,
        importedHash,
        current,
        values,
        switch (current) {
          null when known == null => MergeState.added,
          null => MergeState.deletedHere,
          _
              when hash == importedHash ||
                  _differences(values, current).isEmpty =>
            MergeState.present,
          _ => MergeState.changed,
        },
      );
    }
    await merge._compareStock();
    return merge;
  }

  Future<void> apply(
      Set<MergeRow> ticked, PreferencesService preferences) async {
    final written = {
      for (final row in rows)
        if (row.state == MergeState.added || ticked.contains(row)) row,
    };

    await _db.transaction((txn) async {
      final drawnBefore = await _drawn(txn);
      for (final row in rows) {
        final isWritten = written.contains(row);
        if (isWritten) {
          await _write(
            txn,
            row,
            (target) =>
                target.state != MergeState.deletedHere ||
                ticked.contains(target),
          );
        } else if (row.state != MergeState.present || !row._isNews) {
          continue;
        }
        await _remember(txn, row);
      }
      await _settleStock(txn, drawnBefore, {
        for (final row in written)
          if (row.table == 'supply_items') row.id,
      });
    });

    await preferences.addPlacements([
      for (final row in written)
        if (row.table == 'medication_intakes')
          ...MedicationIntakeMapper.fromMap(row.values).placements,
    ]);
    for (final molecule in {for (final row in written) row.values['molecule']}
        .whereType<String>()) {
      await preferences
          .addCustomMolecule(MoleculeMapper.fromMap(jsonDecode(molecule)));
    }
  }

  int _newId(IncomingRow row, Map<int, Map<String, Object?>> diary,
      Set<Object?> visible) {
    if (row.describes case final link?) return _rows[link]!.id;
    final own = row.id;
    if (own != null) {
      final taken = diary[own];
      final isUnique = isCreationTime(own);
      if (taken == null
          ? isUnique
          : visible.contains(own) &&
              (isUnique ||
                  _differences(_values(row, own, (_) => true), taken)
                      .isEmpty)) {
        return own;
      }
    }
    return idFor('$_source/$selectedPerson/${row.table}', row.key);
  }

  Map<String, Object?> _values(
      IncomingRow row, int id, bool Function(MergeRow target) kept) {
    int? idOf(RowLink link) {
      final target = _rows[link]!;
      return kept(target) ? target.id : null;
    }

    return asMonaWrites(row.table, {
      'id': id,
      for (final MapEntry(key: column, :value) in row.values.entries)
        column: switch (value) {
          final RowLink link => idOf(link),
          final List<Object?> list => jsonEncode([
              for (final item in list)
                if (item is! RowLink)
                  item
                else if (idOf(item) case final id?)
                  id,
            ]),
          _ => value,
        },
    });
  }

  Future<void> _write(Transaction txn, MergeRow row,
      bool Function(MergeRow target) kept) async {
    final values = _values(row._incoming, row.id, kept);
    if (row.current == null) {
      await txn.insert(row.table, values);
      await setOwner(txn, row.table, row.id);
    } else {
      await txn.update(row.table, values, where: 'id = ?', whereArgs: [row.id]);
    }
  }

  Future<void> _remember(Transaction txn, MergeRow row) async {
    final key = row._incoming.key;
    await txn.insert(
      'nikki_imported_rows',
      {
        'id': idFor('nikki_imported_rows',
            '$_source/$selectedPerson/${row.table}/$key'),
        'source': _source,
        'person': selectedPerson,
        'tableName': row.table,
        'key': key,
        'rowId': row.id,
        'contentHash': row._hash,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    if (row.table != 'supply_items') return;
    final adjustment = _adjustmentId(row.id);
    await txn.delete('nikki_supply_adjustments',
        where: 'id = ?', whereArgs: [adjustment]);
    if (_unexplainedStock[row.id] == Decimal.zero) return;
    await txn.insert('nikki_supply_adjustments', {
      'id': adjustment,
      'supplyItemId': row.id,
      'change': '${_unexplainedStock[row.id]}',
      'reason': 'import',
      'dateTime': clock.now().toUtc().toIso8601String(),
    });
  }

  Future<void> _compareStock() async {
    final supplies = {
      for (final row in rows)
        if (row.table == 'supply_items')
          row: SupplyItemMapper.fromMap(row.values),
    };
    if (supplies.isEmpty) return;

    Iterable<MedicationIntake> intakes(bool Function(MergeRow row) test) => rows
        .where((row) => row.table == 'medication_intakes' && test(row))
        .map((row) => MedicationIntakeMapper.fromMap(row.values));
    final drawnInFile = drawnFrom(supplies.values, intakes((_) => true));
    final drawnByNew = drawnFrom(
        supplies.values, intakes((row) => row.state == MergeState.added));
    final drawn = await _drawn(_db);

    for (final MapEntry(key: row, value: item) in supplies.entries) {
      final rest = _unexplained(item, drawnInFile);
      _unexplainedStock[item.id] = rest;
      if (row.state != MergeState.changed) continue;

      final (:own, :others) = await _adjustments(_db, item.id);
      final restBefore = row._importedHash == null
          ? _unexplained(SupplyItemMapper.fromMap(row.current!), drawn)
          : own;
      if (rest == restBefore &&
          row.differences.every(const {'usedDose', 'amount'}.contains)) {
        row.state = MergeState.present;
      } else {
        row.values = item
            .withLeft(item.startedWith +
                rest +
                others -
                (drawn[item.id] ?? Decimal.zero) -
                (drawnByNew[item.id] ?? Decimal.zero))
            .toMap();
      }
    }
  }

  Decimal _unexplained(SupplyItem item, Map<int, Decimal> drawn) =>
      item.left - item.startedWith + (drawn[item.id] ?? Decimal.zero);

  Future<void> _settleStock(
      Transaction txn, Map<int, Decimal> drawnBefore, Set<int> written) async {
    final drawnAfter = await _drawn(txn);
    for (final row in await txn.query('supply_items')) {
      final item = SupplyItemMapper.fromMap(row);
      final before = drawnBefore[item.id] ?? Decimal.zero;
      final after = drawnAfter[item.id] ?? Decimal.zero;
      final Decimal left;
      if (written.contains(item.id)) {
        final (:own, :others) = await _adjustments(txn, item.id);
        left = item.startedWith + own + others - after;
      } else if (after != before) {
        left = item.left + before - after;
      } else {
        continue;
      }
      await txn.update('supply_items', item.withLeft(left).toMap(),
          where: 'id = ?', whereArgs: [item.id]);
    }
  }

  Future<Map<int, Decimal>> _drawn(DatabaseExecutor db) async => drawnFrom(
        (await db.query('supply_items')).map(SupplyItemMapper.fromMap),
        (await db.query('medication_intakes'))
            .map(MedicationIntakeMapper.fromMap),
      );

  int _adjustmentId(int supplyItemId) =>
      idFor('nikki_supply_adjustments', '$_source/$supplyItemId');

  Future<({Decimal own, Decimal others})> _adjustments(
      DatabaseExecutor db, int supplyItemId) async {
    final changes = {
      for (final row in await db.query(
        'nikki_supply_adjustments',
        where: 'supplyItemId = ?',
        whereArgs: [supplyItemId],
      ))
        row['id'] as int: Decimal.parse(row['change'] as String),
    };
    return (
      own: changes.remove(_adjustmentId(supplyItemId)) ?? Decimal.zero,
      others: changes.values.fold(Decimal.zero, (sum, change) => sum + change),
    );
  }
}

/// @agent claude-opus-5-6
List<String> _differences(
        Map<String, Object?> values, Map<String, Object?> current) =>
    [
      for (final MapEntry(key: column, :value) in values.entries)
        if (value != current[column]) column,
    ];

/// @agent claude-opus-5-6
String _contentHash(Map<String, Object?> values) {
  final filled = [
    for (final column in values.keys.toList()..sort())
      if (values[column] case final value? when column != 'id') [column, value],
  ];
  return '${sha256.convert(utf8.encode(jsonEncode(filled)))}';
}
