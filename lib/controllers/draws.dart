import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

const _drawColumns = [
  'takenDose',
  'wastedAmount',
  'deadSpace',
  'medicationSupplyItemId',
  'consumableSupplyItemIds',
];

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Map<int, Decimal> drawnFrom(
  Iterable<SupplyItem> supplies,
  Iterable<MedicationIntake> intakes,
) {
  final medication = {
    for (final item in supplies.whereType<MedicationSupplyItem>())
      item.id: item,
  };
  final drawn = <int, Decimal>{};
  void draw(int id, Decimal amount) =>
      drawn[id] = (drawn[id] ?? Decimal.zero) + amount;

  for (final intake in intakes) {
    if (medication[intake.medicationSupplyItemId] case final item?) {
      final lost = (intake.wastedAmount ?? Decimal.zero) +
          (intake.deadSpace?.value ?? Decimal.zero) * microlitersToMilliliters;
      draw(item.id, intake.takenDose + item.getDose(lost));
    }
    for (final id in intake.consumableSupplyItemIds) {
      draw(id, Decimal.one);
    }
  }
  return drawn;
}

/// @agent gemini-4-neon
Map<int, Decimal> drawnFromRows(
  Iterable<SupplyItem> supplies,
  Iterable<Map<String, Object?>> intakeRows,
) {
  final medication = {
    for (final item in supplies.whereType<MedicationSupplyItem>())
      item.id: item,
  };
  final drawn = <int, Decimal>{};
  final decimals = <String, Decimal>{};
  final deadSpaces = <String, Decimal>{};
  final consumablesCache = <String, List<int>>{};
  Decimal parseDecimal(String raw) =>
      decimals.putIfAbsent(raw, () => Decimal.parse(raw));
  void draw(int id, Decimal amount) =>
      drawn[id] = (drawn[id] ?? Decimal.zero) + amount;

  for (final row in intakeRows) {
    final supplyId = row['medicationSupplyItemId'];
    if (supplyId is int) {
      if (medication[supplyId] case final item?) {
        var amount = parseDecimal(row['takenDose'] as String);
        final wasted = row['wastedAmount'];
        final deadSpace = row['deadSpace'];
        var lost = wasted is String ? parseDecimal(wasted) : Decimal.zero;
        if (deadSpace is String) {
          lost += deadSpaces.putIfAbsent(
            deadSpace,
            () =>
                DeadSpaceMapper.fromMap(
                  jsonDecode(deadSpace) as Map<String, dynamic>,
                ).value *
                microlitersToMilliliters,
          );
        }
        if (lost != Decimal.zero) amount += item.getDose(lost);
        draw(item.id, amount);
      }
    }
    final consumables = row['consumableSupplyItemIds'];
    if (consumables is String && consumables != '[]') {
      final ids = consumablesCache.putIfAbsent(
        consumables,
        () => [
          for (final id in jsonDecode(consumables) as List)
            if (id is int) id,
        ],
      );
      for (final id in ids) {
        draw(id, Decimal.one);
      }
    }
  }
  return drawn;
}

/// @agent gemini-4-neon
Future<void> recordUnexplainedStock(DatabaseExecutor db) async {
  final supplies = [
    for (final row in await db.query('supply_items'))
      SupplyItemMapper.fromMap(row),
  ];
  if (supplies.isEmpty) return;
  final intakeRows = await db.query(
    'medication_intakes',
    columns: _drawColumns,
    where:
        "medicationSupplyItemId IS NOT NULL OR consumableSupplyItemIds != '[]'",
  );
  final drawn = drawnFromRows(supplies, intakeRows);
  final adjusted = <int, Decimal>{};
  for (final row in await db.query('nikki_supply_adjustments')) {
    final id = row['supplyItemId'] as int;
    adjusted[id] =
        (adjusted[id] ?? Decimal.zero) + Decimal.parse(row['change'] as String);
  }
  final batch = db.batch();
  final now = clock.now().toUtc().toIso8601String();
  var writes = 0;
  for (final item in supplies) {
    final expected = item.startedWith +
        (adjusted[item.id] ?? Decimal.zero) -
        (drawn[item.id] ?? Decimal.zero);
    if (item.clampLeft(expected) == item.left) continue;
    batch.insert('nikki_supply_adjustments', {
      'id': randomId(),
      'supplyItemId': item.id,
      'change': '${item.left - expected}',
      'reason': 'edited',
      'dateTime': now,
    });
    writes++;
  }
  if (writes > 0) await batch.commit(noResult: true);
}

/// @agent gemini-4-neon
Future<void> settleStock(DatabaseExecutor db, Set<int> supplyIds) async {
  if (supplyIds.isEmpty) return;
  final supplies = {
    for (final row in await db.query('supply_items'))
      row['id'] as int: SupplyItemMapper.fromMap(row),
  };
  final touched = [
    for (final id in supplyIds)
      if (supplies[id] case final item?) item,
  ];
  if (touched.isEmpty) return;
  final intakeRows = await db.query(
    'medication_intakes',
    columns: _drawColumns,
    where:
        "medicationSupplyItemId IS NOT NULL OR consumableSupplyItemIds != '[]'",
  );
  final drawn = drawnFromRows(touched, intakeRows);
  final adjusted = <int, Decimal>{};
  for (final row in await db.query('nikki_supply_adjustments')) {
    final id = row['supplyItemId'] as int;
    if (!supplyIds.contains(id)) continue;
    adjusted[id] =
        (adjusted[id] ?? Decimal.zero) + Decimal.parse(row['change'] as String);
  }
  final batch = db.batch();
  for (final item in touched) {
    final left = item.startedWith +
        (adjusted[item.id] ?? Decimal.zero) -
        (drawn[item.id] ?? Decimal.zero);
    batch.update('supply_items', item.withLeft(left).toMap(),
        where: 'id = ?', whereArgs: [item.id]);
  }
  await batch.commit(noResult: true);
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
extension Stock on SupplyItem {
  Decimal get left => switch (this) {
        MedicationSupplyItem(:final remainingDose) => remainingDose,
        ConsumableSupplyItem(:final amount) => Decimal.fromInt(amount),
        _ => Decimal.zero,
      };

  Decimal get startedWith => switch (this) {
        MedicationSupplyItem(:final totalDose) => totalDose,
        _ => Decimal.zero,
      };

  Decimal clampLeft(Decimal left) => switch (this) {
        MedicationSupplyItem() => left.clamp(Decimal.zero, startedWith),
        ConsumableSupplyItem() => left < Decimal.zero ? Decimal.zero : left,
        _ => Decimal.zero,
      };

  SupplyItem withLeft(Decimal left) => switch (this) {
        final MedicationSupplyItem item => item.copyWith(
            usedDose: startedWith - clampLeft(left),
          ),
        final ConsumableSupplyItem item => item.copyWith(
            amount: clampLeft(left).toBigInt().toInt(),
          ),
        _ => this,
      };
}
