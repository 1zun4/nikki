import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:rational/rational.dart';
import 'package:sqflite/sqlite_api.dart';

const _drawColumns = [
  'id',
  'takenDateTime',
  'takenDose',
  'wastedAmount',
  'deadSpace',
  'medicationSupplyItemId',
  'consumableSupplyItemIds',
];

/// @agent claude-opus-5-6
class VialRecords {
  final Map<int, Vial> vials;
  final Map<int, List<VialLiquid>> liquids;
  final Map<int, List<SupplyAdjustment>> adjustments;
  final Map<int, List<IntakeSupply>> intakeSupplies;

  const VialRecords({
    this.vials = const {},
    this.liquids = const {},
    this.adjustments = const {},
    this.intakeSupplies = const {},
  });

  static Future<VialRecords> load(DatabaseExecutor db) async => VialRecords(
        vials: {
          for (final row in await db.query('nikki_vials'))
            row['id'] as int: Vial.fromMap(row),
        },
        liquids: (await db.query('nikki_vial_liquids'))
            .map(VialLiquid.fromMap)
            .groupListsBy((liquid) => liquid.vialId),
        adjustments: (await db.query('nikki_supply_adjustments'))
            .map(SupplyAdjustment.fromMap)
            .groupListsBy((change) => change.supplyItemId),
        intakeSupplies: (await db.query('nikki_intake_supplies'))
            .map(IntakeSupply.fromMap)
            .groupListsBy((part) => part.intakeId),
      );

  Decimal adjusted(int supplyId) => (adjustments[supplyId] ?? const [])
      .fold(Decimal.zero, (sum, it) => sum + it.change);

  Decimal leftOf(SupplyItem item, Map<int, Decimal> drawn) =>
      item.startedWith + adjusted(item.id) - (drawn[item.id] ?? Decimal.zero);
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Map<int, VialHistory> vialHistories(
  Iterable<SupplyItem> supplies,
  Iterable<Map<String, Object?>> intakeRows, [
  VialRecords records = const VialRecords(),
]) {
  final doses = {
    for (final item in supplies.whereType<MedicationSupplyItem>())
      item.id: <VialDose>[],
  };
  final decimals = <String, Decimal>{};
  final deadSpaces = <String, Decimal>{};
  Decimal parseDecimal(String raw) =>
      decimals.putIfAbsent(raw, () => Decimal.parse(raw));

  for (final row in intakeRows) {
    final intakeId = row['id'] as int;
    final time = switch (row['takenDateTime']) {
      final String raw => DateTime.parse(raw).toUtc(),
      _ => null,
    };
    var amount = parseDecimal(row['takenDose'] as String);
    IntakeSupply? main;
    for (final part in records.intakeSupplies[intakeId] ?? const []) {
      if (part.isMain) {
        main = part;
        continue;
      }
      amount -= part.amount;
      doses[part.supplyItemId]?.add(VialDose(
        id: part.id,
        intakeId: intakeId,
        time: time,
        amount: part.amount,
        strength: part.strength,
      ));
    }
    final supplyId = row['medicationSupplyItemId'];
    final own = doses[supplyId];
    if (own == null) continue;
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
    own.add(VialDose(
      id: intakeId,
      intakeId: intakeId,
      time: time,
      amount: amount,
      lost: lost,
      strength:
          (main?.supplyItemId ?? supplyId) == supplyId ? main?.strength : null,
    ));
  }

  return {
    for (final item in supplies.whereType<MedicationSupplyItem>())
      item.id: VialHistory(
        item,
        vial: records.vials[item.id],
        liquids: records.liquids[item.id] ?? const [],
        adjustments: records.adjustments[item.id] ?? const [],
        doses: doses[item.id]!,
      ),
  };
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Map<int, Decimal> drawnFrom(
  Iterable<SupplyItem> supplies,
  Iterable<Map<String, Object?>> intakeRows, [
  VialRecords records = const VialRecords(),
]) {
  final drawn = {
    for (final MapEntry(key: id, value: history)
        in vialHistories(supplies, intakeRows, records).entries)
      if (history.doses.isNotEmpty) id: history.drawn,
  };
  final consumablesCache = <String, List<int>>{};
  for (final row in intakeRows) {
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
        drawn[id] = (drawn[id] ?? Decimal.zero) + Decimal.one;
      }
    }
  }
  return drawn;
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<List<Map<String, Object?>>> drawIntakes(DatabaseExecutor db) => db.query(
      'medication_intakes',
      columns: _drawColumns,
      where:
          "medicationSupplyItemId IS NOT NULL OR consumableSupplyItemIds != '[]' "
          'OR id IN (SELECT intakeId FROM nikki_intake_supplies '
          'WHERE id != intakeId)',
    );

/// @agent claude-opus-5-6
Future<Map<int, VialHistory>> readVialHistories(
  DatabaseExecutor db,
  Set<int> supplyIds, [
  VialRecords? records,
]) async {
  final ids = supplyIds.join(',');
  return vialHistories(
    [
      for (final row in await db.query('supply_items', where: 'id IN ($ids)'))
        SupplyItemMapper.fromMap(row),
    ],
    await db.query(
      'medication_intakes',
      columns: _drawColumns,
      where: 'medicationSupplyItemId IN ($ids) '
          'OR id IN (SELECT intakeId FROM nikki_intake_supplies '
          'WHERE supplyItemId IN ($ids))',
    ),
    records ?? await VialRecords.load(db),
  );
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<void> recordUnexplainedStock(DatabaseExecutor db) async {
  final supplies = [
    for (final row in await db.query('supply_items'))
      SupplyItemMapper.fromMap(row),
  ];
  if (supplies.isEmpty) return;
  final records = await VialRecords.load(db);
  final drawn = drawnFrom(supplies, await drawIntakes(db), records);
  final batch = db.batch();
  final now = clock.now().toUtc();
  var writes = 0;
  for (final item in supplies) {
    final expected = records.leftOf(item, drawn);
    if (item.clampLeft(expected) == item.left) continue;
    batch.insert(
      'nikki_supply_adjustments',
      SupplyAdjustment(
        id: randomId(),
        supplyItemId: item.id,
        change: item.left - expected,
        reason: 'edited',
        dateTime: now,
      ).toMap(),
    );
    writes++;
  }
  if (writes > 0) await batch.commit(noResult: true);
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<void> settleStock(DatabaseExecutor db, Set<int> supplyIds) async {
  if (supplyIds.isEmpty) return;
  final touched = [
    for (final row in await db.query('supply_items'))
      if (supplyIds.contains(row['id'])) SupplyItemMapper.fromMap(row),
  ];
  if (touched.isEmpty) return;
  final records = await VialRecords.load(db);
  final intakes = await drawIntakes(db);
  final histories = vialHistories(touched, intakes, records);
  final drawn = drawnFrom(
    touched.whereType<ConsumableSupplyItem>(),
    intakes,
  );
  final batch = db.batch();
  for (final item in touched) {
    final settled = switch (histories[item.id]) {
      final history? => history.item.copyWith(
          usedDose: item.startedWith - item.clampLeft(history.left),
          dosePerUnit: history.keepsStrengths
              ? history.now.strength.value?.stored ?? history.item.dosePerUnit
              : history.item.dosePerUnit,
        ),
      null => item.withLeft(records.leftOf(item, drawn)),
    };
    batch.update('supply_items', settled.toMap(),
        where: 'id = ?', whereArgs: [item.id]);
  }
  _batchIntakeSupplies(batch, histories.values, records);
  await batch.commit(noResult: true);
}

/// @agent claude-opus-5-6
Future<void> recordIntakeSupplies(
    DatabaseExecutor db, Set<int> supplyIds) async {
  if (supplyIds.isEmpty) return;
  final records = await VialRecords.load(db);
  final histories = await readVialHistories(db, supplyIds, records);
  final batch = db.batch();
  _batchIntakeSupplies(batch, histories.values, records);
  await batch.commit(noResult: true);
}

/// @agent claude-opus-5-6
void _batchIntakeSupplies(
  Batch batch,
  Iterable<VialHistory> histories,
  VialRecords records,
) {
  for (final history in histories) {
    final strengths = <Rational, Decimal>{};
    for (final step in history.steps) {
      final dose = step.dose;
      if (dose == null) continue;
      final part = IntakeSupply(
        id: dose.id,
        intakeId: dose.intakeId,
        supplyItemId: history.item.id,
        amount: dose.amount,
        strength: dose.strength ??
            switch (step.after.strength.value) {
              final it? => strengths.putIfAbsent(it, () => it.stored),
              null => null,
            },
      );
      final before = records.intakeSupplies[dose.intakeId]
          ?.firstWhereOrNull((it) => it.id == dose.id);
      if (const MapEquality<String, Object?>()
          .equals(before?.toMap(), part.toMap())) {
        continue;
      }
      batch.insert('nikki_intake_supplies', part.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }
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
