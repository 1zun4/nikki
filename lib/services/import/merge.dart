import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/services/db/mona_rows.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

const _stockColumns = {'usedDose', 'amount'};
const _ruleColumns = {'dose', 'startDate', 'scheduling'};
const _drawColumns = {
  'takenDateTime',
  'takenDose',
  'medicationSupplyItemId',
};
const _measurementIgnoredColumns = {'key', 'source', 'time'};
const _moleculeTables = {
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
  final int _person;
  final Map<RowLink, MergeRow> _rows = {};
  final Map<int, Decimal> _unexplainedStock = {};
  final Map<Placement, Placement> _renamedPlacements = {};
  final VialRecords _records;
  int alreadyFilled = 0;

  Merge._(this._db, this._source, this._person, this._records);

  Iterable<MergeRow> get rows => _rows.values;

  static Future<Merge> prepare(
      Database db, String source, List<IncomingRow> incoming,
      {bool onlyMissingDays = false, int person = yourself}) async {
    await recordUnexplainedStock(db);
    final merge = Merge._(db, source, person, await VialRecords.load(db));
    final imported = {
      for (final row in await db.query(
        'nikki_imported_rows',
        where: 'source = ? AND person = ?',
        whereArgs: [source, person],
      ))
        RowLink(row['tableName'] as String, row['key'] as String): row,
    };
    if (onlyMissingDays) {
      final missing = await _onMissingDays(db, incoming, imported, person);
      merge.alreadyFilled = incoming.length - missing.length;
      incoming = missing;
    }
    final diary = {
      for (final table in {for (final row in incoming) row.table})
        table: (
          rows: {
            for (final row in await db.query(table))
              row['id'] as int: asMonaWrites(table, row),
          },
          visible: {
            for (final row in await db.query(table,
                columns: ['id'], where: visibleRows(table, person: person)))
              row['id'],
          },
          notNull: {
            for (final col in await db.rawQuery('PRAGMA table_info($table)'))
              if (col['notnull'] == 1) col['name'] as String,
          },
        ),
    };

    final sameMeasurements = _sameMeasurements(
      incoming,
      diary['nikki_measurements']?.rows ?? const {},
      diary['nikki_measurements']?.visible ?? const {},
      imported,
    );

    var processed = 0;
    for (final row in incoming) {
      if (merge._rows.containsKey(row.link)) {
        throw FormatException('duplicate key: ${row.table}/${row.key}');
      }
      final (:rows, :visible, :notNull) = diary[row.table]!;
      final requiredParents = merge._requiredParents(row, notNull);
      final known = imported[row.link];
      final id = known?['rowId'] as int? ??
          sameMeasurements[row.link] ??
          merge._newId(row, rows, visible);
      final current = rows[id];
      var fullValues = merge._values(row, id, (_) => true);
      if (row.table == 'nikki_measurements' && current != null) {
        fullValues = {
          ...fullValues,
          'time': current['time'],
          'source': current['source'],
          'key': current['key'],
        };
      }
      final linkedValues = merge._hasDeletedTarget(row)
          ? merge._values(
              row, id, (target) => target.state != MergeState.deletedHere)
          : fullValues;
      final values = row.table == 'supply_items' && current != null
          ? merge._withStrengthNow(linkedValues, current)
          : linkedValues;
      final hash = _contentHash(row.table, fullValues);
      final importedHash = known?['contentHash'] as String?;
      final state = switch (current) {
        null when known == null => MergeState.added,
        null => MergeState.deletedHere,
        _
            when hash == importedHash ||
                _differences(values, current, ignore: _ignoreFor(row.table))
                    .isEmpty =>
          MergeState.present,
        _ => MergeState.changed,
      };
      final followsParent = requiredParents
          .any((p) => p.state == MergeState.deletedHere || p.followsParent);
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
    await merge._keepRenamedPlacements(diary['medication_intakes']);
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
      if ((row.state == MergeState.added || ticked.contains(row)) &&
          row._requiredParents
              .every((p) => p.current != null || written.contains(p))) {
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
      final placementJson = <String>{};
      final moleculeJson = <String>{};
      final consumableJson = <String>{};

      for (final row in rows) {
        if (written.contains(row)) {
          final values = restored.isNotEmpty && _hasDeletedTarget(row._incoming)
              ? _withRenamedPlacements(_values(
                  row._incoming,
                  row.id,
                  (target) =>
                      target.current != null || written.contains(target),
                ))
              : row.values;
          if (row.current == null) {
            batch.insert(row.table, values);
            batchSetOwner(batch, row.table, row.id, person: _person);
          } else {
            if (row.table == 'medication_schedules' &&
                row.differences.any(_ruleColumns.contains)) {
              final before = MedicationScheduleMapper.fromMap(row.current!);
              final regimen = await readRegimen(txn, before);
              batch.insert(
                'nikki_schedule_changes',
                regimen.changedTo(regimen.status).toMap(),
              );
            }
            batch.update(row.table, values,
                where: 'id = ?', whereArgs: [row.id]);
            if (row.table == 'medication_intakes' &&
                values['scheduleId'] != null) {
              batchSetOwner(batch, row.table, row.id, person: _person);
            }
            if (row.table == 'supply_items' &&
                values['dosePerUnit'] != row.current!['dosePerUnit'] &&
                (_vialHistory(row.current!)?.keepsStrengths ?? false)) {
              batch.update(
                'nikki_vials',
                {'startStrength': values['dosePerUnit']},
                where: 'id = ?',
                whereArgs: [row.id],
              );
            }
            if (row.table == 'medication_intakes' &&
                row.differences.any(_drawColumns.contains)) {
              batch.delete('nikki_intake_supplies',
                  where: 'intakeId = ?', whereArgs: [row.id]);
              touchedSupplies.addAll([
                for (final part in _records.intakeSupplies[row.id] ?? const [])
                  if (part.supplyItemId case final int id) id,
              ]);
            }
          }
          _batchRemember(batch, row);
          if (row.table == 'supply_items') {
            touchedSupplies.add(row.id);
            _batchAdjustment(batch, row, now);
          } else if (row.table == 'medication_intakes') {
            for (final source in [row.current, values]) {
              if (source == null) continue;
              if (source['medicationSupplyItemId'] case final int id) {
                touchedSupplies.add(id);
              }
              if (source['consumableSupplyItemIds'] case final String raw
                  when raw != '[]') {
                consumableJson.add(raw);
              }
            }
            if (values['placements'] case final String raw when raw != '[]') {
              placementJson.add(raw);
            }
          }
          if (row.table == 'nikki_site_groups') {
            placementJson.add(values['sites'] as String);
          }
          if (_moleculeTables.contains(row.table)) {
            if (values['molecule'] case final String raw) moleculeJson.add(raw);
          }
        } else {
          if (row.current != null && restored.isNotEmpty) {
            final relinked = _relinkPatch(row, restored);
            if (relinked.isNotEmpty) {
              batch.update(row.table, relinked,
                  where: 'id = ?', whereArgs: [row.id]);
              if (row.table == 'medication_intakes' &&
                  relinked['medicationSupplyItemId'] is int) {
                touchedSupplies.add(relinked['medicationSupplyItemId'] as int);
              }
            }
          }
          if (row.state == MergeState.present &&
              row._isNews &&
              (row.table != 'supply_items' || row._importedHash != null)) {
            _batchRemember(batch, row);
          }
        }
      }

      preferences.batchSaveImported(
        batch,
        placements: placementJson.expand(placementsFromJson),
        molecules: [
          for (final raw in moleculeJson)
            MoleculeMapper.fromMap(jsonDecode(raw)),
        ],
        hrtStart: hrtStart,
        updateHrtStart: updateHrtStart,
        dayStart: dayStart,
      );
      for (final raw in consumableJson) {
        for (final id in jsonDecode(raw) as List) {
          if (id is int) touchedSupplies.add(id);
        }
      }
      await batch.commit(noResult: true);
      await settleStock(txn, touchedSupplies);
      await shareCommonSupplies(txn);
    });

    await preferences.reload();
  }

  List<MergeRow> _requiredParents(IncomingRow row, Set<String> notNull) {
    MergeRow find(RowLink link) =>
        _rows[link] ??
        (throw FormatException('missing link: ${link.table}/${link.key}'));

    final parents = <MergeRow>[
      if (row.describes case final link?) find(link),
    ];
    for (final MapEntry(key: column, :value) in row.values.entries) {
      for (final link in _linksOf(value)) {
        final target = find(link);
        if (value is RowLink && notNull.contains(column)) parents.add(target);
      }
    }
    return parents;
  }

  bool _hasDeletedTarget(IncomingRow row) =>
      row.values.values.any((value) => _linksOf(value)
          .any((link) => _rows[link]!.state == MergeState.deletedHere));

  Map<String, Object?> _relinkPatch(MergeRow row, Set<RowLink> restored) => {
        for (final MapEntry(key: column, :value)
            in row._incoming.values.entries)
          if (value is RowLink &&
              restored.contains(value) &&
              row.current![column] == null)
            column: _rows[value]!.id,
      };

  Future<void> _keepRenamedPlacements(
      ({
        Map<int, Map<String, Object?>> rows,
        Set<Object?> visible,
        Set<String> notNull,
      })? intakes) async {
    if (intakes == null) return;
    final listed =
        await PreferencesService.storedPlacements(_db, person: _person);
    final inUse = {
      ...listed,
      for (final id in intakes.visible)
        ...placementsFromJson(intakes.rows[id]!['placements'] as String),
    };
    final names = <Placement, Set<Placement>>{};
    for (final row in rows) {
      if (row.table != 'medication_intakes' || row._isNews) continue;
      if ((row._fullValues['placements'], row.current?['placements'])
          case (final String incoming, final String current)) {
        final before = placementsFromJson(incoming);
        final after = placementsFromJson(current);
        if (before.length != after.length) continue;
        for (final (index, it) in before.indexed) {
          (names[it] ??= {}).add(after[index]);
        }
      }
    }
    _renamedPlacements.addAll({
      for (final MapEntry(key: before, value: after) in names.entries)
        if (after.length == 1 && !inUse.contains(before)) before: after.single,
    });
    if (_renamedPlacements.isEmpty) return;

    for (final row in rows) {
      if (row.table != 'medication_intakes') continue;
      row.values = _withRenamedPlacements(row.values);
      if (row.state == MergeState.changed && row.differences.isEmpty) {
        row.state = MergeState.present;
      }
    }
  }

  Map<String, Object?> _withRenamedPlacements(Map<String, Object?> values) =>
      switch (values['placements']) {
        final String raw when _renamedPlacements.isNotEmpty => {
            ...values,
            'placements': placementsToJson({
              for (final it in placementsFromJson(raw))
                _renamedPlacements[it] ?? it,
            }),
          },
        _ => values,
      };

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
                          ignore: _ignoreFor(row.table))
                      .isEmpty)) {
        return own;
      }
    }
    return idFor('$_source/$_person/${row.table}', row.key);
  }

  Map<String, Object?> _values(
      IncomingRow row, int id, bool Function(MergeRow target) kept) {
    int? idOf(RowLink link) {
      final target = _rows[link]!;
      return kept(target) ? target.id : null;
    }

    return {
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
  }

  void _batchRemember(Batch batch, MergeRow row) {
    final key = row.link.key;
    batch.insert(
      'nikki_imported_rows',
      {
        'id':
            idFor('nikki_imported_rows', '$_source/$_person/${row.table}/$key'),
        'source': _source,
        'person': _person,
        'tableName': row.table,
        'key': key,
        'rowId': row.id,
        'contentHash': row._hash,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  void _batchAdjustment(Batch batch, MergeRow row, String now) {
    final adjustment = _adjustmentId(row.id);
    batch.delete(
      'nikki_supply_adjustments',
      where: row._importedHash != null ? 'id = ?' : 'supplyItemId = ?',
      whereArgs: [row._importedHash != null ? adjustment : row.id],
    );
    final rest = _unexplainedStock[row.id] ?? Decimal.zero;
    if (rest == Decimal.zero) return;
    batch.insert('nikki_supply_adjustments', {
      'id': adjustment,
      'supplyItemId': row.id,
      'change': '$rest',
      'reason': 'import',
      'dateTime': now,
    });
  }

  VialHistory? _vialHistory(Map<String, Object?> supply) =>
      switch (SupplyItemMapper.fromMap(supply)) {
        final MedicationSupplyItem item => VialHistory(
            item,
            vial: _records.vials[item.id],
            liquids: _records.liquids[item.id] ?? const [],
          ),
        _ => null,
      };

  Map<String, Object?> _withStrengthNow(
      Map<String, Object?> values, Map<String, Object?> current) {
    final history = _vialHistory(current);
    if (history == null || !history.keepsStrengths) return values;
    return '${history.startStrength?.stored}' == values['dosePerUnit']
        ? {...values, 'dosePerUnit': current['dosePerUnit']}
        : values;
  }

  Future<void> _compareStock() async {
    final incomingSupplies = {
      for (final row in rows)
        if (row.table == 'supply_items')
          row: SupplyItemMapper.fromMap(row._fullValues),
    };
    if (incomingSupplies.isEmpty) return;

    final drawnInFile = drawnFrom(incomingSupplies.values, [
      for (final row in rows)
        if (row.table == 'medication_intakes') row._fullValues,
    ]);
    final addedIntakes = [
      for (final row in rows)
        if (row.table == 'medication_intakes' &&
            row.state == MergeState.added &&
            !row.followsParent)
          row,
    ];
    final storedIntakes = await drawIntakes(_db);
    final combinedIntakes = [
      ...storedIntakes,
      for (final row in addedIntakes) row.values,
    ];
    final currentSupplies = {
      for (final row in incomingSupplies.keys)
        if (row.current case final current?)
          row.id: SupplyItemMapper.fromMap(current),
    };
    final drawnWithout =
        drawnFrom(currentSupplies.values, combinedIntakes, _records);
    final drawnWith =
        drawnFrom(incomingSupplies.values, combinedIntakes, _records);

    final adjById = <int, Decimal>{};
    final adjSum = <int, Decimal>{};
    for (final row in await _db.query('nikki_supply_adjustments')) {
      final supplyId = row['supplyItemId'] as int;
      final change = Decimal.parse(row['change'] as String);
      adjById[row['id'] as int] = change;
      adjSum[supplyId] = (adjSum[supplyId] ?? Decimal.zero) + change;
    }

    for (final MapEntry(key: row, value: item) in incomingSupplies.entries) {
      final rest =
          item.left - item.startedWith + (drawnInFile[item.id] ?? Decimal.zero);
      _unexplainedStock[item.id] = rest;

      final current = currentSupplies[item.id];
      if (current == null) {
        if (row.state == MergeState.deletedHere) {
          final relinked = [
            for (final intake in rows)
              if (intake.table == 'medication_intakes' &&
                  intake.current != null &&
                  intake.current!['medicationSupplyItemId'] == null &&
                  intake._incoming.values['medicationSupplyItemId'] == row.link)
                {...intake.current!, 'medicationSupplyItemId': item.id},
          ];
          final drawn = drawnFrom([
            item
          ], [
            ...storedIntakes,
            for (final intake in addedIntakes) intake._fullValues,
            ...relinked,
          ]);
          row.values = item
              .withLeft(
                  item.startedWith + rest - (drawn[item.id] ?? Decimal.zero))
              .toMap();
        }
        continue;
      }

      final all = adjSum[item.id] ?? Decimal.zero;
      final others = row._importedHash != null
          ? all - (adjById[_adjustmentId(item.id)] ?? Decimal.zero)
          : Decimal.zero;
      final leftWithout = current.clampLeft(
          current.startedWith + all - (drawnWithout[item.id] ?? Decimal.zero));
      final (after, drawn) =
          row._isNews ? (item, drawnWith) : (current, drawnWithout);
      final leftWith = after.clampLeft(
          after.startedWith + rest + others - (drawn[item.id] ?? Decimal.zero));
      if (leftWith != leftWithout) row.state = MergeState.changed;
      if (row.state == MergeState.changed) {
        row.values =
            _withStrengthNow(after.withLeft(leftWith).toMap(), row.current!);
      }
    }
  }

  int _adjustmentId(int supplyItemId) =>
      idFor('nikki_supply_adjustments', '$_source/$_person/$supplyItemId');
}

/// @agent claude-opus-5-6
Future<List<IncomingRow>> _onMissingDays(
  Database db,
  List<IncomingRow> incoming,
  Map<RowLink, Map<String, Object?>> imported,
  int person,
) async {
  final own = {for (final row in incoming) imported[row.link]?['rowId']};
  const dayColumns = {
    'nikki_measurements': 'substr(time, 1, 10)',
    'nikki_meals': 'day',
  };
  final filled = {
    for (final MapEntry(key: table, value: day) in dayColumns.entries)
      for (final row in await db.query(table,
          columns: ['id', 'source', '$day AS day'],
          where: visibleRows(table, person: person)))
        if (!own.contains(row['id'])) (table, row['source'], row['day']),
  };
  final corrected = {
    for (final row in await db.query('nikki_measurements',
        columns: ['id', 'key'],
        where: "source = 'manual' AND key IS NOT NULL "
            "AND ${visibleRows('nikki_measurements', person: person)}"))
      if (!own.contains(row['id'])) row['key'],
  };
  return [
    for (final row in incoming)
      if (!corrected.contains(row.values['key']) &&
          !filled.contains((
            row.table,
            row.values['source'],
            row.values['day'] ?? '${row.values['time']}'.substring(0, 10),
          )))
        row,
  ];
}

/// @agent claude-opus-5-6
Map<RowLink, int> _sameMeasurements(
  List<IncomingRow> incoming,
  Map<int, Map<String, Object?>> rows,
  Set<Object?> visible,
  Map<RowLink, Map<String, Object?>> imported,
) {
  final incomingRows = [
    for (final row in incoming)
      if (row.table == 'nikki_measurements') row,
  ];
  if (incomingRows.isEmpty) return const {};
  final linked = {
    for (final row in incomingRows) imported[row.link]?['rowId'],
  };
  final free = {
    for (final id in rows.keys.toList()..sort())
      if (visible.contains(id) && !linked.contains(id)) id: rows[id]!,
  };
  final matches = <RowLink, int>{};
  for (final sameness in <Object? Function(Map<String, Object?>)>[
    (values) => (values['unit'], values['value']),
    (values) => values['unit'],
    (values) => values['unit'] == '%',
  ]) {
    Object keyOf(Map<String, Object?> values) =>
        (values['kind'], values['time'], sameness(values));
    final ids = <Object, List<int>>{};
    for (final MapEntry(key: id, value: values) in free.entries) {
      (ids[keyOf(values)] ??= []).add(id);
    }
    for (final row in incomingRows) {
      if (imported.containsKey(row.link) || matches.containsKey(row.link)) {
        continue;
      }
      final candidates = ids[keyOf(row.values)];
      if (candidates == null || candidates.isEmpty) continue;
      final id = candidates.removeAt(0);
      matches[row.link] = id;
      free.remove(id);
    }
  }
  return matches;
}

/// @agent gemini-4-neon
Set<String> _ignoreFor(String table) => switch (table) {
      'supply_items' => _stockColumns,
      'nikki_measurements' => _measurementIgnoredColumns,
      _ => const {},
    };

/// @agent gemini-4-neon
Iterable<RowLink> _linksOf(Object? value) sync* {
  if (value is RowLink) {
    yield value;
  } else if (value is List<Object?>) {
    for (final item in value) {
      if (item is RowLink) yield item;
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
String _contentHash(String table, Map<String, Object?> values) {
  final ignore = _ignoreFor(table);
  final filled = [
    for (final column in values.keys.toList()..sort())
      if (values[column] case final value?
          when column != 'id' && !ignore.contains(column))
        [column, value],
  ];
  return '${sha256.convert(utf8.encode(jsonEncode(filled)))}';
}
