import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/people_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/fractions.dart';
import 'package:rational/rational.dart';

import '../diary.dart';
import '../vials.dart';

Decimal _d(String raw) => Decimal.parse(raw);

Rational _f(String raw) => raw.toFraction;

/// @agent claude-opus-5-6
void main() {
  late VialDiary diary;

  setUp(() async {
    diary = await VialDiary.open();
    await diary.addMonaVial(1);
  });

  Future<void> expectVial(
      int id, String left, String volume, String strength) async {
    final history = await diary.history(id);
    expect(history.now.amount, _d(left));
    expect(history.now.volume.value, _f(volume));
    expect(history.now.strength.value, _f(strength));
    expect(diary.item(id).remainingDose, _d(left));
    expect(diary.item(id).dosePerUnit, _f(strength).stored);
  }

  Future<String> strengthOf(MedicationIntake intake) async =>
      '${(await diary.store.vialsOfDose(intake.id)).single.strength}';

  test('powders kept for one person stay theirs when they are mixed', () async {
    final sam = await PeopleStore(diary.db).add('Sam');
    Future<void> add(String name, {int? keptFor}) async => expect(
          await diary.store.addVials(
            Vial(
              id: 0,
              name: name,
              stage: VialStage.powder,
              amount: _d('10'),
              molecule: const Molecule(name: 'bpc-157', massUnit: 'mg'),
              administrationRoute: AdministrationRoute.injection,
            ),
            count: 2,
            keptFor: keptFor,
          ),
          isNull,
        );
    await add('Theirs', keptFor: sam);
    await add('Shared');

    final powders = [
      for (final row
          in await diary.db.query('nikki_vials', where: 'supplyItemId IS NULL'))
        Vial.fromMap(row),
    ];
    final theirs = [
      for (final it in powders)
        if (it.name == 'Theirs') it.id,
    ];
    expect(theirs, hasLength(2));
    expect(await ownersIn(diary.db, 'nikki_vials'),
        {for (final id in theirs) id: sam});

    for (final powder in powders) {
      expect(
        await diary.store.mix(powder, [diary.liquid(powder.id, 1, '2')],
            mixedOn: DateTime(2027)),
        isNull,
      );
    }
    expect(await ownersIn(diary.db, 'nikki_vials'), isEmpty);
    expect(await ownersIn(diary.db, 'supply_items'),
        {for (final id in theirs) id: sam});
  });

  group('10 mg in 2 mL, 2 mg taken', () {
    late MedicationIntake first;

    setUp(() async => first = await diary.take(1, 1, '2'));

    test('a vial without added liquid', () async {
      await expectVial(1, '8', '1.6', '5');
      expect(await strengthOf(first), '5');
    });

    test('0.4 mL added leaves mg and doses', () async {
      final intakes = await diary.db.query('medication_intakes');

      expect(await diary.addLiquid(diary.liquid(1, 2, '0.4')), isNull);

      await expectVial(1, '8', '2', '4');
      expect(await diary.db.query('medication_intakes'), intakes);
      expect(diary.item(1).usedDose, _d('2'));
      expect(diary.item(1).totalDose, _d('10'));
      expect(await strengthOf(first), '5');
    });

    test('then the old dose deleted or undone', () async {
      await diary.addLiquid(diary.liquid(1, 2, '0.4'));
      final before = await diary.db.dump();

      final again = await diary.take(1, 3, '2');
      expect(await strengthOf(again), '4');
      expect(await diary.manager.undoQuickTake(again), isTrue);
      expect(await diary.db.dump(), before);

      await diary.manager.deleteIntake(first);
      await expectVial(1, '10', '2.4', '25/6');
    });

    test('then 2 mg again and 0.5 mL added', () async {
      await diary.addLiquid(diary.liquid(1, 2, '0.4'));
      await diary.take(1, 3, '2');
      await diary.addLiquid(diary.liquid(1, 4, '0.5'));

      await expectVial(1, '6', '2', '3');
    });

    test('0.5 mL added, and deleted again', () async {
      final before = await diary.db.dump();
      final liquid = diary.liquid(1, 2, '0.5');
      await diary.addLiquid(liquid);
      await expectVial(1, '8', '2.1', '80/21');
      expect(diary.item(1).dosePerUnit, _d('3.809523809523809523'));

      await diary.deleteLiquid(liquid);

      expect(
        (await diary.db.dump())..remove('nikki_vials'),
        before..remove('nikki_vials'),
      );
      await expectVial(1, '8', '1.6', '5');
    });

    for (final keepsVolume in [true, false]) {
      test('liquid entered on Thursday for Tuesday, volume $keepsVolume',
          () async {
        final wednesday = await diary.take(1, 3, '2');
        final intakes = await diary.db.query('medication_intakes');
        await diary.addLiquid(diary.liquid(1, 2, '0.4'));

        await expectVial(1, '6', '1.5', '4');
        expect(await diary.db.query('medication_intakes'), intakes);
        final asked = (await diary.history(1)).dosesWithOtherStrength.single;
        expect(asked.dose!.intakeId, wednesday.id);
        expect(asked.doseOfDrawnVolume, _d('1.6'));
        expect(asked.volumeOfDose, _f('0.5'));

        expect(
          await (keepsVolume
              ? diary.store.keepDrawnVolume(1, asked)
              : diary.store.keepDose(1, asked)),
          isNull,
        );
        await diary.refresh();

        await expectVial(
            1, keepsVolume ? '6.4' : '6', keepsVolume ? '1.6' : '1.5', '4');
        expect((await diary.db.intakes())[wednesday.id]!.takenDose,
            _d(keepsVolume ? '1.6' : '2'));
        expect((await diary.history(1)).dosesWithOtherStrength, isEmpty);
        await expectLater(
            diary.store.keepDose(1, asked), throwsA(isA<StateError>()));
      });
    }

    test('a dose logged later for before the liquid', () async {
      await diary.addLiquid(diary.liquid(1, 2, '0.4'));

      final earlier = await diary.take(1, 1, '2', wasted: '0.1');

      expect(await strengthOf(earlier), '5');
      expect(diary.item(1).usedDose, _d('4.5'));
      expect(
          (await diary.history(1)).now.strength.value, _f('5.5') / _f('1.5'));
    });

    test('a dose moved over the liquid gets the strength of its new time',
        () async {
      await diary.addLiquid(diary.liquid(1, 3, '0.4'));
      final moved = await diary.take(1, 4, '2', wasted: '0.1');
      expect(await strengthOf(moved), '4');

      await diary.edit(moved, on: 5);
      expect(await strengthOf(moved), '4');
      await diary.edit(moved, on: 2);

      expect(await strengthOf(moved), '5');
      expect(diary.item(1).usedDose, _d('4.5'));
    });

    test('an edited dose still waits for its answer', () async {
      final asked = await diary.take(1, 3, '2');
      await diary.addLiquid(diary.liquid(1, 2, '0.4'));

      await diary.edit(asked, dose: '1');

      expect(await strengthOf(asked), '5');
      expect((await diary.history(1)).dosesWithOtherStrength, hasLength(1));
    });

    test('an edited dose keeps its strength', () async {
      await diary.addLiquid(diary.liquid(1, 2, '0.4'));

      await diary.edit(first, dose: '3');

      expect(await strengthOf(first), '5');
      await expectVial(1, '7', '1.8', '35/9');
    });

    test('a dose moved to another vial gets its strength there', () async {
      await diary.addMonaVial(2, total: '80', strength: '20');
      await diary.addLiquid(diary.liquid(1, 2, '0.4'));

      await diary.edit(first, vialId: 2);

      expect(await strengthOf(first), '20');
      await expectVial(1, '10', '2.4', '25/6');
      await expectVial(2, '78', '3.9', '20');
    });
  });

  test('waste and dead space go back with the strength of the dose', () async {
    final dose = await diary.take(1, 1, '2', wasted: '0.1', deadSpace: '50');
    await diary.addLiquid(diary.liquid(1, 2, '0.55'));
    await expectVial(1, '7.25', '2', '3.625');

    await diary.manager.deleteIntake(dose);

    await expectVial(1, '10', '2.55', '200/51');
  });

  for (final liquidFirst in [true, false]) {
    test('the same dose imported, liquid first: $liquidFirst', () async {
      Future<void> addLiquid() async =>
          diary.addLiquid(diary.liquid(1, 2, '0.55'));
      final typed = await diary.take(1, 1, '2', wasted: '0.1', deadSpace: '50');
      final row = typed.toMap()..remove('id');
      await diary.manager.deleteIntake(typed);
      if (liquidFirst) await addLiquid();

      final merge = await Merge.prepare(diary.db, 'test', [
        IncomingRow(table: 'medication_intakes', key: 'one', values: row),
      ]);
      await merge.apply({}, await PreferencesService.init());
      await diary.refresh();
      if (!liquidFirst) await addLiquid();

      await expectVial(1, '7.25', '2', '3.625');
    });
  }

  group('a dose from two vials', () {
    late MedicationIntake dose;

    setUp(() async {
      await diary.addMonaVial(2, total: '80', strength: '20');
      await diary.take(1, 1, '9');
      dose =
          await diary.take(2, 2, '3', wasted: '0.1', otherVials: {1: _d('1')});
    });

    test('takes from both and gives both back', () async {
      await expectVial(1, '0', '0', '5');
      await expectVial(2, '76', '3.8', '20');
      expect(
        {
          for (final part in await diary.store.vialsOfDose(dose.id))
            part.supplyItemId: (part.amount, part.strength, part.isMain),
        },
        {
          1: (_d('1'), _d('5'), false),
          2: (_d('2'), _d('20'), true),
        },
      );

      await diary.manager.deleteIntake(dose);

      await expectVial(1, '1', '0.2', '5');
      await expectVial(2, '80', '4', '20');
      expect(await diary.store.vialsOfDose(dose.id), isEmpty);
    });

    test('undone', () async {
      expect(await diary.manager.undoQuickTake(dose), isTrue);

      await expectVial(1, '1', '0.2', '5');
      await expectVial(2, '80', '4', '20');
    });

    test('edited by a page that knows nothing of the other vial', () async {
      await diary.edit(dose, dose: '4');

      await expectVial(1, '0', '0', '5');
      await expectVial(2, '75', '3.75', '20');
    });

    test('answered for one of them', () async {
      await diary.edit(dose, dose: '2.5', otherVials: {1: _d('0.5')});
      await diary.addLiquid(diary.liquid(1, 1, '0.2'));
      final step = (await diary.history(1)).dosesWithOtherStrength.last;

      expect(await diary.store.keepDrawnVolume(1, step), isNull);
      await diary.refresh();

      final part = step.doseOfDrawnVolume!;
      expect(part, isNot(_d('0.5')));
      expect((await diary.db.intakes())[dose.id]!.takenDose, _d('2') + part);
      await expectVial(2, '76', '3.8', '20');
    });

    test('edited to one vial', () async {
      await diary.edit(dose, otherVials: {});

      await expectVial(1, '1', '0.2', '5');
      await expectVial(2, '75', '3.75', '20');
    });

    test('refuses parts that cannot be', () async {
      final before = await diary.db.dump();
      for (final others in [
        {2: _d('1')},
        {1: _d('0')},
        {1: _d('4')},
      ]) {
        await expectLater(
            diary.take(2, 3, '3', otherVials: others), throwsArgumentError);
      }
      expect(await diary.db.dump(), before);
    });
  });

  test("Mona's correction of a strength keeps Mona's arithmetic", () async {
    final dose = await diary.take(1, 1, '2', wasted: '0.1');
    await diary.supplies.updateItem(diary.item(1).copyWith(
          totalDose: _d('8'),
          usedDose: _d('2'),
          dosePerUnit: _d('4'),
        ));
    expect((await diary.history(1)).dosesWithOtherStrength, hasLength(1));

    final before = await diary.db.dump();
    expect(await diary.addLiquid(diary.liquid(1, 2, '0.5')),
        VialProblem.dosesToAnswer);
    expect(await diary.db.dump(), before);

    await diary.manager.deleteIntake(dose);

    expect(diary.item(1).usedDose, Decimal.zero);
    expect(diary.item(1).dosePerUnit, _d('4'));
    expect(await diary.addLiquid(diary.liquid(1, 2, '0.5')), isNull);
    await expectVial(1, '8', '2.5', '3.2');
  });

  test('a dose from a time with liquid that is deleted later', () async {
    final liquid = diary.liquid(1, 1, '0.5');
    await diary.addLiquid(liquid);
    final dose = await diary.take(1, 2, '2', wasted: '0.1');
    expect(diary.item(1).usedDose, _d('2.4'));

    await diary.deleteLiquid(liquid);

    expect(diary.item(1).usedDose, _d('2.4'));
    expect(diary.item(1).dosePerUnit, _d('5'));
    expect((await diary.history(1)).dosesWithOtherStrength, hasLength(1));
    await diary.manager.deleteIntake(dose);
    await expectVial(1, '10', '2', '5');
  });

  group('mixing', () {
    final powder = Vial(
      id: 5,
      stage: VialStage.powder,
      name: 'Powder',
      molecule: const Molecule(name: 'example', massUnit: 'mg'),
      administrationRoute: AdministrationRoute.injection,
      amount: _d('10'),
      brand: 'Brand',
    );

    setUp(() async {
      await diary.store.saveVial(powder);
      for (final (id, volume) in [(7, '1'), (8, '30')]) {
        await diary.store.saveBottle(MixingLiquid(id: id, volume: _d(volume)));
      }
    });

    Future<Rational> leftIn(int id) async => diary.store
        .leftIn((await diary.store.bottles()).firstWhere((it) => it.id == id));

    Future<VialProblem?> mix(List<VialLiquid> liquids) async {
      final problem =
          await diary.store.mix(powder, liquids, mixedOn: VialDiary.day(1));
      await diary.refresh();
      return problem;
    }

    test('powder with liquid from two bottles', () async {
      expect(
        await mix([
          diary.liquid(5, 0, '1', bottleId: 7),
          diary.liquid(5, 0, '2', bottleId: 8),
        ]),
        isNull,
      );

      await expectVial(5, '10', '3', '10/3');
      expect(await leftIn(7), Rational.zero);
      expect(await leftIn(8), _f('28'));
      final vial = (await diary.store.vials()).single;
      expect((vial.stage, vial.supplyItemId, vial.brand, vial.amount),
          (VialStage.inUse, 5, 'Brand', null));

      final dose = await diary.take(5, 2, '1', wasted: '0.1');
      final added = diary.liquid(5, 3, '1', bottleId: 8);
      await diary.addLiquid(added);
      expect(await leftIn(8), _f('27'));
      expect((await diary.history(5)).now.volume.value!.stored.toString(),
          startsWith('3.6'));
      await diary.manager.deleteIntake(dose);
      await expectVial(5, '10', '4', '2.5');
      await diary.deleteLiquid(added);
      await expectVial(5, '10', '3', '10/3');
      expect(await leftIn(8), _f('28'));
    });

    test('a mixing entry corrected', () async {
      final liquid = diary.liquid(5, 1, '2', id: 11);
      await mix([liquid]);
      await expectVial(5, '10', '2', '5');

      expect(await diary.store.changeLiquid(diary.liquid(5, 1, '2.5', id: 11)),
          isNull);
      await diary.refresh();

      await expectVial(5, '10', '2.5', '4');
      expect(await diary.deleteLiquid(liquid), VialProblem.notMixed);
    });

    test('a mixing entry corrected after the amount', () async {
      await mix([diary.liquid(5, 1, '2', id: 11)]);
      await diary.store.correctStart(5, totalDose: _d('12'), strength: _f('6'));

      await diary.store.changeLiquid(diary.liquid(5, 1, '3', id: 11));
      await diary.refresh();

      await expectVial(5, '12', '3', '4');
    });

    test('refuses what cannot be and changes nothing', () async {
      final before = await diary.db.dump();
      expect(await mix([]), VialProblem.notMixed);
      expect(await mix([diary.liquid(5, 1, '0')]), VialProblem.notPositive);
      expect(await mix([diary.liquid(5, 1, '1.1', bottleId: 7)]),
          VialProblem.bottleTooEmpty);
      expect(await diary.db.dump(), before);

      await mix([diary.liquid(5, 1, '2')]);
      final mixed = await diary.db.dump();
      expect(await diary.addLiquid(diary.liquid(5, 1, '1')),
          VialProblem.beforeMixing);
      expect(await diary.addLiquid(diary.liquid(5, 2, '-1')),
          VialProblem.notPositive);
      expect(await diary.addLiquid(diary.liquid(5, 2, '1.1', bottleId: 7)),
          VialProblem.bottleTooEmpty);
      expect(await diary.db.dump(), mixed);
    });

    test('several vials at once', () async {
      expect(await diary.store.addVials(powder, count: 2), isNull);
      final ready = Vial.fromMap({
        ...powder.toMap(),
        'stage': 'reserve',
        'startStrength': '10/3',
      });
      expect(await diary.store.addVials(ready, count: 3), isNull);
      expect(
          await diary.store
              .addVials(Vial.fromMap({...powder.toMap(), 'stage': 'reserve'})),
          VialProblem.noStrength);
      await diary.refresh();

      final stages = [for (final it in await diary.store.vials()) it.stage];
      expect(stages.where((it) => it == VialStage.powder), hasLength(3));
      final reserve = [
        for (final it in await diary.store.vials())
          if (it.stage == VialStage.reserve) it.id,
      ];
      expect(reserve, hasLength(3));
      await expectVial(reserve.first, '10', '3', '10/3');
    });
  });

  test('an empty vial takes no liquid', () async {
    await diary.take(1, 1, '10');
    final before = await diary.db.dump();

    expect(await diary.addLiquid(diary.liquid(1, 2, '1')), VialProblem.empty);
    expect(await diary.db.dump(), before);
  });

  test('a rest that only rounding left takes no liquid', () async {
    await diary.take(1, 1, '2');
    await diary.addLiquid(diary.liquid(1, 2, '0.5'));
    await diary.take(1, 3, '2', wasted: '1.575');
    expect(diary.item(1).remainingDose, isNot(Decimal.zero));

    expect(await diary.addLiquid(diary.liquid(1, 4, '1')), VialProblem.empty);
  });

  test('liquid counts with the amount that was shown', () async {
    final dose = await diary.take(1, 1, '2');
    await diary.store.adjust(1,
        left: _d('10'),
        reason: AdjustmentReason.counted,
        time: VialDiary.day(2));
    await diary.refresh();
    await diary.manager.deleteIntake(dose);
    await expectVial(1, '10', '2', '5');

    await diary.addLiquid(diary.liquid(1, 3, '0.4'));

    await expectVial(1, '10', '2.4', '25/6');
    await diary.take(1, 4, '3');
    expect(diary.item(1).remainingDose, _d('9'));
    await recordUnexplainedStock(diary.db);
    expect((await diary.history(1)).adjustments, hasLength(1));
  });

  test('two answers bring back the dose that was typed', () async {
    final dose = await diary.take(1, 3, '2');
    final liquid = diary.liquid(1, 2, '0.3');
    Future<void> answer() async {
      final asked = (await diary.history(1)).dosesWithOtherStrength.single;
      expect(await diary.store.keepDrawnVolume(1, asked), isNull);
      await diary.refresh();
    }

    await diary.addLiquid(liquid);
    await answer();
    expect(
        (await diary.db.intakes())[dose.id]!.takenDose, _d('1.739130434783'));
    await diary.deleteLiquid(liquid);
    await answer();

    expect((await diary.db.intakes())[dose.id]!.takenDose, _d('2'));
    expect((await diary.store.vialsOfDose(dose.id)).single.amount, _d('2'));
  });

  test('vials and bottles belong to everybody', () async {
    await diary.store.saveVial(Vial(id: 9, stage: VialStage.powder));
    await diary.store.saveBottle(MixingLiquid(id: 7, volume: _d('30')));

    selectedPerson = 2;

    expect([for (final it in await diary.store.vials()) it.id], [9]);
    expect([for (final it in await diary.store.bottles()) it.id], [7]);
  });

  test('stock adjusted by hand takes mg and mL', () async {
    await diary.addLiquid(diary.liquid(1, 2, '0.5'));
    expect(
      await diary.store.adjust(1,
          left: _d('8'),
          reason: AdjustmentReason.spilled,
          time: VialDiary.day(3)),
      isNull,
    );
    await diary.refresh();
    await expectVial(1, '8', '2', '4');

    for (final (left, problem) in [
      ('-1', VialProblem.notPositive),
      ('10.1', VialProblem.moreThanItHeld),
    ]) {
      expect(
          await diary.store
              .adjust(1, left: _d(left), reason: AdjustmentReason.counted),
          problem);
    }
    await diary.store
        .deleteAdjustment((await diary.history(1)).adjustments.single);
    await diary.refresh();
    await expectVial(1, '10', '2.5', '4');
  });

  test('a start below what was taken is refused', () async {
    await diary.take(1, 1, '2');
    final before = await diary.db.dump();

    expect(
        await diary.store
            .correctStart(1, totalDose: _d('1.9'), strength: _f('5')),
        VialProblem.vialTooEmpty);
    expect(await diary.db.dump(), before);
    expect(
        await diary.store
            .correctStart(1, totalDose: _d('2'), strength: _f('5')),
        isNull);
  });

  test('a strength that was wrong from the start', () async {
    await diary.take(1, 1, '2');
    await diary.addLiquid(diary.liquid(1, 2, '0.5'));

    expect(
        await diary.store
            .correctStart(1, totalDose: _d('8'), strength: _f('4')),
        isNull);
    await diary.refresh();

    await expectVial(1, '6', '2', '3');
    expect((await diary.history(1)).dosesWithOtherStrength, hasLength(1));
    expect(
        await diary.store
            .correctStart(1, totalDose: _d('1'), strength: _f('4')),
        isNotNull);
  });

  test('mL used without a dose stay when the strength was wrong', () async {
    await diary.supplies.updateItem(diary.item(1).copyWith(usedDose: _d('2')));
    await diary.take(1, 1, '1');
    await diary.addLiquid(diary.liquid(1, 2, '0.4'));

    for (final (total, strength, left) in [
      ('8', '4', '5.4'),
      ('10', '5', '7'),
    ]) {
      expect(
          await diary.store
              .correctStart(1, totalDose: _d(total), strength: _f(strength)),
          isNull);
      await diary.refresh();
      expect(diary.item(1).remainingDose, _d(left));
    }
    await expectVial(1, '7', '1.8', '35/9');
  });

  test('a dose edited leaves its vial in reserve', () async {
    final dose = await diary.take(1, 1, '2');
    Future<VialStage> stage() async => (await diary.history(1)).vial!.stage;
    await diary.store.saveVial(
        (await diary.history(1)).startedVial.withColumns({'stage': 'reserve'}));
    await diary.edit(dose, dose: '1');
    expect(await stage(), VialStage.reserve);
    await diary.take(1, 2, '1');
    expect(await stage(), VialStage.inUse);
  });

  test('the parts of a corrected blend add up to the dose', () async {
    await diary.store.addVials(Vial(
      id: 0,
      stage: VialStage.inUse,
      name: 'Blend',
      molecule: diary.item(1).molecule,
      administrationRoute: AdministrationRoute.injection,
      amount: _d('15'),
      parts: [
        CompoundPart(compound: 'BPC-157', amount: _d('10')),
        CompoundPart(compound: 'TB-500', amount: _d('5')),
      ],
      startStrength: _f('7.5'),
    ));
    await diary.refresh();
    final id =
        diary.supplies.items.map((it) => it.id).firstWhere((it) => it != 1);
    await diary.store.correctStart(id, totalDose: _d('12'), strength: _f('6'));

    expect(
      [
        for (final (_, share)
            in partsOfDose([(await diary.history(id), _d('3'))]))
          share,
      ],
      [_f('2'), _f('1')],
    );
  });

  group('a blend', () {
    Vial blend(
      List<(String amount, String unit)> parts, {
      required String amount,
      String unit = 'mg',
      VialStage stage = VialStage.inUse,
    }) =>
        Vial(
          id: 5,
          stage: stage,
          name: 'Blend',
          molecule: Molecule(name: 'example', massUnit: unit),
          administrationRoute: AdministrationRoute.injection,
          amount: _d(amount),
          parts: [
            for (final (index, (amount, unit)) in parts.indexed)
              CompoundPart(
                  compound: 'Part $index', amount: _d(amount), rawUnit: unit),
          ],
          startStrength: stage == VialStage.powder ? null : _f('5'),
        );

    for (final stage in [VialStage.powder, VialStage.inUse]) {
      test('is refused when its parts do not add up, ${stage.name}', () async {
        const milligrams = [('10', 'mg'), ('5', 'mg')];
        final before = await diary.db.dump();
        for (final (vial, problem) in [
          (
            blend(milligrams, amount: '15000', stage: stage),
            VialProblem.noDose
          ),
          (
            blend(const [('10', 'mg'), ('500', 'IU')],
                amount: '510', stage: stage),
            VialProblem.differentUnits
          ),
          (
            blend(milligrams, amount: '15', unit: 'IU', stage: stage),
            VialProblem.differentUnits
          ),
        ]) {
          expect(await diary.store.addVials(vial), problem);
        }
        expect(await diary.db.dump(), before);
        expect(
            await diary.store
                .addVials(blend(milligrams, amount: '15', stage: stage)),
            isNull);
      });
    }

    test('is not mixed when its parts do not add up', () async {
      final powder = blend(const [('10', 'mg'), ('5', 'mg')],
          amount: '15000', stage: VialStage.powder);
      await diary.store.saveVial(powder);
      expect(
          await diary.store.mix(powder, [diary.liquid(5, 1, '2')],
              mixedOn: VialDiary.day(1)),
          VialProblem.noDose);
    });
  });

  test('an import that changes a split dose gives the second vial back',
      () async {
    await diary.addMonaVial(2);
    final preferences = await PreferencesService.init();
    final typed = await diary.take(1, 1, '2');
    final row = typed.toMap()..remove('id');
    await diary.manager.deleteIntake(typed);
    Future<void> import(String dose) async {
      final merge = await Merge.prepare(diary.db, 'test', [
        IncomingRow(
            table: 'medication_intakes',
            key: 'one',
            values: {...row, 'takenDose': dose}),
      ]);
      await merge.apply(merge.rows.toSet(), preferences);
      await diary.refresh();
    }

    await import('2');
    final dose = diary.intakes.intakes.single;
    await diary.edit(dose, otherVials: {2: _d('1.2')});
    await expectVial(2, '8.8', '1.76', '5');

    await import('3');

    await expectVial(1, '7', '1.4', '5');
    await expectVial(2, '10', '2', '5');
    expect(await diary.store.vialsOfDose(dose.id), hasLength(1));
    await recordUnexplainedStock(diary.db);
    expect(await diary.db.query('nikki_supply_adjustments'), isEmpty);
  });

  test('an import leaves the strength of a vial with added liquid', () async {
    final row = diary.item(1).toMap()..remove('id');
    final preferences = await PreferencesService.init();
    Future<Merge> prepare(Map<String, Object?> values) => Merge.prepare(
        diary.db,
        'test',
        [IncomingRow(table: 'supply_items', key: 'vial', values: values)]);
    await (await prepare(row)).apply({}, preferences);
    await diary.refresh();
    final id =
        diary.supplies.items.map((it) => it.id).firstWhere((it) => it != 1);
    await diary.addLiquid(diary.liquid(id, 2, '0.5'));
    await expectVial(id, '10', '2.5', '4');

    final renamed = await prepare({...row, 'name': 'Renamed'});
    expect(renamed.rows.single.differences, ['name']);
    await renamed.apply(renamed.rows.toSet(), preferences);
    await diary.refresh();
    expect(diary.item(id).name, 'Renamed');
    await expectVial(id, '10', '2.5', '4');

    final corrected =
        await prepare({...row, 'name': 'Renamed', 'dosePerUnit': '10'});
    await corrected.apply(corrected.rows.toSet(), preferences);
    await diary.refresh();
    await expectVial(id, '10', '1.5', '20/3');
    expect(
        (await prepare({...row, 'name': 'Renamed', 'dosePerUnit': '10'}))
            .rows
            .single
            .state,
        MergeState.present);
  });

  test('what a deleted vial gave stays with the dose', () async {
    final dose = await diary.take(1, 1, '2');
    await diary.supplies.deleteItem(diary.item(1));

    final part = (await diary.store.vialsOfDose(dose.id)).single;

    expect((part.supplyItemId, part.amount, part.volume),
        (null, _d('2'), _f('0.4')));
  });
}
