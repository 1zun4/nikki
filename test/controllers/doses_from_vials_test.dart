import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/supply_item.dart';

import '../diary.dart';
import '../fixtures.dart';
import '../vials.dart';

Decimal _d(String raw) => Decimal.parse(raw);

/// @agent claude-opus-5-6
void main() {
  late VialDiary diary;

  setUp(() async {
    diary = await VialDiary.open(await VialDiary.fastDatabase());
    await diary.addMonaVial(1);
    await diary.addMonaVial(2);
    await diary.refresh();
  });

  Future<void> expectVial(int id, String left, String strength) async {
    await recordUnexplainedStock(diary.db);
    await diary.refresh();
    final history = await diary.history(id);
    expect(
      (
        '${diary.item(id).remainingDose}',
        '${history.now.amount}',
        '${history.now.strength.value}',
        '${history.adjustments.map((it) => '${it.change} ${it.reason}')}',
      ),
      (left, left, strength, '()'),
    );
  }

  Future<List<Map<String, Object?>>> partsOf(MedicationIntake dose) async => [
        for (final part in await diary.store.vialsOfDose(dose.id)) part.toMap(),
      ];

  Future<void> deleteVial(int id) async {
    await diary.supplies.deleteItem(diary.item(id));
    await diary.refresh();
  }

  MedicationIntake stored(MedicationIntake dose) =>
      diary.intakes.intakes.singleWhere((it) => it.id == dose.id);

  Future<void> editWithoutVial(MedicationIntake dose, {String? to}) =>
      diary.manager.editIntake(
        stored(dose),
        takenDose: to == null ? dose.takenDose : _d(to),
        takenDateTime: dose.takenDateTime!,
        takenTimeZone: dose.takenTimeZone!,
        notes: 'note',
      );

  group('a dose larger than the rest of the vial', () {
    test('and corrected', () async {
      final dose = await diary.take(1, 1, '20');
      expect(diary.item(1).remainingDose, Decimal.zero);

      await diary.edit(dose, dose: '2');

      await expectVial(1, '8', '5');
      await diary.addLiquid(diary.liquid(1, 2, '0.4'));
      await expectVial(1, '8', '4');
    });

    test('and deleted', () async {
      await diary.take(1, 1, '2');
      await diary.manager.deleteIntake(await diary.take(1, 2, '20'));

      await expectVial(1, '8', '5');
    });

    test('and undone', () async {
      await diary.take(1, 1, '2');
      await diary.manager.undoQuickTake(await diary.take(1, 2, '20'));

      await expectVial(1, '8', '5');
    });

    test('and moved to another vial', () async {
      final dose = await diary.take(1, 1, '20');

      await diary.edit(dose, dose: '3', vialId: 2);

      await expectVial(1, '10', '5');
      await expectVial(2, '7', '5');
    });
  });

  group('stopped in between', () {
    Future<void> stoppedAt(String event, Future<void> Function() action) async {
      final before = await diary.db.dump();
      await diary.db.execute('CREATE TEMP TRIGGER stop BEFORE $event '
          "BEGIN SELECT RAISE(ABORT, 'stopped'); END");
      await expectLater(action(), throwsA(anything));
      await diary.db.execute('DROP TRIGGER stop');
      expect(await diary.db.dump(), before);
    }

    setUp(() async {
      await diary.addLiquid(diary.liquid(1, 1, '0.5'));
      await expectVial(1, '10', '4');
    });

    for (final event in [
      'INSERT ON medication_intakes',
      'INSERT ON nikki_intake_supplies',
      'UPDATE ON supply_items',
    ]) {
      test('a dose, $event', () async {
        await stoppedAt(event, () => diary.take(1, 2, '2'));
        await expectVial(1, '10', '4');
      });
    }

    for (final event in [
      'UPDATE ON medication_intakes',
      'DELETE ON nikki_intake_supplies',
      'INSERT ON nikki_intake_supplies',
      'UPDATE ON supply_items',
    ]) {
      test('a dose edited, $event', () async {
        final dose = await diary.take(1, 2, '2');
        await stoppedAt(event, () => diary.edit(dose, dose: '3'));
        await expectVial(1, '8', '4');
      });
    }

    test('a dose deleted or undone', () async {
      final dose = await diary.take(1, 2, '2');
      await stoppedAt(
          'UPDATE ON supply_items', () => diary.manager.deleteIntake(dose));
      await stoppedAt(
          'UPDATE ON supply_items', () => diary.manager.undoQuickTake(dose));
      await expectVial(1, '8', '4');
    });
  });

  test('one dose deleted while another is taken', () async {
    diary = await VialDiary.open();
    await diary.addMonaVial(1);
    await diary.addLiquid(diary.liquid(1, 1, '0.5'));
    for (var offset = 0; offset < 20; offset++) {
      final old = await diary.take(1, 2, '2');
      late MedicationIntake next;
      await Future.wait([
        diary.manager.deleteIntake(old),
        Future.delayed(Duration(milliseconds: offset),
            () async => next = await diary.take(1, 3, '1')),
      ]);
      await expectVial(1, '9', '4');
      await diary.manager.deleteIntake(next);
      await expectVial(1, '10', '4');
    }
  });

  group('one of two vials deleted', () {
    late MedicationIntake dose;

    Future<void> takeFromBoth() async =>
        dose = await diary.take(1, 2, '2', otherVials: {2: _d('1.2')});

    test('the second, then the dose', () async {
      await diary.take(1, 1, '3');
      await takeFromBoth();
      await deleteVial(2);

      await diary.manager.deleteIntake(dose);

      await expectVial(1, '7', '5');
    });

    test('the second, the dose saved unchanged', () async {
      await diary.addLiquid(diary.liquid(1, 1, '0.5'));
      await takeFromBoth();
      await deleteVial(2);
      final parts = await partsOf(dose);

      await diary.edit(dose);

      await expectVial(1, '9.2', '4');
      expect(await partsOf(dose), parts);
      expect(parts, hasLength(2));
    });

    test('the second, the dose changed', () async {
      await takeFromBoth();
      await deleteVial(2);
      final before = await diary.db.dump();

      await expectLater(diary.edit(dose, dose: '1'), throwsArgumentError);
      expect(await diary.db.dump(), before);

      await diary.edit(dose, dose: '1.5');
      await expectVial(1, '9.7', '5');
      await diary.edit(dose, dose: '1', otherVials: {});
      await expectVial(1, '9', '5');
      expect(await partsOf(dose), hasLength(1));
    });

    test('the first, then the dose', () async {
      await takeFromBoth();
      await deleteVial(1);

      await diary.manager.deleteIntake(stored(dose));

      await expectVial(2, '10', '5');
    });

    test('the first, then a note', () async {
      await takeFromBoth();
      await deleteVial(1);
      final parts = await partsOf(dose);

      await editWithoutVial(dose);

      expect(await partsOf(dose), parts);
      expect(parts, hasLength(2));
      await expectVial(2, '8.8', '5');
      await expectLater(editWithoutVial(dose, to: '1'), throwsArgumentError);
    });

    test('the first, the rest from a new one', () async {
      await takeFromBoth();
      await deleteVial(1);
      await diary.addMonaVial(3);

      await diary.edit(stored(dose), vialId: 3);

      await expectVial(2, '8.8', '5');
      await expectVial(3, '9.2', '5');
    });
  });

  test('a note keeps what a deleted vial gave', () async {
    final dose = await diary.take(1, 1, '2');
    await deleteVial(1);
    final parts = await partsOf(dose);

    await editWithoutVial(dose);

    expect(await partsOf(dose), parts);
    expect(parts.single['strength'], '5');
  });

  test('a dose without a vial has no parts', () async {
    final dose = await diary.take(1, 1, '2');

    await editWithoutVial(dose);

    expect(await partsOf(dose), isEmpty);
    await expectVial(1, '10', '5');
  });

  test('a vial that is gone leaves no dose', () async {
    final first = diary.item(1);
    await diary.supplies.deleteItem(diary.item(2));

    await expectLater(
        diary.take(1, 1, '2', otherVials: {2: _d('0.8')}), throwsArgumentError);
    await diary.supplies.deleteItem(first);
    await expectLater(
      diary.manager.takeMedication(
        takenDose: _d('2'),
        takenDateTime: VialDiary.day(1),
        medicationItem: first,
        schedule: aMedicationSchedule(id: diary.scheduleId),
      ),
      throwsArgumentError,
    );

    expect(await diary.db.intakes(), isEmpty);
  });

  for (final (name, change)
      in <(String, MedicationSupplyItem Function(MedicationSupplyItem item))>[
    (
      'unit',
      (it) => it.copyWith(
          molecule: Molecule(name: it.molecule.name, massUnit: 'µg'))
    ),
    (
      'compound',
      (it) =>
          it.copyWith(molecule: const Molecule(name: 'other', massUnit: 'mg'))
    ),
    (
      'route',
      (it) => it.copyWith(administrationRoute: AdministrationRoute.oral)
    ),
    ('ester', (it) => it.copyWith(ester: Ester.valerate)),
    ('dosing basis', (it) => it.copyWith(dosingBasis: DosingBasis.releaseRate)),
  ]) {
    test('a second vial with another $name is refused', () async {
      final dose = await diary.take(1, 1, '2');
      await diary.supplies.updateItem(change(diary.item(2)));
      final before = await diary.db.dump();

      await expectLater(
          diary.take(1, 1, '2', otherVials: {2: _d('1')}), throwsArgumentError);
      await expectLater(
          diary.edit(dose, otherVials: {2: _d('1')}), throwsArgumentError);

      expect(await diary.db.dump(), before);
    });
  }

  group("stock corrected in Mona's form", () {
    setUp(() async {
      await diary.take(1, 1, '2');
      await diary.supplies
          .updateItem(diary.item(1).copyWith(usedDose: _d('5')));
    });

    test('stays after a later dose, its edit and its end', () async {
      final dose = await diary.take(1, 2, '1');
      expect(diary.item(1).remainingDose, _d('4'));
      await diary.edit(dose, dose: '2');
      expect(diary.item(1).remainingDose, _d('3'));
      await diary.manager.deleteIntake(dose);
      expect(diary.item(1).remainingDose, _d('5'));
    });

    test('stays after an earlier dose was deleted', () async {
      await diary.manager.deleteIntake(diary.intakes.intakes.single);
      expect(diary.item(1).remainingDose, _d('7'));
    });

    test('stays after an earlier dose was edited', () async {
      await diary.edit(diary.intakes.intakes.single, dose: '1');
      expect(diary.item(1).remainingDose, _d('6'));
    });
  });

  test('a dose looks only at its own supplies', () async {
    await diary.supplies.updateItem(diary.item(2).copyWith(usedDose: _d('1')));

    final dose = await diary.take(1, 1, '2');
    await diary.edit(dose, dose: '3');
    await diary.manager.deleteIntake(dose);

    expect(await diary.db.query('nikki_supply_adjustments'), isEmpty);
  });

  test('needles with alike ids are counted apart', () async {
    final needles = [
      for (final id in [7, 77, 177, for (var i = 200; i < 260; i++) i])
        aConsumableSupplyItem(id: id, amount: 5),
    ];
    await diary.db.supplyRepository.insertAll(needles);
    await diary.refresh();
    await diary.manager.takeMedication(
      takenDose: _d('1'),
      takenDateTime: VialDiary.day(1),
      consumableItems: [needles[1], needles[1], needles[2]],
      schedule: aMedicationSchedule(id: diary.scheduleId),
    );

    for (final ids in [
      {7},
      {for (final needle in needles) needle.id},
    ]) {
      await recordUnexplainedStock(diary.db, ids);
      await settleStock(diary.db, ids);
    }

    final left = {
      for (final MapEntry(:key, value: SupplyItem item)
          in (await diary.db.supplies()).entries)
        key: item.left,
    };
    expect((left[7], left[77], left[177], left[259]),
        (_d('5'), _d('3'), _d('4'), _d('5')));
    expect(
        await diary.db.query('nikki_supply_adjustments',
            where: 'supplyItemId IN (77, 177)'),
        hasLength(2));
  });
}
