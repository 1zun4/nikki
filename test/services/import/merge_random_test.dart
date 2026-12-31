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
void main() {
  tzdata.initializeTimeZones();

  for (var seed = 0; seed < 10; seed++) {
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
                random.nextBool())
              row,
        };
        await merge.apply(ticked, preferences);

        final after = await db.dump();
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        for (final table in before.keys) {
          expect(_ids(after[table]!), containsAll(_ids(before[table]!)));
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
Future<void> _expectStockAddsUp(Database db) async {
  final supplies = await db.supplies();
  final drawn = drawnFrom(supplies.values, (await db.intakes()).values);
  for (final item in supplies.values) {
    var left = item.startedWith - (drawn[item.id] ?? Decimal.zero);
    for (final row in await db.query('nikki_supply_adjustments',
        where: 'supplyItemId = ?', whereArgs: [item.id])) {
      left += Decimal.parse(row['change'] as String);
    }
    expect(item.left, left, reason: item.name);
  }
}

/// @agent claude-opus-5-6
Future<void> _editNikki(Database db, Random random, int round) async {
  final intakes = (await db.intakes()).values.toList();
  final supplies = await db.supplies();
  final schedules = (await db.schedules()).keys.toList();
  switch (random.nextInt(5)) {
    case 0 when supplies.containsKey(vial) && intakes.isNotEmpty:
      final own = intakes.first.copyWith(
        id: 1768000000000 + round,
        scheduleId: null,
        takenDose: Decimal.fromInt(1 + random.nextInt(5)),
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
  }
}

/// @agent claude-opus-5-6
class _Mona {
  final Random _random;
  final Map<String, dynamic> backup = monaBackup(27);
  int _next = firstDose + 100000;

  _Mona(this._random) {
    _supply(vial)!['totalDose'] = '100000';
    _supply(syringes)!['amount'] = 5000;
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
      item['usedDose'] =
          '${Decimal.parse(item['usedDose']) + Decimal.fromInt(sign) * (Decimal.parse(dose['takenDose']) + lost * Decimal.fromInt(40))}';
    }
    final pieces = (jsonDecode(dose['consumableSupplyItemIds']) as List)
        .where((id) => id == syringes)
        .length;
    if (_supply(syringes) case final box?) box['amount'] -= sign * pieces;
  }

  void edit() {
    final dose = _intakes[_random.nextInt(_intakes.length)];
    switch (_random.nextInt(7)) {
      case 0 || 1 || 2:
        final added = {
          ..._intakes.first,
          'id': _next++,
          'takenDose': '${1 + _random.nextInt(9)}',
          'medicationSupplyItemId': _supply(vial)?['id'],
        };
        _intakes.add(added);
        _take(added, 1);
      case 3:
        _take(dose, -1);
        dose['takenDose'] = '${1 + _random.nextInt(9)}';
        _take(dose, 1);
      case 4:
        rowsOf(backup, 'medication_schedules').first['name'] = 'Shot $_next';
        _next++;
      case 5:
        _supply(syringes)?['amount'] = 3000 + _random.nextInt(1000);
      case 6 when _intakes.length > 3:
        _take(dose, -1);
        _intakes.remove(dose);
    }
  }
}
