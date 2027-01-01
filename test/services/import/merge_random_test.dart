import 'dart:convert';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';
import 'mona_backups.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  tzdata.initializeTimeZones();

  for (final seed in [for (var it = 0; it < 10; it++) it, 34, 53, 64, 77]) {
    test('random edits on both sides, $seed', () async {
      SharedPreferences.setMockInitialValues({});
      final random = Random(seed);
      final db = await AppDatabase.getInstance().database;
      final preferences = await PreferencesService.init();
      final mona = _Mona(random);
      final files = <String>[];

      for (var round = 0; round < 12; round++) {
        for (var i = random.nextInt(5); i >= 0; i--) {
          mona.edit();
        }
        files.add(jsonEncode(mona.backup));
        if (round > 0) await _editNikki(db, random, round);

        final file = random.nextInt(4) == 0
            ? files[random.nextInt(files.length)]
            : files.last;
        Future<Merge> prepare() async {
          final incoming =
              await const MonaBackup().read(utf8.encode(file), dayStart: 240);
          return Merge.prepare(db, 'mona', incoming!.rows);
        }

        final before = await db.dump();
        final merge = await prepare();
        final ticked = {
          for (final row in merge.rows)
            if (const {MergeState.changed, MergeState.deletedHere}
                    .contains(row.state) &&
                row.table != 'nikki_schedule_states' &&
                random.nextBool())
              row,
        };
        final correctedDoses = {
          for (final row in ticked)
            if (row.table == 'medication_intakes') row.id,
        };
        final strengthsFromDeletedVials = {
          for (final part in before['nikki_intake_supplies']!)
            if (part['supplyItemId'] == null &&
                correctedDoses.contains(part['intakeId']))
              part['id'],
        };
        final shown = {
          if (correctedDoses.isEmpty)
            for (final row in ticked)
              if (row.table == 'supply_items') row.id: row.values,
        };
        await merge.apply(ticked, preferences);

        final after = await db.dump();
        for (final row in after['supply_items']!) {
          if (shown[row['id']] case final values?) {
            expect({for (final column in values.keys) column: row[column]},
                values);
          }
        }
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        for (final table in before.keys) {
          if (table == 'nikki_supply_adjustments') continue;
          final lost = _ids(before[table]!).difference(_ids(after[table]!));
          expect(
            table == 'nikki_intake_supplies'
                ? lost.difference(strengthsFromDeletedVials)
                : lost,
            isEmpty,
            reason: table,
          );
        }

        final again = await prepare();
        for (final row in again.rows) {
          expect(row.state, isNot(MergeState.added));
          if (ticked.any((it) => it.id == row.id)) {
            expect(row.state, MergeState.present, reason: '${row.differences}');
          }
        }
        await again.apply({}, preferences);
        expect(await db.dump(), after);
        await _expectStockAddsUp(db);
      }
    });
  }
}

/// @agent claude-opus-5-6
Set<Object?> _ids(List<Map<String, Object?>> rows) =>
    {for (final row in rows) row['id']};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> _expectStockAddsUp(Database db) async {
  final supplies = await db.supplies();
  final drawn =
      drawnFrom(supplies.values, await db.query('medication_intakes'));
  for (final item in supplies.values) {
    var left = item.startedWith - (drawn[item.id] ?? Decimal.zero);
    for (final row in await db.query('nikki_supply_adjustments',
        where: 'supplyItemId = ?', whereArgs: [item.id])) {
      left += Decimal.parse(row['change'] as String);
    }
    expect(item.left, item.clampLeft(left), reason: item.name);
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> _editNikki(Database db, Random random, int round) async {
  final intakes = (await db.intakes()).values.toList();
  final supplies = await db.supplies();
  final schedules = (await db.schedules()).keys.toList();
  switch (random.nextInt(9)) {
    case 0 when supplies.containsKey(vial) && intakes.isNotEmpty:
      final own = intakes.first.copyWith(
        id: 1768000000000 + round,
        scheduleId: null,
        takenDose: Decimal.fromInt(1 + random.nextInt(15)),
        wastedAmount: null,
        deadSpace: null,
        medicationSupplyItemId: vial,
        consumableSupplyItemIds: [],
      );
      await db.insert('medication_intakes', own.toMap());
      final item = supplies[vial]!;
      await db.update(
          'supply_items', item.withLeft(item.left - own.takenDose).toMap(),
          where: 'id = ?', whereArgs: [vial]);
    case 1 when schedules.isNotEmpty:
      await db.update('medication_schedules', {'name': 'Mine $round'},
          where: 'id = ?',
          whereArgs: [schedules[random.nextInt(schedules.length)]]);
    case 2 when schedules.isNotEmpty:
      await db.delete('medication_schedules',
          where: 'id = ?',
          whereArgs: [schedules[random.nextInt(schedules.length)]]);
    case 3 when intakes.isNotEmpty:
      await db.update('medication_intakes', {'notes': 'Mine $round'},
          where: 'id = ?',
          whereArgs: [intakes[random.nextInt(intakes.length)].id]);
    case 4 when supplies.isNotEmpty && random.nextInt(3) == 0:
      await db.delete('supply_items', where: 'id = ?', whereArgs: [
        supplies.keys.elementAt(random.nextInt(supplies.length))
      ]);
    case 5 when supplies.containsKey(vial):
      final item = supplies[vial]!;
      final nextLeft = random.nextBool()
          ? Decimal.zero
          : Decimal.fromInt(random.nextInt(120));
      await db.update('supply_items', item.withLeft(nextLeft).toMap(),
          where: 'id = ?', whereArgs: [vial]);
    case 6 when intakes.length > 1:
      final victim = intakes[random.nextInt(intakes.length)];
      await db.delete('medication_intakes',
          where: 'id = ?', whereArgs: [victim.id]);
    case 7 when intakes.isNotEmpty:
      final target = intakes[random.nextInt(intakes.length)];
      await db.update(
        'medication_intakes',
        {'takenDose': '${1 + random.nextInt(12)}'},
        where: 'id = ?',
        whereArgs: [target.id],
      );
    case 8 when supplies.containsKey(vial):
      await db.update('supply_items',
          _supplyEdit(random, 'Mine $round', supplies[vial]!.toMap()),
          where: 'id = ?', whereArgs: [vial]);
  }
}

/// @agent claude-opus-5-6
Map<String, Object?> _supplyEdit(
        Random random, String name, Map<String, Object?> item) =>
    switch (random.nextInt(3)) {
      0 => {'name': name},
      1 => {
          'totalDose':
              '${Decimal.parse(item['usedDose'] as String) + Decimal.fromInt(1 + random.nextInt(100))}',
        },
      _ => {'dosePerUnit': '${20 + random.nextInt(40)}'},
    };

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _Mona {
  final Random _random;
  final Map<String, dynamic> backup = monaBackup(27);
  int _next = firstDose + 100000;

  _Mona(this._random) {
    _supply(vial)!['totalDose'] = '120';
    _supply(syringes)!['amount'] = 15;
  }

  List<Map<String, dynamic>> get _intakes =>
      rowsOf(backup, 'medication_intakes');

  Map<String, dynamic>? _supply(int id) => rowsOf(backup, 'supply_items')
      .where((row) => row['id'] == id)
      .firstOrNull;

  void _take(Map<String, dynamic> dose, int sign) {
    final item = _supply(vial);
    if (item != null && dose['medicationSupplyItemId'] == vial) {
      final lost = Decimal.parse(dose['wastedAmount'] ?? '0') +
          (dose['deadSpace'] == null ? Decimal.zero : Decimal.parse('0.05'));
      final total = Decimal.parse(item['totalDose'] as String);
      final nextUsed = Decimal.parse(item['usedDose'] as String) +
          Decimal.fromInt(sign) *
              (Decimal.parse(dose['takenDose'] as String) +
                  lost * Decimal.parse(item['dosePerUnit'] as String));
      item['usedDose'] = '${nextUsed.clamp(Decimal.zero, total)}';
    }
    final pieces = (jsonDecode(dose['consumableSupplyItemIds']) as List)
        .where((id) => id == syringes)
        .length;
    if (_supply(syringes) case final box?) {
      final next = (box['amount'] as int) - sign * pieces;
      box['amount'] = next < 0 ? 0 : next;
    }
  }

  void edit() {
    final dose = _intakes[_random.nextInt(_intakes.length)];
    switch (_random.nextInt(8)) {
      case 0 || 1 || 2:
        final added = {
          ..._intakes.first,
          'id': _next++,
          'takenDose': '${1 + _random.nextInt(15)}',
          'medicationSupplyItemId': _supply(vial)?['id'],
        };
        _intakes.add(added);
        _take(added, 1);
      case 3:
        _take(dose, -1);
        dose['takenDose'] = '${1 + _random.nextInt(15)}';
        _take(dose, 1);
      case 4:
        rowsOf(backup, 'medication_schedules').first['name'] = 'Shot $_next';
        _next++;
      case 5:
        _supply(syringes)?['amount'] = _random.nextInt(25);
      case 6 when _intakes.length > 3:
        _take(dose, -1);
        _intakes.remove(dose);
      case 7:
        final item = _supply(vial);
        item?.addAll(_supplyEdit(_random, 'Vial ${_next++}', item));
    }
  }
}
