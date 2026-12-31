import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/services/db/mona_rows.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

const _stockColumns = {'usedDose', 'amount'};
const _monaMoleculeTables = {
  'medication_schedules',
  'supply_items',
  'medication_intakes',
};

/// @agent claude-opus-5-6
enum MergeState { added, changed, deletedHere, present }

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class MergeRow {
  final IncomingRow _incoming;
  final int id;
  final String _hash;
  final String? _importedHash;
  final Map<String, Object?>? current;
  final Map<String, Object?> _fullValues;
  final List<MergeRow> _requiredParents;
  final bool followsParent;
  Map<String, Object?> values;
  MergeState state;

  MergeRow._(
    this._incoming,
    this.id,
    this._hash,
    this._importedHash,
    this.current,
    this._fullValues,
    this._requiredParents,
    this.followsParent,
    this.values,
    this.state,
  );

  String get table => _incoming.table;

  RowLink get link => _incoming.link;

  bool get _isNews => _hash != _importedHash;

  List<String> get differences => _differences(values, current ?? const {});
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class Merge {
  final Database _db;
  final String _source;
  final Map<RowLink, MergeRow> _rows = {};
  final Map<int, Decimal> _unexplainedStock = {};
  final Set<int> _hadImportedSupply = {};

  Merge._(this._db, this._source);

  Iterable<MergeRow> get rows => _rows.values;

  static Future<Merge> prepare(
      Database db, String source, List<IncomingRow> incoming) async {
    await recordUnexplainedStock(db);
    final merge = Merge._(db, source);
    final imported = {
      for (final row in await db.query(
        'nikki_imported_rows',
        where: 'source = ? AND person = ?',
        whereArgs: [source, selectedPerson],
      ))
        RowLink(row['tableName'] as String, row['key'] as String): row,
    };
    final tables = {for (final row in incoming) row.table};
    final diary = {
      for (final table in tables)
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
          notNull: {
            for (final col in await db.rawQuery('PRAGMA table_info($table)'))
              if (col['notnull'] == 1) col['name'] as String,
          },
        ),
    };

    final sortedKeysByTable = <String, List<String>>{};
    var processed = 0;
    for (final row in incoming) {
      if (merge._rows.containsKey(row.link)) {
        throw FormatException('duplicate key: ${row.table}/${row.key}');
      }
      final (:rows, :visible, :notNull) = diary[row.table]!;
      final requiredParents = merge._requiredParents(row, notNull);
      final known = imported[row.link];
      final id = known?['rowId'] as int? ?? merge._newId(row, rows, visible);
      final fullValues = merge._values(row, id, (_) => true);
      final hasDeletedTarget = merge._hasDeletedTarget(row);
      final values = hasDeletedTarget
          ? merge._values(
              row, id, (target) => target.state != MergeState.deletedHere)
          : fullValues;
      final cachedKeys = sortedKeysByTable[row.table];
      final sortedKeys = cachedKeys != null &&
              cachedKeys.length == fullValues.length
          ? cachedKeys
          : (sortedKeysByTable[row.table] = fullValues.keys.toList()..sort());
      final hash = _contentHash(row.table, fullValues, sortedKeys: sortedKeys);
      final current = rows[id];
      final importedHash = known?['contentHash'] as String?;
      final baseDiffs = current == null
          ? const <String>[]
          : _differences(
              values,
              current,
              ignore: row.table == 'supply_items' ? _stockColumns : const {},
            );
      final state = switch (current) {
        null when known == null => MergeState.added,
        null => MergeState.deletedHere,
        _ when hash == importedHash || baseDiffs.isEmpty => MergeState.present,
        _ => MergeState.changed,
      };
      final followsParent = requiredParents.any(
        (p) => p.state == MergeState.deletedHere || p.followsParent,
      );
      merge._rows[row.link] = MergeRow._(
        row,
        id,
        hash,
        importedHash,
        current,
        fullValues,
        requiredParents,
        followsParent,
        values,
        state,
      );
      if (++processed % 500 == 0) await Future<void>.delayed(Duration.zero);
    }
    await merge._compareStock();
    return merge;
  }

  Future<void> apply(
    Set<MergeRow> ticked,
    PreferencesService preferences, {
    Date? hrtStart,
    bool updateHrtStart = false,
    TimeOfDay? dayStart,
  }) async {
    final written = <MergeRow>{};
    for (final row in rows) {
      final parentsReady = row._requiredParents.every(
        (p) => p.current != null || written.contains(p),
      );
      if (!parentsReady) continue;
      if (row.state == MergeState.added || ticked.contains(row)) {
        written.add(row);
      }
    }
    final restored = {
      for (final row in written)
        if (row.state == MergeState.deletedHere) row.link,
    };

    await _db.transaction((txn) async {
      final batch = txn.batch();
      final touchedSupplies = <int>{};
      final now = clock.now().toUtc().toIso8601String();
      final placements = <Placement>[];
      final molecules = <Molecule>[];
      final seenPlacements = <String>{};
      final seenMolecules = <String>{};
      final seenConsumables = <String>{};
      final newRows = <String, List<Map<String, Object?>>>{};
      final newOwners = <(String, int)>[];
      final updates = <(String, Map<String, Object?>, int)>[];
      final writtenSupplies = <int>[];
      final remembered = <Map<String, Object?>>[];

      for (final row in rows) {
        if (written.contains(row)) {
          final values = restored.isNotEmpty && _hasDeletedTarget(row._incoming)
              ? _values(
                  row._incoming,
                  row.id,
                  (target) =>
                      target.current != null || written.contains(target),
                )
              : row.values;
          if (row.current == null) {
            (newRows[row.table] ??= []).add(values);
            newOwners.add((row.table, row.id));
          } else {
            updates.add((row.table, values, row.id));
          }
          remembered.add(_rememberRow(row));
          if (row.table == 'supply_items') {
            touchedSupplies.add(row.id);
            writtenSupplies.add(row.id);
          } else if (row.table == 'medication_intakes') {
            _collectSupplyIds(row.current, touchedSupplies, seenConsumables);
            _collectSupplyIds(values, touchedSupplies, seenConsumables);
            if (values['placements'] case final String raw
                when raw != '[]' && seenPlacements.add(raw)) {
              for (final it in jsonDecode(raw) as List) {
                placements.add(PlacementMapper.fromMap(it));
              }
            }
          }
          if (_monaMoleculeTables.contains(row.table)) {
            if (values['molecule'] case final String raw
                when seenMolecules.add(raw)) {
              molecules.add(MoleculeMapper.fromMap(jsonDecode(raw)));
            }
          }
        } else {
          if (row.current != null && restored.isNotEmpty) {
            final relinked = _relinkPatch(row, restored);
            if (relinked.isNotEmpty) {
              updates.add((row.table, relinked, row.id));
              if (row.table == 'medication_intakes' &&
                  relinked['medicationSupplyItemId'] is int) {
                touchedSupplies.add(relinked['medicationSupplyItemId'] as int);
              }
            }
          }
          if (row.state == MergeState.present && row._isNews) {
            remembered.add(_rememberRow(row));
          }
        }
      }

      for (final MapEntry(key: table, value: tableRows) in newRows.entries) {
        if (table != 'nikki_supply_adjustments') {
          _batchInsertMany(batch, table, tableRows);
        }
      }
      for (final (table, values, id) in updates) {
        batch.update(table, values, where: 'id = ?', whereArgs: [id]);
      }
      for (final (table, id) in newOwners) {
        batchSetOwner(batch, table, id);
      }
      for (final id in writtenSupplies) {
        _batchAdjustment(batch, id, now);
      }
      if (newRows['nikki_supply_adjustments'] case final adjustments?) {
        _batchInsertMany(batch, 'nikki_supply_adjustments', adjustments);
      }
      _batchInsertMany(batch, 'nikki_imported_rows', remembered, replace: true);

      preferences.batchSaveImported(
        batch,
        placements: placements,
        molecules: molecules,
        hrtStart: hrtStart,
        updateHrtStart: updateHrtStart,
        dayStart: dayStart,
      );
      await batch.commit(noResult: true);
      await settleStock(txn, touchedSupplies);
    });

    await preferences.reload(person: selectedPerson);
  }

  List<MergeRow> _requiredParents(IncomingRow row, Set<String> notNull) {
    final parents = <MergeRow>[];
    MergeRow find(RowLink link) {
      final target = _rows[link];
      if (target == null) {
        throw FormatException('missing link: ${link.table}/${link.key}');
      }
      return target;
    }

    if (row.describes case final link?) parents.add(find(link));
    for (final MapEntry(key: column, :value) in row.values.entries) {
      if (value is RowLink) {
        final target = find(value);
        if (notNull.contains(column)) parents.add(target);
      } else if (value is List<Object?>) {
        for (final item in value) {
          if (item is RowLink) find(item);
        }
      }
    }
    return parents;
  }

  bool _hasDeletedTarget(IncomingRow row) {
    for (final value in row.values.values) {
      if (value is RowLink && _rows[value]!.state == MergeState.deletedHere) {
        return true;
      }
      if (value is List<Object?>) {
        for (final item in value) {
          if (item is RowLink && _rows[item]!.state == MergeState.deletedHere) {
            return true;
          }
        }
      }
    }
    return false;
  }

  Map<String, Object?> _relinkPatch(MergeRow row, Set<RowLink> restored) {
    final patch = <String, Object?>{};
    for (final MapEntry(key: column, :value) in row._incoming.values.entries) {
      if (value is RowLink &&
          restored.contains(value) &&
          row.current![column] == null) {
        patch[column] = _rows[value]!.id;
      }
    }
    return patch;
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
                  _differences(_values(row, own, (_) => true), taken,
                          ignore: row.table == 'supply_items'
                              ? _stockColumns
                              : const {})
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

    final map = <String, Object?>{
      'id': id,
      for (final MapEntry(key: column, :value) in row.values.entries)
        column: switch (value) {
          final RowLink link => idOf(link),
          final List<Object?> list => list.isEmpty
              ? '[]'
              : jsonEncode([
                  for (final item in list)
                    if (item is! RowLink)
                      item
                    else if (idOf(item) case final id?)
                      id,
                ]),
          _ => value,
        },
    };
    return row.normalized ? map : asMonaWrites(row.table, map);
  }

  Map<String, Object?> _rememberRow(MergeRow row) {
    final key = row._incoming.key;
    return {
      'id': idFor(
          'nikki_imported_rows', '$_source/$selectedPerson/${row.table}/$key'),
      'source': _source,
      'person': selectedPerson,
      'tableName': row.table,
      'key': key,
      'rowId': row.id,
      'contentHash': row._hash,
    };
  }

  void _batchAdjustment(Batch batch, int supplyItemId, String now) {
    final adjustment = _adjustmentId(supplyItemId);
    if (_hadImportedSupply.contains(supplyItemId)) {
      batch.delete('nikki_supply_adjustments',
          where: 'id = ?', whereArgs: [adjustment]);
    } else {
      batch.delete('nikki_supply_adjustments',
          where: 'supplyItemId = ?', whereArgs: [supplyItemId]);
    }
    final rest = _unexplainedStock[supplyItemId] ?? Decimal.zero;
    if (rest == Decimal.zero) return;
    batch.insert('nikki_supply_adjustments', {
      'id': adjustment,
      'supplyItemId': supplyItemId,
      'change': '$rest',
      'reason': 'import',
      'dateTime': now,
    });
  }

  Future<void> _compareStock() async {
    final incomingSupplies = {
      for (final row in rows)
        if (row.table == 'supply_items')
          row: SupplyItemMapper.fromMap(row._fullValues),
    };
    if (incomingSupplies.isEmpty) return;

    final fileIntakes = [
      for (final row in rows)
        if (row.table == 'medication_intakes') row._fullValues,
    ];
    final drawnInFile = drawnFromRows(incomingSupplies.values, fileIntakes);
    final addedIntakes = [
      for (final row in rows)
        if (row.table == 'medication_intakes' &&
            row.state == MergeState.added &&
            !row.followsParent)
          row.values,
    ];
    final dbSupplies = {
      for (final row in await _db.query('supply_items'))
        row['id'] as int: SupplyItemMapper.fromMap(row),
    };
    final dbIntakes = await _db.query(
      'medication_intakes',
      columns: const [
        'takenDose',
        'wastedAmount',
        'deadSpace',
        'medicationSupplyItemId',
        'consumableSupplyItemIds',
      ],
      where:
          "medicationSupplyItemId IS NOT NULL OR consumableSupplyItemIds != '[]'",
    );
    final adjById = <int, Decimal>{};
    final adjSum = <int, Decimal>{};
    for (final row in await _db.query('nikki_supply_adjustments')) {
      final id = row['id'] as int;
      final supplyId = row['supplyItemId'] as int;
      final change = Decimal.parse(row['change'] as String);
      adjById[id] = change;
      adjSum[supplyId] = (adjSum[supplyId] ?? Decimal.zero) + change;
    }

    for (final MapEntry(key: row, value: item) in incomingSupplies.entries) {
      final rest =
          item.left - item.startedWith + (drawnInFile[item.id] ?? Decimal.zero);
      _unexplainedStock[item.id] = rest;

      if (row.current == null) {
        if (row.state == MergeState.deletedHere) {
          final relinked = [
            for (final intake in rows)
              if (intake.table == 'medication_intakes' &&
                  intake.current != null &&
                  intake.current!['medicationSupplyItemId'] == null &&
                  intake._incoming.values['medicationSupplyItemId'] == row.link)
                {...intake.current!, 'medicationSupplyItemId': item.id},
          ];
          final drawn = drawnFromRows([item], [...addedIntakes, ...relinked]);
          row.values = item
              .withLeft(
                  item.startedWith + rest - (drawn[item.id] ?? Decimal.zero))
              .toMap();
        }
        continue;
      }

      final currentItem = dbSupplies[item.id]!;
      final own = adjById[_adjustmentId(item.id)];
      final all = adjSum[item.id] ?? Decimal.zero;
      if (own != null) _hadImportedSupply.add(item.id);
      final others = own != null ? all - own : Decimal.zero;

      final combinedIntakes = [...dbIntakes, ...addedIntakes];
      final drawnWithout =
          drawnFromRows([currentItem], combinedIntakes)[item.id] ??
              Decimal.zero;
      final drawnWith =
          drawnFromRows([item], combinedIntakes)[item.id] ?? Decimal.zero;

      final leftWithout =
          currentItem.clampLeft(currentItem.startedWith + all - drawnWithout);
      final leftWith =
          item.clampLeft(item.startedWith + rest + others - drawnWith);

      if (leftWith != leftWithout) {
        row.state = MergeState.changed;
        row.values = item.withLeft(leftWith).toMap();
      } else if (row.state == MergeState.changed) {
        row.values = item.withLeft(leftWith).toMap();
      }
    }
  }

  int _adjustmentId(int supplyItemId) => idFor(
      'nikki_supply_adjustments', '$_source/$selectedPerson/$supplyItemId');
}

/// @agent gemini-4-neon
void _batchInsertMany(
  Batch batch,
  String table,
  List<Map<String, Object?>> rows, {
  bool replace = false,
}) {
  if (rows.isEmpty) return;
  final groups = <String, (List<String>, List<Map<String, Object?>>)>{};
  for (final row in rows) {
    final cols = row.keys.toList();
    final key = cols.join(',');
    (groups[key] ??= (cols, [])).$2.add(row);
  }
  final verb = replace ? 'INSERT OR REPLACE INTO' : 'INSERT INTO';
  for (final (cols, group) in groups.values) {
    final colCount = cols.length;
    if (colCount == 0) continue;
    final perChunk = 900 ~/ colCount;
    final colList = cols.join(',');
    final placeholders = '(${List.filled(colCount, '?').join(',')})';
    for (var start = 0; start < group.length; start += perChunk) {
      final end =
          start + perChunk < group.length ? start + perChunk : group.length;
      final count = end - start;
      final sql =
          '$verb $table ($colList) VALUES ${List.filled(count, placeholders).join(',')}';
      final args = <Object?>[];
      for (var i = start; i < end; i++) {
        final row = group[i];
        for (final col in cols) {
          args.add(row[col]);
        }
      }
      batch.rawInsert(sql, args);
    }
  }
}

/// @agent gemini-4-neon
void _collectSupplyIds(
  Map<String, Object?>? intake,
  Set<int> out,
  Set<String> seenConsumables,
) {
  if (intake == null) return;
  if (intake['medicationSupplyItemId'] case final int id) out.add(id);
  if (intake['consumableSupplyItemIds'] case final String raw
      when raw != '[]' && seenConsumables.add(raw)) {
    for (final id in jsonDecode(raw) as List) {
      if (id is int) out.add(id);
    }
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
List<String> _differences(
  Map<String, Object?> values,
  Map<String, Object?> current, {
  Set<String> ignore = const {},
}) =>
    [
      for (final MapEntry(key: column, :value) in values.entries)
        if (!ignore.contains(column) && value != current[column]) column,
    ];

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
String _contentHash(
  String table,
  Map<String, Object?> values, {
  List<String>? sortedKeys,
}) {
  final ignore = table == 'supply_items' ? _stockColumns : const <String>{};
  final keys = sortedKeys ?? (values.keys.toList()..sort());
  final filled = [
    for (final column in keys)
      if (values[column] case final value?
          when column != 'id' && !ignore.contains(column))
        [column, value],
  ];
  return '${sha256.convert(utf8.encode(jsonEncode(filled)))}';
}
