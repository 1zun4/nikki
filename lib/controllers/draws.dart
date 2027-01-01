import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:rational/rational.dart';
import 'package:sqflite/sqlite_api.dart';

const _mostSearched = 50;

const _drawColumns = [
  'id',
  'takenDateTime',
  'takenDose',
  'wastedAmount',
  'deadSpace',
  'medicationSupplyItemId',
  'consumableSupplyItemIds',
];

String _drawsFrom(String supplyIds) => 'medicationSupplyItemId IN ($supplyIds) '
    'OR id IN (SELECT intakeId FROM nikki_intake_supplies '
    'WHERE supplyItemId IN ($supplyIds))';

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

  static Future<VialRecords> load(
    DatabaseExecutor db, [
    Set<int>? supplyIds,
  ]) async {
    final ids = supplyIds?.join(',');
    return VialRecords(
      vials: {
        for (final row in await db.query('nikki_vials',
            where: ids == null ? null : 'id IN ($ids)'))
          row['id'] as int: Vial.fromMap(row),
      },
      liquids: (await db.query('nikki_vial_liquids',
              where: ids == null ? null : 'vialId IN ($ids)'))
          .map(VialLiquid.fromMap)
          .groupListsBy((liquid) => liquid.vialId),
      adjustments: (await db.query('nikki_supply_adjustments',
              where: ids == null ? null : 'supplyItemId IN ($ids)'))
          .map(SupplyAdjustment.fromMap)
          .groupListsBy((change) => change.supplyItemId),
      intakeSupplies: (await db.query('nikki_intake_supplies',
              where: ids == null
                  ? null
                  : 'intakeId IN (SELECT id FROM medication_intakes '
                      'WHERE ${_drawsFrom(ids)})'))
          .map(IntakeSupply.fromMap)
          .groupListsBy((part) => part.intakeId),
    );
  }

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
  final withSyringe = {
    for (final item in supplies.whereType<MedicationSupplyItem>())
      if (records.vials[item.id] == null ||
          records.vials[item.id]!.pen == null &&
              item.measureOf(null) == Measure.milliliters)
        item.id,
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
    if (deadSpace is String && withSyringe.contains(supplyId)) {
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

/// @agent claude-opus-5-6
Future<Map<int, List<int>>> dosesBySupply(DatabaseExecutor db) async {
  final doses = <int, List<int>>{};
  final mains = <int, int>{};
  for (final row in await db.query(
    'medication_intakes',
    columns: ['id', 'medicationSupplyItemId', 'consumableSupplyItemIds'],
  )) {
    final dose = row['id'] as int;
    if (row['medicationSupplyItemId'] case final int id) {
      mains[dose] = id;
      (doses[id] ??= []).add(dose);
    }
    if (row['consumableSupplyItemIds'] case final String raw when raw != '[]') {
      for (final id in jsonDecode(raw) as List) {
        if (id is int) (doses[id] ??= []).add(dose);
      }
    }
  }
  for (final row in await db.query(
    'nikki_intake_supplies',
    columns: ['intakeId', 'supplyItemId'],
    where: 'supplyItemId IS NOT NULL',
  )) {
    final dose = row['intakeId'] as int;
    final id = row['supplyItemId'] as int;
    if (mains[dose] != id) (doses[id] ??= []).add(dose);
  }
  return doses;
}

/// @agent claude-opus-5-6
Future<void> shareCommonSupplies(DatabaseExecutor db) async {
  final owners = await ownersIn(db, 'supply_items');
  if (owners.isEmpty) return;
  final people = await ownersIn(db, 'medication_intakes');
  final doses = await dosesBySupply(db);
  for (final MapEntry(key: id, value: owner) in owners.entries) {
    if ((doses[id] ?? const [])
        .any((it) => (people[it] ?? yourself) != owner)) {
      await keepFor(db, 'supply_items', id, person: null);
    }
  }
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<List<Map<String, Object?>>> drawIntakes(
  DatabaseExecutor db, [
  Iterable<SupplyItem>? supplies,
]) {
  final vials = supplies?.whereType<MedicationSupplyItem>();
  final consumables = supplies?.whereType<ConsumableSupplyItem>();
  return db.query(
    'medication_intakes',
    columns: _drawColumns,
    where: [
      vials == null
          ? 'medicationSupplyItemId IS NOT NULL '
              'OR id IN (SELECT intakeId FROM nikki_intake_supplies '
              'WHERE id != intakeId)'
          : _drawsFrom(vials.map((item) => item.id).join(',')),
      if (consumables == null || consumables.length > _mostSearched)
        "consumableSupplyItemIds != '[]'"
      else
        for (final item in consumables)
          "consumableSupplyItemIds LIKE '%${item.id}%'",
    ].join(' OR '),
  );
}

/// @agent claude-opus-5-6
Future<Map<int, VialHistory>> readVialHistories(
  DatabaseExecutor db,
  Set<int> supplyIds, [
  VialRecords? records,
]) async {
  final supplies = await readSupplies(db, supplyIds);
  return vialHistories(
    supplies,
    await drawIntakes(db, supplies),
    records ?? await VialRecords.load(db, supplyIds),
  );
}

/// @agent claude-opus-5-6
Future<void> openVials(
  DatabaseExecutor db,
  Set<int> supplyIds, {
  required Date on,
}) =>
    db.rawUpdate(
      '''
      UPDATE nikki_vials SET
        stage = ?,
        openedOn = CASE WHEN openedOn IS NULL AND NOT EXISTS (
          SELECT 1 FROM medication_intakes AS intake
          WHERE intake.medicationSupplyItemId = nikki_vials.supplyItemId
          OR intake.id IN (
            SELECT part.intakeId FROM nikki_intake_supplies AS part
            WHERE part.supplyItemId = nikki_vials.supplyItemId
          )
        ) THEN ? ELSE openedOn END
      WHERE stage = ? AND supplyItemId IN (${supplyIds.join(',')})
      ''',
      [VialStage.inUse.name, '$on', VialStage.reserve.name],
    );

/// @agent claude-opus-5-6
Future<List<SupplyItem>> readSupplies(
  DatabaseExecutor db, [
  Set<int>? ids,
]) async =>
    [
      for (final row in await db.query('supply_items',
          where: ids == null ? null : 'id IN (${ids.join(',')})'))
        SupplyItemMapper.fromMap(row),
    ];

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<void> recordUnexplainedStock(
  DatabaseExecutor db, [
  Set<int>? supplyIds,
]) async {
  final supplies = await readSupplies(db, supplyIds);
  if (supplies.isEmpty) return;
  final records = await VialRecords.load(db, supplyIds);
  final drawn = drawnFrom(
    supplies,
    await drawIntakes(db, supplyIds == null ? null : supplies),
    records,
  );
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
  final touched = await readSupplies(db, supplyIds);
  if (touched.isEmpty) return;
  final records = await VialRecords.load(db, supplyIds);
  final intakes = await drawIntakes(db, touched);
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
  final records = await VialRecords.load(db, supplyIds);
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
        measure: history.measure,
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
