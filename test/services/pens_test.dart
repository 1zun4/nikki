import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/util/fractions.dart';
import 'package:rational/rational.dart';

import '../diary.dart';
import '../fixtures.dart';
import '../schedule_table.dart' show mg;
import '../vials.dart';

const _tirzepatide = Molecule(name: 'tirzepatide', massUnit: 'mg');
const _onlyClicks = Molecule(name: 'tirzepatide', massUnit: 'pieces');

/// @agent claude-opus-5-6
void main() {
  late VialDiary diary;

  setUp(
      () async => diary = await VialDiary.open(await VialDiary.fastDatabase()));

  Future<MedicationSupplyItem> add(
    String amount,
    String strength, {
    PenKind? pen,
    String? sprayVolume,
    Molecule molecule = _tirzepatide,
    AdministrationRoute route = AdministrationRoute.injection,
    VialStage stage = VialStage.inUse,
  }) async {
    final before = {for (final it in diary.supplies.medicationItems) it.id};
    expect(
      await diary.supplies.changeVials((store) => store.addVials(Vial(
            id: 0,
            stage: stage,
            name: 'Supply',
            molecule: molecule,
            administrationRoute: route,
            amount: mg(amount),
            startStrength: strength.toFraction,
            pen: pen,
            sprayVolume: sprayVolume?.toFraction,
          ))),
      isNull,
    );
    return diary.supplies.medicationItems
        .singleWhere((it) => !before.contains(it.id));
  }

  MedicationSchedule scheduleOf(
    AdministrationRoute route, {
    SchedulingStrategy? scheduling,
    Date? startDate,
  }) =>
      MedicationSchedule(
        id: diary.scheduleId,
        name: 'Schedule',
        dose: mg('2.5'),
        scheduling: scheduling ?? aSchedulingStrategy(),
        startDate: startDate ?? Date(year: 2026, month: 3, day: 1),
        molecule: _tirzepatide,
        administrationRoute: route,
        dosingBasis: aMedicationSchedule().dosingBasis,
      );

  VialContents contentsOf(MedicationSupplyItem item) =>
      diary.supplies.contentsOf(diary.item(item.id));

  test('300 clicks and 15 mg are 0.05 mg per click, 2.4 mg are 48', () async {
    final pen = await add('15', '15/300', pen: PenKind.clicks);
    final contents = contentsOf(pen);
    expect(contents.measure, Measure.clicks);
    expect(contents.volume.value, Rational.fromInt(300));
    expect(contents.strength.value, '0.05'.toFraction);
    expect(contents.draw(mg('2.4')).volume.value, Rational.fromInt(48));
    expect(contents.draw(mg('2.4')).doesNotFit, isEmpty);
    expect(contents.amountIn(Rational.fromInt(48)), mg('2.4'));
    expect(contents.draw(mg('2.42')).doesNotFit, {VialProblem.notWhole});

    await diary.take(pen.id, 1, '2.4');
    expect(contentsOf(pen).volume.value, Rational.fromInt(252));
    expect(diary.item(pen.id).remainingDose, mg('12.6'));
  });

  test('lost clicks are weighed as clicks, not as mg', () async {
    final contents = contentsOf(await add('15', '0.05', pen: PenKind.clicks));
    expect(contents.draw(mg('14.9'), lost: mg('2')).doesNotFit, isEmpty);
    expect(contents.draw(mg('14.9'), lost: mg('3')).doesNotFit,
        {VialProblem.vialTooEmpty});
  });

  test('a pen by volume takes the share of its units', () async {
    final pen = await add('15', '5', pen: PenKind.volume);
    final contents = contentsOf(pen);
    expect(contents.measure, Measure.milliliters);
    expect(contents.volume.value, '3'.toFraction);
    expect(contents.draw(mg('2')).units.value, '40'.toFraction);
    expect(contents.amountIn('40'.toFraction / unitsIn(Rational.one)), mg('2'));
  });

  test('all clicks of a pen are all of its amount', () async {
    final pen = await add('10', '10/3', pen: PenKind.clicks);
    expect(contentsOf(pen).amountIn(Rational.fromInt(3)), mg('10'));
    await diary.take(pen.id, 1, '${contentsOf(pen).amountIn(Rational.one)}');
    await diary.take(
        pen.id, 2, '${contentsOf(pen).amountIn(Rational.fromInt(2))}');
    expect(diary.item(pen.id).remainingDose, Decimal.zero);
    expect(diary.supplies.stageOf(diary.item(pen.id)), VialStage.empty);
  });

  test('a pen of set doses runs out in the middle of a titration', () async {
    final pen = await add('10', '2.5', pen: PenKind.doses);
    expect(contentsOf(pen).volume.value, Rational.fromInt(4));
    const once = [TimedDose(time: TimeOfDay(hour: 8, minute: 0))];
    const weekly = BlocksSchedule(blocks: [
      WeekdayBlock(daysOfWeek: [1], doses: once),
    ]);
    final schedule = scheduleOf(
      AdministrationRoute.injection,
      startDate: Date(year: 2026, month: 3, day: 2),
      scheduling: TitrationSchedule(steps: [
        TitrationStep(startWeek: 1, dose: mg('2.5'), scheduling: weekly),
        TitrationStep(startWeek: 3, dose: mg('5'), scheduling: weekly),
      ]),
    );
    StockNotice noticeAt(DateTime now, List<MedicationIntake> intakes) =>
        withClock(
          Clock.fixed(now),
          () => stockNotices(
            diary.supplies.stock,
            [DoseHistory(Regimen(schedule), intakes)],
            const StockLimits(),
          ).single,
        );
    expect(
      noticeAt(DateTime(2026, 3, 2, 7), const []).runsOutOn,
      Date(year: 2026, month: 3, day: 23),
    );

    await diary.take(pen.id, 1, '2.5');
    await diary.take(pen.id, 8, '2.5');
    expect(contentsOf(pen).volume.value, Rational.fromInt(2));
    expect(contentsOf(pen).draw(mg('5')).volume.value, Rational.fromInt(2));
    expect(contentsOf(pen).draw(mg('5')).doesNotFit, isEmpty);
    await diary.take(pen.id, 15, '5');
    expect(
        contentsOf(pen).draw(mg('5')).doesNotFit, {VialProblem.vialTooEmpty});
  });

  test('every new route is read back', () async {
    for (final route in AdministrationRoute.values) {
      final schedule = scheduleOf(route);
      expect(MedicationScheduleMapper.fromMap(schedule.toMap()), schedule);
      await diary.db.update('medication_schedules', schedule.toMap(),
          where: 'id = ?', whereArgs: [diary.scheduleId]);
      expect(
        (await diary.db.schedules())[diary.scheduleId]!.administrationRoute,
        route,
      );
    }
    for (final type in InjectionType.values) {
      final item = await add('10', '5');
      final intake = await diary.manager.takeMedication(
        takenDose: mg('1'),
        takenDateTime: VialDiary.day(1),
        medicationItem: item,
        schedule: scheduleOf(AdministrationRoute.injection),
        injectionType: type,
      );
      expect((await diary.db.intakes())[intake.id]!.injectionType, type);
    }
    expect(AdministrationRoute.values.map((it) => it.name).take(9), [
      'injection',
      'oral',
      'sublingual',
      'patch',
      'gel',
      'implant',
      'suppository',
      'transdermalSpray',
      'transdermalDrops',
    ]);
  });

  test('liquid lowers the amount per spray and goes into no pen', () async {
    final spray = await add('12', '0.1',
        sprayVolume: '0.1', route: AdministrationRoute.intranasal);
    expect(contentsOf(spray).volume.value, Rational.fromInt(120));
    expect(contentsOf(spray).liquid.value, '12'.toFraction);
    await diary.take(spray.id, 1, '2');
    expect(contentsOf(spray).volume.value, Rational.fromInt(100));
    expect(await diary.addLiquid(diary.liquid(spray.id, 2, '10')), isNull);
    expect(contentsOf(spray).volume.value, Rational.fromInt(200));
    expect(contentsOf(spray).strength.value, '0.05'.toFraction);
    expect(diary.item(spray.id).remainingDose, mg('10'));

    final unknown =
        await add('12', '0.1', route: AdministrationRoute.intranasal);
    expect(await diary.addLiquid(diary.liquid(unknown.id, 2, '10')),
        VialProblem.noSprayVolume);
    expect(contentsOf(unknown).strength.value, '0.1'.toFraction);

    for (final kind in PenKind.values) {
      final pen = await add('10', '5', pen: kind);
      expect(await diary.addLiquid(diary.liquid(pen.id, 2, '1')),
          VialProblem.takesNoLiquid);
    }
    final tablets = await add('100', '25', route: AdministrationRoute.oral);
    expect(await diary.addLiquid(diary.liquid(tablets.id, 2, '1')),
        VialProblem.takesNoLiquid);
  });

  test('waste counts clicks, dead space only what a syringe draws', () async {
    Future<Decimal> leftAfter(PenKind? pen, String strength) async {
      final item = await add('10', strength, pen: pen);
      await diary.take(item.id, 1, '1', wasted: '2', deadSpace: '10');
      return diary.item(item.id).remainingDose;
    }

    expect(await leftAfter(PenKind.clicks, '0.05'), mg('8.9'));
    expect(await leftAfter(PenKind.doses, '2.5'), mg('4'));
    expect(await leftAfter(PenKind.volume, '1'), mg('7'));
    expect(await leftAfter(null, '1'), mg('6.99'));
  });

  test('a dose from two containers that count differently', () async {
    final doses = await add('5', '2.5', pen: PenKind.doses);
    final clicks = await add('15', '0.05', pen: PenKind.clicks);
    final split = SplitDraw(
      mg('6'),
      first: contentsOf(doses),
      second: contentsOf(clicks),
    );
    expect(split.fromFirst, mg('5'));
    expect(split.fromSecond, mg('1'));
    expect(split.draw.volume.problem, VialProblem.differentMeasures);
    expect(split.draw.doesNotFit, isEmpty);

    final intake =
        await diary.take(clicks.id, 1, '6', otherVials: {doses.id: mg('5')});
    expect(contentsOf(doses).volume.value, Rational.zero);
    expect(contentsOf(clicks).volume.value, Rational.fromInt(280));

    await diary.supplies.deleteItem(diary.item(doses.id));
    final part = diary.supplies.deletedVialsOfDose(intake.id).single;
    expect((part.measure, part.volume), (Measure.doses, Rational.fromInt(2)));

    await diary.refresh();
    await diary.edit(diary.intakes.intakes.single, dose: '7');
    expect(diary.supplies.deletedVialsOfDose(intake.id).single.measure,
        Measure.doses);
    expect(contentsOf(clicks).volume.value, Rational.fromInt(260));
  });

  test('the rest of the first pen is no whole number of clicks', () async {
    final rest = await add('0.12', '0.05', pen: PenKind.clicks);
    final full = await add('15', '0.05', pen: PenKind.clicks);
    SplitDraw split(String dose) => SplitDraw(
          mg(dose),
          first: contentsOf(rest),
          second: contentsOf(full),
        );
    expect(split('1.12').draw.doesNotFit, {VialProblem.notWhole});
    await diary.take(rest.id, 1, '0.02');
    expect(split('1.1').draw.doesNotFit, isEmpty);
    expect(split('1.12').draw.doesNotFit, {VialProblem.notWhole});
  });

  test('a dose keeps its clicks after its pen was deleted', () async {
    final pen = await add('15', '0.05', pen: PenKind.clicks);
    final intake = await diary.take(pen.id, 1, '2.4');
    await diary.supplies.deleteItem(diary.item(pen.id));
    await diary.refresh();
    await diary.edit(diary.intakes.intakes.single, on: 2);
    await diary.refresh();
    final row = (await diary.db.query('nikki_intake_supplies',
            where: 'id = ?', whereArgs: [intake.id]))
        .single;
    final part = IntakeSupply.fromMap(row);
    expect(part.supplyItemId, isNull);
    expect(diary.supplies.deletedVialsOfDose(intake.id), isEmpty);
    expect(diary.supplies.measureOfDeletedVial(intake.id), Measure.clicks);
    expect((part.measure, part.volume), (Measure.clicks, Rational.fromInt(48)));
  });

  group('a pen without its amount', () {
    test('counts clicks and is found for the dose it cannot serve', () async {
      final pen =
          await add('300', '1', pen: PenKind.clicks, molecule: _onlyClicks);
      expect(contentsOf(pen).countsOnly(pen.molecule), isTrue);
      expect(
        diary.supplies.getItemsForMedication(
            _tirzepatide, AdministrationRoute.injection, null),
        isEmpty,
      );
      List<SupplyItem> found({
        Molecule molecule = _tirzepatide,
        AdministrationRoute route = AdministrationRoute.injection,
      }) =>
          diary.supplies.getItemsInOtherUnit(molecule, route, null);
      expect(found(), [diary.item(pen.id)]);
      expect(found(route: AdministrationRoute.oral), isEmpty);
      expect(found(molecule: _onlyClicks), isEmpty);
      expect(found(molecule: const Molecule(name: 'other', massUnit: 'mg')),
          isEmpty);
    });

    test('is repaired with its amount, what was adjusted with it', () async {
      final pen =
          await add('300', '1', pen: PenKind.clicks, molecule: _onlyClicks);
      await diary.store
          .adjust(pen.id, left: mg('240'), reason: AdjustmentReason.counted);
      await diary.supplies.changeVials((store) => store.correctStart(
            pen.id,
            totalDose: mg('15'),
            strength: '15/300'.toFraction,
            molecule: _tirzepatide,
          ));
      expect(diary.item(pen.id).remainingDose, mg('12'));
      expect(contentsOf(pen).volume.value, Rational.fromInt(240));
      expect(
        diary.supplies.getItemsForMedication(
            _tirzepatide, AdministrationRoute.injection, null),
        [diary.item(pen.id)],
      );
    });

    test('keeps its unit once doses were taken', () async {
      final pen =
          await add('300', '1', pen: PenKind.clicks, molecule: _onlyClicks);
      await diary.take(pen.id, 1, '48');
      expect(
        await diary.store.correctStart(pen.id,
            totalDose: mg('15'),
            strength: '15/300'.toFraction,
            molecule: _tirzepatide),
        VialProblem.dosesInOtherUnit,
      );
      expect(
        await diary.store.correctStart(pen.id,
            totalDose: mg('300'), strength: Rational.one, pen: PenKind.doses),
        VialProblem.dosesInOtherUnit,
      );
      expect(contentsOf(pen).volume.value, Rational.fromInt(252));
    });
  });

  test('tablets are taken with one tap, not from a pack set aside', () async {
    final schedule = scheduleOf(AdministrationRoute.oral);
    final reserve = await add('100', '25',
        route: AdministrationRoute.oral, stage: VialStage.reserve);
    expect(diary.manager.canQuickTake(schedule), isFalse);
    final open = await add('100', '2.5', route: AdministrationRoute.oral);
    expect(diary.manager.canQuickTake(schedule), isTrue);
    expect(
        diary.manager.suggestMedicationItem(schedule: schedule)!.id, open.id);
    expect(diary.manager.drawOf(schedule, mg('5'))!.volume.value,
        Rational.fromInt(2));
    expect(diary.supplies.stageOf(reserve), VialStage.reserve);
  });

  test('clicks planned as pieces are not said twice', () async {
    final pen =
        await add('300', '1', pen: PenKind.clicks, molecule: _onlyClicks);
    final schedule = scheduleOf(AdministrationRoute.injection)
        .copyWith(molecule: _onlyClicks);
    expect(diary.manager.suggestMedicationItem(schedule: schedule)!.id, pen.id);
    expect(diary.manager.drawOf(schedule, mg('5')), isNull);
  });

  test('one tap takes no broken number of sprays', () async {
    final sprayed = scheduleOf(AdministrationRoute.intranasal);
    await add('100', '1', route: AdministrationRoute.intranasal);
    expect(diary.manager.canQuickTake(sprayed, dose: mg('2')), isTrue);
    expect(diary.manager.canQuickTake(sprayed), isFalse);
    final swallowed = scheduleOf(AdministrationRoute.oral);
    await add('100', '5', route: AdministrationRoute.oral);
    expect(diary.manager.canQuickTake(swallowed), isTrue);
  });

  test('a spray keeps its measure when a dose has another strength', () async {
    final spray = await add('12', '0.1',
        sprayVolume: '0.1', route: AdministrationRoute.intranasal);
    final intake = await diary.manager.takeMedication(
      takenDose: mg('1'),
      takenDateTime: VialDiary.day(3),
      medicationItem: spray,
      schedule: scheduleOf(AdministrationRoute.intranasal),
    );
    await diary.addLiquid(VialLiquid(
      id: 77,
      vialId: spray.id,
      volume: Rational.fromInt(3),
      time: VialDiary.day(2),
    ));
    expect(diary.supplies.dosesToAnswer, {intake.id: spray.id});
    final contents = diary.supplies.contentsAt(
        diary.item(spray.id), VialDiary.day(3),
        withoutIntake: intake.id);
    expect(contents.measure, Measure.sprays);
    expect(contents.draw(mg('1')).volume.value, Rational.fromInt(10));
  });

  test('a count close to a whole one is not shown as whole', () {
    String shown(String count) => count.toFraction.localizedIn(Measure.clicks);
    expect(shown('1'), '1 click');
    expect(shown('48'), '48 clicks');
    expect(shown('48.2'), '48.2 clicks');
    expect(shown('48.001'), '48.001 clicks');
    expect(shown('48.0000000001'), '48 clicks');
    expect(shown('1/3'), '0.33 clicks');
  });

  test('a dose edited to another pen keeps what each one counts', () async {
    final clicks = await add('15', '0.05', pen: PenKind.clicks);
    final doses = await add('10', '2.5', pen: PenKind.doses);
    final intake = await diary.take(clicks.id, 1, '2.5');
    await diary.edit(intake, vialId: doses.id);
    expect(contentsOf(clicks).volume.value, Rational.fromInt(300));
    expect(contentsOf(doses).volume.value, Rational.fromInt(3));
    final part = (await diary.db.query('nikki_intake_supplies')).single;
    expect(part['measure'], 'doses');
    await diary.manager.deleteIntake(diary.intakes.intakes.single);
    expect(contentsOf(doses).volume.value, Rational.fromInt(4));
  });

  test('dead space of an old supply without a page still counts', () async {
    final item = aMedicationSupplyItem(
        id: 7, usedDose: Decimal.zero, dosePerUnit: Decimal.one);
    await diary.supplies.add(item);
    await diary.manager.takeMedication(
      takenDose: Decimal.one,
      takenDateTime: VialDiary.day(1),
      medicationItem: item,
      schedule: scheduleOf(AdministrationRoute.oral),
      deadSpace: CustomDeadSpace(Decimal.fromInt(10)),
    );
    expect(diary.item(7).remainingDose, mg('8.99'));
  });
}
