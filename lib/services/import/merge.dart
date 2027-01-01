import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/services/db/mona_rows.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/people_store.dart';
import 'package:mona/services/person_settings.dart';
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
const _stateRuleColumns = {'endDate', 'draw', 'reminderOnly'};
const _changedRuleColumns = {..._ruleColumns, ..._stateRuleColumns};
const _idTables = {'supply_items': 'nikki_vials'};
const _deletedCost = 40;
const _missingCost = 50;
final _twinName = RegExp(r'^(.*)#(\d+)(?:/[^#]*)?$', dotAll: true);
const _measurementIgnoredColumns = {'key', 'source', 'time'};
const _moleculeTables = {
  'medication_schedules',
  'supply_items',
  'medication_intakes',
  'nikki_vials',
};

/// @agent claude-opus-5-6
enum MergeState { added, similar, changed, deletedHere, present }

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class MergeRow {
  final IncomingRow _incoming;
  final String _name;
  final int id;
  final int? owner;
  final int? _currentOwner;
  final MergeRow? parent;
  final String _hash;
  final String? _importedHash;
  final Map<String, Object?>? current;
  final Map<String, Object?> _fullValues;
  final List<MergeRow> _requiredParents;
  final bool followsParent;
  final bool isForAnother;
  Map<String, Object?> values;
  MergeState state;

  MergeRow._(
    this._incoming,
    this._name,
    this.id,
    this.owner,
    this._currentOwner,
    this.parent,
    this._hash,
    this._importedHash,
    this.current,
    this._fullValues,
    this._requiredParents,
    this.followsParent,
    this.isForAnother,
    this.values,
    this.state,
  );

  String get table => _incoming.table;

  RowLink get link => _incoming.link;

  bool get _isNews => _hash != _importedHash;

  bool get goesWithParent => parent != null && parent!.current == null;

  List<String> get differences => [
        ..._differences(values, current ?? const {}),
        if (isForAnother) 'person',
      ];
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class Merge {
  final Database _db;
  final String _source;
  final int _person;
  final Map<RowLink, MergeRow> _rows = {};
  final Map<int, Decimal> _unexplainedStock = {};
  final Map<(int, Placement), Placement> _renamedPlacements = {};
  final VialRecords _records;
  final Map<RowLink, Map<String, Object?>> _imported;
  final Map<String, Map<int, int>> _twins = {};
  final Map<MergeRow, Map<int, Decimal>> _similarDraws = {};
  final Map<MergeRow, Map<int, Decimal>> _changedDraws = {};
  final Set<MergeRow> _leftAsBefore = {};
  final Set<MergeRow> _leftAsShown = {};
  final Map<MergeRow, Map<String, Object?>> _similarTo = {};
  int alreadyFilled = 0;

  Merge._(
    this._db,
    this._source,
    this._person,
    this._records,
    this._imported,
  );

  Iterable<MergeRow> get rows => _rows.values;

  static Future<Merge> prepare(
      Database db, String source, List<IncomingRow> incoming,
      {bool onlyMissingDays = false, int person = yourself}) async {
    await recordUnexplainedStock(db);
    final imported = {
      for (final row in await db.query(
        'nikki_imported_rows',
        where: 'source = ? AND person = ?',
        whereArgs: [source, person],
      ))
        RowLink(row['tableName'] as String, row['key'] as String): row,
    };
    final merge =
        Merge._(db, source, person, await VialRecords.load(db), imported);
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
    final owners = {
      for (final row in await db.query('nikki_owners'))
        (row['tableName'], row['rowId']): row['person'] as int,
    };
    final incomingTwins = incoming
        .where((row) => row.twin != null)
        .groupListsBy((row) => row.key);
    final importedTwins = <String, Set<int>>{};
    for (final link in imported.keys) {
      if (_twinName.firstMatch(link.key) case final match?) {
        (importedTwins[match[1]!] ??= {}).add(int.parse(match[2]!));
      }
    }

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
      final linkedParents = merge._requiredParents(row, notNull);
      if (row.twin != null && !merge._twins.containsKey(row.key)) {
        merge._twins[row.key] = merge._matchTwins(
          incomingTwins[row.key]!,
          importedTwins[row.key] ?? const {},
          (table, id) => diary[table]!.rows[id],
        );
      }
      final name = switch (row.twin) {
        final twin? => row.nameAs(merge._twins[row.key]![twin]!),
        null => row.key,
      };
      final known = imported[RowLink(row.table, name)];
      final knownAs = known ??
          switch (_idTables[row.table]) {
            final table? => imported[RowLink(table, name)],
            null => null,
          };
      final id = knownAs?['rowId'] as int? ??
          sameMeasurements[row.link] ??
          merge._newId(row, name, rows, visible);
      final current = rows[id];
      final powder = row.table == 'supply_items' && current == null
          ? diary['nikki_vials']?.rows[id]
          : null;
      final currentOwner =
          owners[(powder == null ? row.table : 'nikki_vials', id)] ??
              (hasOwner(row.table) ? yourself : null);
      final ownerInFile = merge._ownerOf(row);
      final isOwnerNews = knownAs == null ||
          ownerInFile !=
              merge._ownerIn(row.table, knownAs['contentHash'] as String);
      final owner = powder == null || isOwnerNews ? ownerInFile : currentOwner;
      var fullValues = merge._values(row, id, (_) => true);
      final hash = merge._hashOf(row, fullValues);
      if (row.table == 'nikki_measurements' && current != null) {
        fullValues = {
          ...fullValues,
          'time': current['time'],
          'source': current['source'],
          'key': current['key'],
        };
      }
      if (row.values['key'] == PreferencesService.stockLimitsKey &&
          row.table == 'nikki_settings' &&
          current != null) {
        fullValues = {
          ...fullValues,
          'value': jsonEncode({
            ...jsonDecode(current['value'] as String) as Map,
            ...jsonDecode(fullValues['value'] as String) as Map,
          }),
        };
      }
      if (row.table == 'nikki_vials' && current?['keepsStrengths'] == 1) {
        fullValues = {
          ...fullValues,
          'startStrength': current!['startStrength'],
        };
      }
      final linkedValues = merge._hasDeletedTarget(row)
          ? merge._values(
              row, id, (target) => target.state != MergeState.deletedHere)
          : fullValues;
      final values = row.table == 'supply_items' && current != null
          ? merge._withStrengthNow(linkedValues, current)
          : linkedValues;
      final importedHash = known?['contentHash'] as String?;
      final isMixedNow = row.table == 'nikki_vials' &&
          current != null &&
          merge._rows[row.describes]?.state == MergeState.added;
      final isMixedHere = row.table == 'nikki_vials' &&
          row.describes == null &&
          current?['supplyItemId'] != null;
      final isForAnother = current != null &&
          knownAs != null &&
          isOwnerNews &&
          owner != currentOwner &&
          row.describes == null &&
          values['scheduleId'] == null;
      final hasNewPlacements = row.table == 'nikki_settings' &&
          row.values['key'] == PreferencesService.placementsListKey &&
          current != null &&
          placementsFromJson(fullValues['value'] as String)
              .toSet()
              .difference(
                  placementsFromJson(current['value'] as String).toSet())
              .isNotEmpty;
      final hasOwnDiary = current != null ||
          switch (row.values['scheduleId']) {
            final RowLink link => merge._rows[link]!.current != null,
            _ => false,
          };
      final requiredParents = [
        ...linkedParents,
        if (row.owner case final link? when !hasOwnDiary || isForAnother)
          merge._rows[link]!,
      ];
      final followsParent = requiredParents
          .any((p) => p.state == MergeState.deletedHere || p.followsParent);
      final state = switch (current) {
        null when knownAs == null => MergeState.added,
        null
            when known == null &&
                (diary[_idTables[row.table]]?.rows.containsKey(id) ?? false) =>
          MergeState.added,
        null => MergeState.deletedHere,
        _ when isMixedNow => MergeState.added,
        _ when isMixedHere => MergeState.present,
        _
            when hash == importedHash ||
                !isForAnother &&
                    _differences(values, current, ignore: _ignoreFor(row.table))
                        .isEmpty =>
          MergeState.present,
        _
            when row.values['key'] == PreferencesService.placementsListKey &&
                row.table == 'nikki_settings' =>
          hasNewPlacements ? MergeState.added : MergeState.present,
        _ => MergeState.changed,
      };
      merge._rows[row.link] = MergeRow._(
        row,
        name,
        id,
        owner,
        currentOwner,
        row.describes == null && row.part == null
            ? null
            : linkedParents.firstOrNull,
        hash,
        importedHash,
        current,
        fullValues,
        requiredParents,
        followsParent,
        isForAnother,
        values,
        state,
      );
      if (++processed % 500 == 0) await Future<void>.delayed(Duration.zero);
    }
    await merge._keepRenamedPlacements(
      diary['medication_intakes']?.rows,
      owners,
    );
    merge._findSimilarDoses(
      diary['medication_intakes']?.rows ?? const {},
      owners,
    );
    await merge._compareStock();
    return merge;
  }

  Future<void> apply(
    Set<MergeRow> ticked,
    PreferencesService preferences, {
    Date? hrtStart,
    bool updateHrtStart = false,
    TimeOfDay? dayStart,
    Map<String, String> answers = const {},
  }) async {
    final written = <MergeRow>{};
    for (final row in rows) {
      final returnsWithParent = row.state == MergeState.deletedHere &&
          row.followsParent &&
          written.contains(row.parent);
      if ((row.state == MergeState.added ||
              returnsWithParent ||
              ticked.contains(row)) &&
          row._requiredParents
              .every((p) => p.current != null || written.contains(p))) {
        written.add(row);
      }
    }
    final restored = {
      for (final row in written)
        if (row.state == MergeState.deletedHere) row.link,
    };

    for (final MapEntry(key: row, value: draws) in _similarDraws.entries) {
      if (!written.contains(row)) continue;
      for (final MapEntry(key: supplyId, value: amount) in draws.entries) {
        _unexplainedStock[supplyId] =
            (_unexplainedStock[supplyId] ?? Decimal.zero) + amount;
      }
    }
    final corrected = <int>{};
    for (final MapEntry(key: row, value: draws) in _changedDraws.entries) {
      if (written.contains(row)) {
        corrected.addAll(draws.keys);
        continue;
      }
      for (final MapEntry(key: supplyId, value: amount) in draws.entries) {
        _unexplainedStock[supplyId] =
            (_unexplainedStock[supplyId] ?? Decimal.zero) - amount;
      }
    }

    await _db.transaction((txn) async {
      final batch = txn.batch();
      await _batchScheduleChanges(txn, batch, written);
      final redrawn = <MergeRow>{};
      final settings = <int, Map<String, String>>{};
      final handedOver = <int, Set<int>>{};
      final touchedSupplies = <int>{};
      final now = clock.now().toUtc().toIso8601String();
      final placementJson = <int, Set<String>>{};
      final moleculeJson = <String>{};
      final blends = <({Molecule molecule, List<CompoundPart> parts})>[];
      final consumableJson = <String>{};
      for (final row in {
        ..._leftAsShown,
        for (final row in _leftAsBefore)
          if (corrected.contains(row.id)) row,
      }) {
        touchedSupplies.add(row.id);
        _batchAdjustment(batch, row, now);
      }

      for (final row in rows) {
        if (written.contains(row) || row.state == MergeState.present) {
          if (_blendIn(row) case final blend?) blends.add(blend);
        }
        if (written.contains(row)) {
          final values = restored.isNotEmpty && _hasDeletedTarget(row._incoming)
              ? _withRenamedPlacements(
                  _values(
                    row._incoming,
                    row.id,
                    (target) =>
                        target.current != null || written.contains(target),
                  ),
                  person: _diaryOf(row),
                )
              : row.values;
          final person = _diaryOf(row);
          if (row.table == 'nikki_settings') {
            final key = values['key'] as String;
            final value = values['value'] as String;
            if (key == PreferencesService.placementsListKey) {
              (placementJson[values['person'] as int] ??= {}).add(value);
            } else {
              (settings[values['person'] as int] ??= {})[key] = value;
            }
          } else if (row.table == 'nikki_intake_supplies') {
            batch.insert(row.table, values,
                conflictAlgorithm: ConflictAlgorithm.replace);
          } else if (row.current == null) {
            batch.insert(row.table, values);
            if (canBeKept(row.table)) {
              if (row.owner case final owner?) {
                batchKeepFor(batch, row.table, row.id, person: owner);
              }
            } else {
              batchSetOwner(batch, row.table, row.id, person: person);
            }
          } else {
            batch.update(row.table, values,
                where: 'id = ?', whereArgs: [row.id]);
            if (row.isForAnother && row.table == 'medication_schedules') {
              (handedOver[row.owner!] ??= {}).add(row.id);
            } else if (row.isForAnother && canBeKept(row.table)) {
              batchKeepFor(batch, row.table, row.id, person: row.owner);
            } else if (row.isForAnother ||
                row.table == 'medication_intakes' &&
                    values['scheduleId'] != null) {
              batchSetOwner(batch, row.table, row.id, person: person);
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
              redrawn.add(row);
              batch.delete('nikki_intake_supplies',
                  where: 'intakeId = ?', whereArgs: [row.id]);
              touchedSupplies.addAll([
                for (final part in _records.intakeSupplies[row.id] ?? const [])
                  if (part.supplyItemId case final int id) id,
              ]);
            }
          }
          if (row.table == 'nikki_vials' && row._incoming.describes != null) {
            batchKeepFor(batch, row.table, row.id, person: null);
          }
          _batchRemember(batch, row);
          if (row.table == 'nikki_intake_supplies') {
            if (values['supplyItemId'] case final int id) {
              touchedSupplies.add(id);
            }
          } else if (row.table == 'supply_items') {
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
              (placementJson[person] ??= {}).add(raw);
            }
          }
          if (row.table == 'nikki_site_groups') {
            (placementJson[person] ??= {}).add(values['sites'] as String);
          }
          if (_moleculeTables.contains(row.table)) {
            if (values['molecule'] case final String raw) moleculeJson.add(raw);
          }
        } else {
          if (row.table == 'nikki_intake_supplies' &&
              redrawn.contains(row.parent)) {
            batch.insert(row.table, row.values,
                conflictAlgorithm: ConflictAlgorithm.replace);
            if (row.values['supplyItemId'] case final int id) {
              touchedSupplies.add(id);
            }
          }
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

      for (final person in {...settings.keys, ...placementJson.keys}) {
        preferences.batchSaveImportedSettings(
          batch,
          person: person,
          settings: settings[person] ?? const {},
          placements: [
            for (final raw in placementJson[person] ?? const <String>{})
              for (final it in placementsFromJson(raw))
                _renamedPlacements[(person, it)] ?? it,
          ],
        );
      }
      if (answers.isNotEmpty) {
        preferences.batchSaveImportAnswers(batch, _source, answers);
      }
      preferences.batchSaveImported(
        batch,
        molecules: [
          for (final raw in moleculeJson)
            MoleculeMapper.fromMap(jsonDecode(raw)),
        ],
        blends: blends,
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
      for (final MapEntry(key: person, value: schedules)
          in handedOver.entries) {
        await handOverIn(txn, schedules, const {}, to: person);
      }
      await settleStock(txn, touchedSupplies);
      await shareCommonSupplies(txn);
    });

    await preferences.reload();
  }

  ({Molecule molecule, List<CompoundPart> parts})? _blendIn(MergeRow row) {
    final parts = row._fullValues['parts'];
    if (row.table != 'nikki_vials' || parts is! String || parts == '[]') {
      return null;
    }
    final supply = _rows[row._incoming.describes]?._fullValues;
    final molecule = row._fullValues['molecule'] ?? supply?['molecule'];
    return molecule is! String
        ? null
        : (
            molecule: MoleculeMapper.fromMap(jsonDecode(molecule)),
            parts: [
              for (final part in jsonDecode(parts) as List)
                CompoundPart.fromMap(Map<String, Object?>.from(part as Map)),
            ],
          );
  }

  int? _ownerOf(IncomingRow row) {
    if (!hasOwner(row.table) && !row.isKept) return null;
    return switch (row.owner) {
      final link? => _rows[link]!.id,
      null => _person,
    };
  }

  int? _ownerIn(String table, String hash) => switch (hash.split('@')) {
        [_, final owner] => int.parse(owner),
        _ => hasOwner(table) ? _person : null,
      };

  int _diaryOf(MergeRow row) {
    if (row.values['scheduleId'] != null) {
      if (row._incoming.values['scheduleId'] case final RowLink link) {
        return _diaryOf(_rows[link]!);
      }
    }
    final isMoved = row.isForAnother && row.table != 'medication_schedules';
    return (row.current == null || isMoved ? row.owner : row._currentOwner) ??
        _person;
  }

  String _hashOf(IncomingRow row, Map<String, Object?> values) {
    final hash = _contentHash(row.table, values);
    final owner = row.owner != null || row.isKept ? _ownerOf(row) : null;
    return owner == null ? hash : '$hash@$owner';
  }

  Map<int, int> _matchTwins(
    List<IncomingRow> rows,
    Set<int> stored,
    Map<String, Object?>? Function(String table, int id) currentOf,
  ) {
    final heads =
        rows.where((row) => row.part == null).groupListsBy((row) => row.twin!);
    final contents = {
      for (final list in heads.values)
        for (final row in list) row: _values(row, 0, (_) => true),
    };
    final hashes = {
      for (final MapEntry(key: row, value: values) in contents.entries)
        row: _hashOf(row, values),
    };
    int costOf(int twin, int number) {
      var cost = 0;
      for (final row in heads[twin]!) {
        final known = _imported[RowLink(row.table, row.nameAs(number))];
        if (known == null) {
          cost += _missingCost;
          continue;
        }
        final values = {...contents[row]!, 'id': known['rowId']};
        final current = currentOf(row.table, known['rowId'] as int);
        if (hashes[row] != known['contentHash']) {
          cost += current == null
              ? _deletedCost
              : 1 +
                  _differences(values, current, ignore: _ignoreFor(row.table))
                      .length;
        }
      }
      return cost * 2 +
          (_hasOtherStock(heads[twin]!, number, currentOf) ? 1 : 0);
    }

    final numbers = _sameTwins(heads, hashes, stored);
    final taken = numbers.values.toSet();
    final pairs = [
      for (final twin in heads.keys)
        if (!numbers.containsKey(twin))
          for (final number in stored)
            if (!taken.contains(number)) (twin, number, costOf(twin, number)),
    ]..sort((a, b) {
        final byCost = a.$3.compareTo(b.$3);
        if (byCost != 0) return byCost;
        final byTwin = a.$1.compareTo(b.$1);
        return byTwin != 0 ? byTwin : a.$2.compareTo(b.$2);
      });
    for (final (twin, number, _) in pairs) {
      if (numbers.containsKey(twin) || taken.contains(number)) continue;
      numbers[twin] = number;
      taken.add(number);
    }
    var last = stored.fold(0, (a, b) => a > b ? a : b);
    for (final twin in heads.keys.toList()..sort()) {
      numbers[twin] ??= ++last;
    }
    return numbers;
  }

  Map<int, int> _sameTwins(
    Map<int, List<IncomingRow>> heads,
    Map<IncomingRow, String> hashes,
    Set<int> stored,
  ) {
    final key = heads.values.first.first.key;
    final tables = {
      for (final rows in heads.values)
        for (final row in rows) row.table,
    }.sorted();
    final numbers = stored.sorted((a, b) => a.compareTo(b)).groupListsBy(
          (number) => [
            for (final table in tables)
              _imported[RowLink(table, '$key#$number')]?['contentHash'],
          ].join('|'),
        );
    final twins = heads.keys.sorted((a, b) => a.compareTo(b)).groupListsBy(
      (twin) {
        final own = {for (final row in heads[twin]!) row.table: hashes[row]};
        return [for (final table in tables) own[table]].join('|');
      },
    );
    return {
      for (final MapEntry(key: content, value: same) in twins.entries)
        if (numbers[content] case final known?
            when !tables.contains('supply_items') ||
                same.length == 1 && known.length == 1)
          for (final (index, twin) in same.take(known.length).indexed)
            twin: known[index],
    };
  }

  bool _hasOtherStock(
    List<IncomingRow> heads,
    int number,
    Map<String, Object?>? Function(String table, int id) currentOf,
  ) =>
      heads.any((row) {
        if (row.table != 'supply_items') return false;
        final known = _imported[RowLink(row.table, row.nameAs(number))];
        final current =
            known == null ? null : currentOf(row.table, known['rowId'] as int);
        return current != null &&
            _stockColumns
                .any((column) => current[column] != row.values[column]);
      });

  void _findSimilarDoses(
    Map<int, Map<String, Object?>> diary,
    Map<(Object?, Object?), int> owners,
  ) {
    final added = [
      for (final row in rows)
        if (row.table == 'medication_intakes' &&
            row.state == MergeState.added &&
            row._incoming.id == null)
          row,
    ];
    if (added.isEmpty || diary.isEmpty) return;
    final own = {
      for (final MapEntry(key: link, value: row) in _imported.entries)
        if (link.table == 'medication_intakes') row['rowId'],
    };
    List<Object> keysOf(Map<String, Object?> dose, int person) => [
          if (dose['scheduleId'] != null && dose['scheduledDate'] != null)
            (
              person,
              dose['scheduleId'],
              dose['scheduledDate'],
              dose['scheduledTime'],
            ),
          if (dose['takenDateTime'] case final String time)
            (
              person,
              MoleculeMapper.fromMap(jsonDecode(dose['molecule'] as String))
                  .normalizedName,
              DateTime.parse(time).millisecondsSinceEpoch ~/ 60000,
              Decimal.parse(dose['takenDose'] as String),
            ),
        ];
    final free = <Object, List<int>>{};
    for (final MapEntry(key: id, value: dose) in diary.entries) {
      if (own.contains(id)) continue;
      final person = owners[('medication_intakes', id)] ?? yourself;
      for (final key in keysOf(dose, person)) {
        (free[key] ??= []).add(id);
      }
    }
    final matched = <int>{};
    for (final row in added) {
      final id = keysOf(row._fullValues, _diaryOf(row))
          .expand((key) => free[key] ?? const <int>[])
          .firstWhereOrNull((id) => !matched.contains(id));
      if (id == null) continue;
      matched.add(id);
      row.state = MergeState.similar;
      _similarDraws[row] = {};
      _similarTo[row] = diary[id]!;
    }
  }

  Future<void> _batchScheduleChanges(
    Transaction txn,
    Batch batch,
    Set<MergeRow> written,
  ) async {
    final changed = <int, Map<String, Object?>>{};
    for (final row in written) {
      if (row.table == 'medication_schedules' && row.current != null) {
        if (row.differences.any(_ruleColumns.contains)) {
          changed[row.id] = row.current!;
        }
      } else if (row.table == 'nikki_schedule_states') {
        final before = row._requiredParents.first.current;
        if (before != null &&
            _differences(
              row.values,
              row.current ?? ScheduleState(scheduleId: row.id).toMap(),
            ).any(_stateRuleColumns.contains)) {
          changed[row.id] = before;
        }
      }
    }
    for (final MapEntry(key: id, value: current) in changed.entries) {
      final schedule = MedicationScheduleMapper.fromMap(current);
      final stored = await readRegimen(txn, schedule);
      final brought = [
        for (final row in written)
          if (row.table == 'nikki_schedule_changes' &&
              row.values['scheduleId'] == id)
            ScheduleChange.fromMap(row.values),
      ];
      final regimen = Regimen(
        schedule,
        state: stored.state,
        changes: [...stored.changes, ...brought]
            .sortedBy((change) => change.dateTime),
      );
      final change = regimen.changedTo(regimen.status);
      final isBrought = brought.any((it) => const MapEquality<String, Object?>()
          .equals(_ruleIn(it), _ruleIn(change)));
      if (!isBrought) batch.insert('nikki_schedule_changes', change.toMap());
    }
  }

  List<MergeRow> _requiredParents(IncomingRow row, Set<String> notNull) {
    MergeRow find(RowLink link) =>
        _rows[link] ??
        (throw FormatException('missing link: ${link.table}/${link.key}'));
    if (row.owner case final link?) find(link);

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
    Map<int, Map<String, Object?>>? intakes,
    Map<(Object?, Object?), int> owners,
  ) async {
    if (intakes == null) return;
    final inUse = {
      for (final person in {
        for (final row in rows)
          if (row.table == 'medication_intakes') _diaryOf(row),
      })
        person: {
          ...await PreferencesService.storedPlacements(_db, person: person),
        },
    };
    for (final MapEntry(key: id, value: intake) in intakes.entries) {
      inUse[owners[('medication_intakes', id)] ?? yourself]
          ?.addAll(placementsFromJson(intake['placements'] as String));
    }
    final names = <(int, Placement), Set<Placement>>{};
    for (final row in rows) {
      if (row.table != 'medication_intakes' || row._isNews) continue;
      if ((row._fullValues['placements'], row.current?['placements'])
          case (final String incoming, final String current)) {
        final before = placementsFromJson(incoming);
        final after = placementsFromJson(current);
        if (before.length != after.length) continue;
        for (final (index, it) in before.indexed) {
          (names[(_diaryOf(row), it)] ??= {}).add(after[index]);
        }
      }
    }
    _renamedPlacements.addAll({
      for (final MapEntry(key: (person, before), value: after) in names.entries)
        if (after.length == 1 && !inUse[person]!.contains(before))
          (person, before): after.single,
    });
    if (_renamedPlacements.isEmpty) return;

    for (final row in rows) {
      if (row.table != 'medication_intakes') continue;
      row.values = _withRenamedPlacements(row.values, person: _diaryOf(row));
      if (row.state == MergeState.changed && row.differences.isEmpty) {
        row.state = MergeState.present;
      }
    }
  }

  Map<String, Object?> _withRenamedPlacements(
    Map<String, Object?> values, {
    required int person,
  }) =>
      switch (values['placements']) {
        final String raw when _renamedPlacements.isNotEmpty => {
            ...values,
            'placements': placementsToJson({
              for (final it in placementsFromJson(raw))
                _renamedPlacements[(person, it)] ?? it,
            }),
          },
        _ => values,
      };

  int _newId(IncomingRow row, String name, Map<int, Map<String, Object?>> diary,
      Set<Object?> visible) {
    if (row.describes case final link?) return _rows[link]!.id;
    switch (row.table) {
      case 'nikki_people':
        final person = '${row.values['name'] ?? ''}'.toLowerCase();
        final namedInFile = {
          for (final MapEntry(key: link, value: known) in _imported.entries)
            if (link.table == row.table) known['rowId'],
        };
        for (final MapEntry(key: id, value: known) in diary.entries) {
          if (id != yourself &&
              !namedInFile.contains(id) &&
              (known['name'] as String).toLowerCase() == person) {
            return id;
          }
        }
      case 'nikki_skipped_doses':
        return SkippedDose.fromMap(_values(row, 0, (_) => true)).id;
      case 'nikki_symptom_checks':
        return idFor(row.table, '${_ownerOf(row)}/${row.values['lastDay']}');
      case 'nikki_settings':
        return PersonSettings.idOf(
          row.values['key'] as String,
          person: _values(row, 0, (_) => true)['person'] as int,
        );
    }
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
    final table =
        row.twin == null ? row.table : _idTables[row.table] ?? row.table;
    return idFor('$_source/$_person/$table', name);
  }

  Map<String, Object?> _values(
      IncomingRow row, int id, bool Function(MergeRow target) kept) {
    int? idOf(RowLink link) {
      final target = _rows[link];
      return target != null && kept(target) ? target.id : null;
    }

    return {
      'id': id,
      if (row.table == 'nikki_settings') 'person': _person,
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
    final key = row._name;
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

    final deleted = {
      for (final row in incomingSupplies.keys)
        if (row.state == MergeState.deletedHere) row.link,
    };
    Map<String, Object?> withDeleted(MergeRow intake) =>
        {...intake.current!, ..._relinkPatch(intake, deleted)};

    final fileRecords = VialRecords(
      vials: {
        for (final row in rows)
          if (row.table == 'nikki_vials') row.id: Vial.fromMap(row._fullValues),
      },
      liquids: [
        for (final row in rows)
          if (row.table == 'nikki_vial_liquids')
            VialLiquid.fromMap(row._fullValues),
      ].groupListsBy((liquid) => liquid.vialId),
      intakeSupplies: [
        for (final row in rows)
          if (row.table == 'nikki_intake_supplies')
            IntakeSupply.fromMap(row._fullValues),
      ].groupListsBy((part) => part.intakeId),
    );
    final drawnInFile = drawnFrom(
      incomingSupplies.values,
      [
        for (final row in rows)
          if (row.table == 'medication_intakes') row._fullValues,
      ],
      fileRecords,
    );
    final records = VialRecords(
      vials: _records.vials,
      liquids: _records.liquids,
      intakeSupplies: {
        ...fileRecords.intakeSupplies,
        ..._records.intakeSupplies,
      },
    );
    final unwritten = <int, Decimal>{};
    for (final row in _similarDraws.keys) {
      final suppliesHere = {
        _similarTo[row]!['medicationSupplyItemId'],
        for (final part in _records.intakeSupplies[_similarTo[row]!['id']] ??
            const <IntakeSupply>[])
          part.supplyItemId,
      };
      final draws = drawnFrom(
        incomingSupplies.values,
        [row._fullValues],
        fileRecords,
      )..removeWhere((id, _) => suppliesHere.contains(id));
      _similarDraws[row] = draws;
      for (final MapEntry(key: id, value: amount) in draws.entries) {
        unwritten[id] = (unwritten[id] ?? Decimal.zero) + amount;
      }
    }
    final corrections = <int, Decimal>{};
    for (final row in rows) {
      if (row.table != 'medication_intakes' ||
          row.state != MergeState.changed) {
        continue;
      }
      final inFile =
          drawnFrom(incomingSupplies.values, [row._fullValues], fileRecords);
      final here =
          drawnFrom(incomingSupplies.values, [withDeleted(row)], records);
      final draws = {
        for (final id in {...inFile.keys, ...here.keys})
          id: (inFile[id] ?? Decimal.zero) - (here[id] ?? Decimal.zero),
      }..removeWhere((_, change) => change == Decimal.zero);
      if (draws.isEmpty) continue;
      _changedDraws[row] = draws;
      for (final MapEntry(key: id, value: change) in draws.entries) {
        corrections[id] = (corrections[id] ?? Decimal.zero) + change;
      }
    }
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
        drawnFrom(currentSupplies.values, combinedIntakes, records);
    final drawnWith =
        drawnFrom(incomingSupplies.values, combinedIntakes, records);

    final adjById = <int, Decimal>{};
    final adjSum = <int, Decimal>{};
    for (final row in await _db.query('nikki_supply_adjustments')) {
      final supplyId = row['supplyItemId'] as int;
      final change = Decimal.parse(row['change'] as String);
      adjById[row['id'] as int] = change;
      adjSum[supplyId] = (adjSum[supplyId] ?? Decimal.zero) + change;
    }

    for (final MapEntry(key: row, value: item) in incomingSupplies.entries) {
      final rest = item.left -
          item.startedWith +
          (drawnInFile[item.id] ?? Decimal.zero) -
          (unwritten[item.id] ?? Decimal.zero);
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
                withDeleted(intake),
          ];
          final drawn = drawnFrom([
            item
          ], [
            ...storedIntakes,
            for (final intake in addedIntakes) intake._fullValues,
            ...relinked,
          ], records);
          row.values = item
              .withLeft(item.startedWith +
                  rest -
                  (drawn[item.id] ?? Decimal.zero) -
                  (corrections[item.id] ?? Decimal.zero))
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
      final expected =
          after.startedWith + rest + others - (drawn[item.id] ?? Decimal.zero);
      final leftWith =
          after.clampLeft(expected - (corrections[item.id] ?? Decimal.zero));
      if (after.clampLeft(expected) != leftWithout) {
        if (leftWith == leftWithout) {
          _leftAsBefore.add(row);
        } else if (leftWith == current.left && !row._isNews) {
          _leftAsShown.add(row);
        } else {
          row.state = MergeState.changed;
        }
      }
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
      'nikki_vials' => const {'supplyItemId'},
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
String _contentHash(
  String table,
  Map<String, Object?> values,
) {
  final ignore = _ignoreFor(table);
  final filled = [
    for (final column in values.keys.toList()..sort())
      if (values[column] case final value?
          when column != 'id' && !ignore.contains(column))
        [column, value],
  ];
  return '${sha256.convert(utf8.encode(jsonEncode(filled)))}';
}

/// @agent claude-opus-5-6
Map<String, Object?> _ruleIn(ScheduleChange change) => {
      for (final MapEntry(:key, :value) in change.toMap().entries)
        if (_changedRuleColumns.contains(key)) key: value,
    };
