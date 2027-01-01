import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/supply_batch.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:rational/rational.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
class _Refused implements Exception {
  final VialProblem problem;

  const _Refused(this.problem);
}

/// @agent claude-opus-5-6
class VialStore {
  final Database _db;

  final int person;

  const VialStore(this._db, {this.person = yourself});

  Future<List<Vial>> vials() async => [
        for (final row in await _db.query('nikki_vials',
            where: visibleRows('nikki_vials', person: person), orderBy: 'id'))
          Vial.fromMap(row),
      ];

  Future<List<MixingLiquid>> bottles() async => [
        for (final row in await _db.query('nikki_mixing_liquids',
            where: visibleRows('nikki_mixing_liquids', person: person),
            orderBy: 'id'))
          MixingLiquid.fromMap(row),
      ];

  Future<Rational> leftIn(MixingLiquid bottle) => _leftIn(_db, bottle);

  Future<VialHistory?> history(int supplyItemId) => _history(_db, supplyItemId);

  Future<List<IntakeSupply>> vialsOfDose(int intakeId) async => [
        for (final row in await _db.query('nikki_intake_supplies',
            where: 'intakeId = ?', whereArgs: [intakeId], orderBy: 'id'))
          IntakeSupply.fromMap(row),
      ];

  Future<List<IntakeSupply>> partsOfDeletedVials() async => [
        for (final row in await _db.query('nikki_intake_supplies',
            where: 'supplyItemId IS NULL'))
          IntakeSupply.fromMap(row),
      ];

  Future<List<SupplyBatch>> batches() async => [
        for (final row in await _db.query('nikki_batches',
            where: visibleRows('nikki_batches', person: person), orderBy: 'id'))
          SupplyBatch.fromMap(row),
      ];

  Future<void> saveBatch(SupplyBatch batch) =>
      _save(_db, 'nikki_batches', batch.toMap());

  Future<void> deleteBatch(int id) =>
      _db.delete('nikki_batches', where: 'id = ?', whereArgs: [id]);

  Future<void> saveBottle(MixingLiquid bottle) =>
      _save(_db, 'nikki_mixing_liquids', bottle.toMap());

  Future<void> deleteBottle(int id) =>
      _db.delete('nikki_mixing_liquids', where: 'id = ?', whereArgs: [id]);

  Future<void> saveVial(Vial vial) => _save(_db, 'nikki_vials', vial.toMap());

  Future<void> track(MedicationSupplyItem item) => _db.transaction((txn) async {
        await recordUnexplainedStock(txn, {item.id});
        await _save(txn, 'nikki_vials', VialHistory(item).startedVial.toMap());
      });

  Future<void> deletePowder(int id) => _db.delete('nikki_vials',
      where: 'id = ? AND supplyItemId IS NULL', whereArgs: [id]);

  Future<void> addBottles(MixingLiquid bottle,
          {int count = 1, SupplyBatch? batch, int? keptFor}) =>
      _db.transaction((txn) async {
        await _addBatch(txn, batch, keptFor: keptFor);
        for (var i = 0; i < count; i++) {
          final id = randomId();
          await txn.insert('nikki_mixing_liquids',
              {...bottle.toMap(), 'id': id, 'batchId': batch?.id});
          await keepFor(txn, 'nikki_mixing_liquids', id, person: keptFor);
        }
      });

  Future<void> setStage(Stocked part, VialStage stage) {
    final today = Date.today();
    return _db.transaction((txn) async {
      switch (part) {
        case StockedItem(:final id):
          if (part.stage == VialStage.reserve && stage == VialStage.inUse) {
            await openVials(txn, {id}, on: today);
            return;
          }
          final vial = (await _history(txn, id))!.startedVial;
          await _save(txn, 'nikki_vials',
              vial.withColumns({'stage': stage.name}).toMap());
        case StockedPowder(:final id):
          await txn.update('nikki_vials', {'stage': stage.name},
              where: 'id = ? AND supplyItemId IS NULL', whereArgs: [id]);
        case StockedBottle(:final id):
          if (part.stage == VialStage.reserve && stage == VialStage.inUse) {
            await _openBottle(txn, id, today);
            return;
          }
          await txn.update('nikki_mixing_liquids', {'stage': stage.name},
              where: 'id = ?', whereArgs: [id]);
      }
    });
  }

  Future<void> markEmpty(Stocked part) => part is StockedItem
      ? adjust(part.id, left: Decimal.zero, reason: AdjustmentReason.counted)
      : setStage(part, VialStage.empty);

  Future<void> bringBack(Stocked part) => setStage(
        part,
        switch (part) {
          StockedPowder() => VialStage.powder,
          _ => part.isUntouched ? VialStage.reserve : VialStage.inUse,
        },
      );

  Future<VialProblem?> addVials(
    Vial vial, {
    int count = 1,
    SupplyBatch? batch,
    int? keptFor,
    Decimal? left,
  }) =>
      _unlessRefused(
        (txn) async {
          await _addBatch(txn, batch, keptFor: keptFor);
          final strength = vial.startStrength;
          for (var i = 0; i < count; i++) {
            final id = randomId();
            final powder = vial.withColumns({'id': id, 'batchId': batch?.id});
            if (vial.stage == VialStage.powder) {
              if (strength != null) {
                throw const _Refused(VialProblem.noDose);
              }
              _checkAmount(powder);
              await txn.insert('nikki_vials', powder.toMap());
              await keepFor(txn, 'nikki_vials', id, person: keptFor);
            } else {
              if (strength == null || strength <= Rational.zero) {
                throw const _Refused(VialProblem.noStrength);
              }
              await _fill(txn, powder, strength,
                  stage: vial.stage, mixedOn: vial.mixedOn);
              await keepFor(txn, 'supply_items', id, person: keptFor);
              if (left != null) {
                await _correctLeft(txn, (await _history(txn, id))!, left);
                await settleStock(txn, {id});
              }
            }
          }
        },
      );

  Future<VialProblem?> mix(
    Vial powder,
    List<VialLiquid> liquids, {
    required DateTime mixedOn,
  }) =>
      _unlessRefused((txn) async {
        if (powder.stage != VialStage.powder || powder.supplyItemId != null) {
          throw ArgumentError.value(powder.stage, 'powder');
        }
        final mixed = liquids.fold(
          VialContents.powder(powder.amount ?? Decimal.zero),
          (contents, liquid) => contents.withLiquid(liquid.volume),
        );
        if (mixed.strength.value == null) {
          throw _Refused(mixed.strength.problem!);
        }
        await _fill(txn, powder, mixed.strength.value!,
            stage: VialStage.inUse, mixedOn: mixedOn, isMixed: true);
        for (final liquid in liquids) {
          await txn.insert('nikki_vial_liquids', {
            ...liquid.toMap(),
            'vialId': powder.id,
            'time': mixedOn.toUtc().toIso8601String(),
          });
        }
        await _drawFromBottles(txn, liquids);
      });

  Future<VialProblem?> addLiquid(VialLiquid liquid) =>
      _changeLiquids(liquid.vialId, (before) {
        if (!before.takesLiquid) {
          throw const _Refused(VialProblem.takesNoLiquid);
        }
        if (before.now.amount.round(scale: 12) <= Decimal.zero) {
          throw const _Refused(VialProblem.empty);
        }
        if (before.isAtMixing(liquid)) {
          throw const _Refused(VialProblem.beforeMixing);
        }
        return [...before.liquids, liquid];
      });

  Future<VialProblem?> changeLiquid(VialLiquid liquid) =>
      _changeLiquids(liquid.vialId, (before) {
        final previous = before.liquids.firstWhere((it) => it.id == liquid.id);
        if (before.isAtMixing(previous) != before.isAtMixing(liquid)) {
          throw const _Refused(VialProblem.beforeMixing);
        }
        return [
          for (final it in before.liquids)
            if (it.id == liquid.id) liquid else it,
        ];
      });

  Future<VialProblem?> deleteLiquid(VialLiquid liquid) =>
      _changeLiquids(liquid.vialId, (before) {
        if (before.isAtMixing(liquid)) {
          throw const _Refused(VialProblem.notMixed);
        }
        return [
          for (final it in before.liquids)
            if (it.id != liquid.id) it,
        ];
      });

  Future<VialProblem?> adjust(
    int supplyItemId, {
    required Decimal left,
    required AdjustmentReason reason,
    DateTime? time,
    String? note,
  }) =>
      _changeStock(
        supplyItemId,
        (txn, before) => _correctLeft(txn, before, left,
            reason: reason, time: time, note: note),
      );

  Future<void> _correctLeft(
    Transaction txn,
    VialHistory before,
    Decimal left, {
    AdjustmentReason reason = AdjustmentReason.counted,
    DateTime? time,
    String? note,
  }) async {
    if (left < Decimal.zero) throw const _Refused(VialProblem.notPositive);
    if (left > before.item.totalDose) {
      throw const _Refused(VialProblem.moreThanItHeld);
    }
    if (left == before.left) return;
    await txn.insert(
      'nikki_supply_adjustments',
      SupplyAdjustment(
        id: randomId(),
        supplyItemId: before.item.id,
        change: left - before.left,
        reason: reason.name,
        dateTime: time ?? clock.now(),
        note: note,
      ).toMap(),
    );
  }

  Future<VialProblem?> deleteAdjustment(SupplyAdjustment adjustment) =>
      _changeStock(
        adjustment.supplyItemId,
        (txn, _) => txn.delete('nikki_supply_adjustments',
            where: 'id = ?', whereArgs: [adjustment.id]),
      );

  Future<VialProblem?> correctStart(
    int supplyItemId, {
    required Decimal totalDose,
    required Rational strength,
    Molecule? molecule,
    PenKind? pen,
    Rational? sprayVolume,
  }) =>
      _changeStock(supplyItemId, (txn, before) async {
        if (totalDose <= Decimal.zero || strength <= Rational.zero) {
          throw const _Refused(VialProblem.notPositive);
        }
        final after = before.withStart(
          totalDose: totalDose,
          strength: strength,
          molecule: molecule,
          pen: pen,
          sprayVolume: sprayVolume,
        );
        if (before.doses.isNotEmpty &&
            (after.pen != before.pen ||
                after.item.molecule.massUnit !=
                    before.item.molecule.massUnit)) {
          throw const _Refused(VialProblem.dosesInOtherUnit);
        }
        await _save(txn, 'nikki_vials', after.vial!.toMap());
        await txn.update(
          'supply_items',
          {
            'totalDose': '$totalDose',
            'dosePerUnit': '${after.item.dosePerUnit}',
            if (molecule != null) 'molecule': jsonEncode(molecule.toMap()),
          },
          where: 'id = ?',
          whereArgs: [supplyItemId],
        );
        for (final adjustment in after.adjustments) {
          if (!before.adjustments.contains(adjustment)) {
            await _save(txn, 'nikki_supply_adjustments', adjustment.toMap());
          }
        }
      });

  Future<VialProblem?> keepDrawnVolume(int supplyItemId, VialStep step) =>
      _answer(supplyItemId, step, step.doseOfDrawnVolume);

  Future<VialProblem?> keepDose(int supplyItemId, VialStep step) =>
      _answer(supplyItemId, step, step.dose?.amount);

  Future<VialProblem?> _answer(
          int supplyItemId, VialStep step, Decimal? amount) =>
      _changeStock(supplyItemId, (txn, before) async {
        final asked = before.dosesWithOtherStrength
            .where((it) => it.dose!.id == step.dose?.id)
            .firstOrNull;
        if (asked == null ||
            amount == null ||
            asked.dose!.amount != step.dose!.amount ||
            asked.dose!.strength != step.dose!.strength ||
            asked.after.strength.value != step.after.strength.value) {
          throw StateError('the dose has changed since it was shown');
        }
        final dose = asked.dose!;
        await txn.update(
          'nikki_intake_supplies',
          {
            'amount': '$amount',
            'strength': '${asked.after.strength.value!.stored}',
          },
          where: 'id = ?',
          whereArgs: [dose.id],
        );
        final intake = (await txn.query('medication_intakes',
                columns: ['takenDose'],
                where: 'id = ?',
                whereArgs: [dose.intakeId]))
            .single;
        final taken = Decimal.parse(intake['takenDose'] as String);
        await txn.update(
          'medication_intakes',
          {'takenDose': '${taken + amount - dose.amount}'},
          where: 'id = ?',
          whereArgs: [dose.intakeId],
        );
      });

  Future<VialProblem?> _changeLiquids(
    int vialId,
    List<VialLiquid> Function(VialHistory before) change,
  ) =>
      _changeStock(vialId, (txn, before) async {
        final liquids = change(before);
        if (liquids.any((liquid) => liquid.volume <= Rational.zero)) {
          throw const _Refused(VialProblem.notPositive);
        }
        final after = before.withLiquids(liquids);
        if (after.keepsStrengths &&
            !before.keepsStrengths &&
            after.drawn != before.drawn) {
          throw const _Refused(VialProblem.dosesToAnswer);
        }
        await _save(txn, 'nikki_vials', after.vial!.toMap());
        await txn.update(
          'supply_items',
          {'dosePerUnit': '${after.item.dosePerUnit}'},
          where: 'id = ?',
          whereArgs: [vialId],
        );
        for (final liquid in before.liquids) {
          if (!liquids.contains(liquid)) {
            await txn.delete('nikki_vial_liquids',
                where: 'id = ?', whereArgs: [liquid.id]);
          }
        }
        for (final liquid in liquids) {
          if (!before.liquids.contains(liquid)) {
            await txn.insert('nikki_vial_liquids', liquid.toMap());
          }
        }
        await _drawFromBottles(txn, liquids);
      });

  Future<VialProblem?> _changeStock(
    int supplyItemId,
    Future<void> Function(Transaction txn, VialHistory before) change,
  ) =>
      _unlessRefused((txn) async {
        await recordUnexplainedStock(txn, {supplyItemId});
        await recordIntakeSupplies(txn, {supplyItemId});
        final before = await _history(txn, supplyItemId);
        if (before == null) throw const _Refused(VialProblem.notMixed);
        await change(txn, before);
        final after = (await _history(txn, supplyItemId))!;
        if (after.now.strength.problem case final problem?) {
          throw _Refused(problem);
        }
        if (after.left < Decimal.zero && after.left < before.left) {
          throw const _Refused(VialProblem.vialTooEmpty);
        }
        await settleStock(txn, {supplyItemId});
      });

  Future<VialProblem?> _unlessRefused(
      Future<void> Function(Transaction txn) change) async {
    try {
      await _db.transaction(change);
      return null;
    } on _Refused catch (refused) {
      return refused.problem;
    }
  }

  Future<VialHistory?> _history(DatabaseExecutor db, int id) async =>
      (await readVialHistories(db, {id}))[id];

  Future<Rational> _leftIn(DatabaseExecutor db, MixingLiquid bottle) async => [
        for (final row in await db.query('nikki_vial_liquids',
            where: 'bottleId = ?', whereArgs: [bottle.id]))
          VialLiquid.fromMap(row),
      ].fold<Rational>(
          bottle.volume.toRational(), (left, liquid) => left - liquid.volume);

  Future<void> _drawFromBottles(
      Transaction txn, List<VialLiquid> liquids) async {
    for (final (id, time) in {
      for (final liquid in liquids) (liquid.bottleId, liquid.time)
    }) {
      if (id == null) continue;
      await _openBottle(txn, id, time.toLocal().toDate);
      final row = (await txn
              .query('nikki_mixing_liquids', where: 'id = ?', whereArgs: [id]))
          .single;
      if (await _leftIn(txn, MixingLiquid.fromMap(row)) < Rational.zero) {
        throw const _Refused(VialProblem.bottleTooEmpty);
      }
    }
  }

  Future<void> _openBottle(Transaction txn, int id, Date on) => txn.rawUpdate(
        'UPDATE nikki_mixing_liquids '
        'SET stage = ?, openedOn = COALESCE(openedOn, ?) '
        'WHERE id = ? AND stage = ?',
        [VialStage.inUse.name, '$on', id, VialStage.reserve.name],
      );

  void _checkAmount(Vial vial) {
    final amount = vial.amount ?? Decimal.zero;
    if (amount <= Decimal.zero ||
        vial.name == null ||
        vial.molecule == null ||
        vial.administrationRoute == null) {
      throw const _Refused(VialProblem.noDose);
    }
    if (vial.parts.isEmpty) return;
    final total = blendTotal(vial.parts);
    if (total.problem case final problem?) throw _Refused(problem);
    if (vial.parts.first.rawUnit != vial.molecule!.massUnit) {
      throw const _Refused(VialProblem.differentUnits);
    }
    if (total.value != amount) throw const _Refused(VialProblem.noDose);
  }

  Future<void> _fill(
    Transaction txn,
    Vial vial,
    Rational strength, {
    required VialStage stage,
    required DateTime? mixedOn,
    bool isMixed = false,
  }) async {
    _checkAmount(vial);
    await txn.insert(
      'supply_items',
      MedicationSupplyItem(
        id: vial.id,
        name: vial.name!,
        totalDose: vial.amount!,
        dosePerUnit: strength.stored,
        molecule: vial.molecule!,
        administrationRoute: vial.administrationRoute!,
        ester: vial.ester,
        dosingBasis: DosingBasis.mass,
      ).toMap(),
    );
    if ((await ownersIn(txn, 'nikki_vials'))[vial.id] case final owner?) {
      await keepFor(txn, 'supply_items', vial.id, person: owner);
      await keepFor(txn, 'nikki_vials', vial.id, person: null);
    }
    await _save(txn, 'nikki_vials', {
      ...vial.toMap(),
      'supplyItemId': vial.id,
      'stage': stage.name,
      'name': null,
      'molecule': null,
      'administrationRoute': null,
      'ester': null,
      'amount': null,
      'startStrength': isMixed ? null : '$strength',
      'mixedOn': mixedOn?.toUtc().toIso8601String(),
    });
  }

  Future<void> _addBatch(
    Transaction txn,
    SupplyBatch? batch, {
    int? keptFor,
  }) async {
    if (batch == null) return;
    await txn.insert('nikki_batches', batch.toMap());
    await keepFor(txn, 'nikki_batches', batch.id, person: keptFor);
  }

  Future<void> _save(
      DatabaseExecutor db, String table, Map<String, Object?> row) async {
    final changed =
        await db.update(table, row, where: 'id = ?', whereArgs: [row['id']]);
    if (changed == 0) await db.insert(table, row);
  }
}
