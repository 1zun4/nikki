import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/util/fractions.dart';
import 'package:rational/rational.dart';

import '../../fixtures.dart';

Decimal _d(String raw) => Decimal.parse(raw);

Rational _f(String raw) => raw.toFraction;

DateTime _day(int day) => DateTime.utc(2026, 3, day, 8);

/// @agent claude-opus-5-6
VialLiquid _liquid(int day, String volume) =>
    VialLiquid(id: 100 + day, vialId: 1, volume: _f(volume), time: _day(day));

/// @agent claude-opus-5-6
void main() {
  for (final (unit, factor) in [('mg', '1'), ('µg', '0.001'), ('IU', '250')]) {
    Decimal amount(String mg) => _d(mg) * _d(factor);
    Rational strength(String perMl) => _f(perMl) * _d(factor).toRational();

    VialDose dose(int day, String taken,
            {String? lost, String? strength, int id = 0}) =>
        VialDose(
          id: id == 0 ? day : id,
          intakeId: id == 0 ? day : id,
          time: _day(day),
          amount: amount(taken),
          lost: lost == null ? null : _d(lost),
          strength: strength == null ? null : amount(strength),
        );

    VialHistory vial({
      List<VialDose> doses = const [],
      List<VialLiquid> liquids = const [],
      String total = '10',
      String start = '5',
    }) =>
        VialHistory(
          aMedicationSupplyItem(
            administrationRoute: AdministrationRoute.injection,
            id: 1,
            totalDose: amount(total),
            usedDose: Decimal.zero,
            dosePerUnit: strength(start).stored,
          ),
          vial: Vial(
            id: 1,
            supplyItemId: 1,
            stage: VialStage.inUse,
            startStrength: strength(start),
          ),
          doses: doses,
          liquids: liquids,
        );

    void expectNow(
        VialContents contents, String left, String volume, String perMl) {
      expect(contents.amount, amount(left));
      expect(contents.volume.value, _f(volume));
      expect(contents.strength.value, strength(perMl));
      expect(contents.strength.problem, isNull);
    }

    Rational? units(VialHistory history, String taken) =>
        history.now.draw(amount(taken)).units.value;

    group('10 $unit in 2 mL', () {
      final first = dose(1, '2', strength: '5');

      test('2 taken', () {
        final history = vial(doses: [first]);

        expect(vial().now.draw(amount('2')).units.value, _f('40'));
        expect(vial().now.draw(amount('2')).volume.value, _f('0.4'));
        expectNow(history.now, '8', '1.6', '5');
      });

      test('then 0.4 mL added', () {
        final history = vial(doses: [first], liquids: [_liquid(2, '0.4')]);

        expectNow(history.now, '8', '2', '4');
        expectNow(history.at(_day(1)), '8', '1.6', '5');
        expect(units(history, '2'), _f('50'));
        expect(history.steps.first.drawnVolume, _f('0.4'));
        expect(history.dosesWithOtherStrength, isEmpty);
      });

      test('then the old dose deleted', () {
        final history = vial(liquids: [_liquid(2, '0.4')]);

        expectNow(history.now, '10', '2.4', '25/6');
        expect(units(history, '2'), _f('48'));
      });

      test('instead 2 taken again, then 0.5 mL added', () {
        final history = vial(
          doses: [first, dose(3, '2', strength: '4')],
          liquids: [_liquid(2, '0.4'), _liquid(4, '0.5')],
        );

        expect(history.steps[2].drawnVolume, _f('0.5'));
        expectNow(history.now, '6', '2', '3');
        expect(units(history, '2'), _f('200/3'));
        expect(history.dosesWithOtherStrength, isEmpty);
      });

      for (final stored in ['5', null]) {
        test('0.1 mL waste and 50 µL dead space, stored strength $stored', () {
          final history = vial(
            doses: [dose(1, '2', lost: '0.15', strength: stored)],
            liquids: [_liquid(2, '0.55')],
          );

          expectNow(history.now, '7.25', '2', '3.625');
          expect(history.drawn, amount('2.75'));
          expect(history.copyWith(doses: []).now.amount, amount('10'));
        });
      }

      test('liquid entered later for an earlier day', () {
        final history = vial(
          doses: [first, dose(3, '2', strength: '5')],
          liquids: [_liquid(2, '0.4')],
        );

        expect(history.now.strength.value, strength('4'));
        final asked = history.dosesWithOtherStrength.single;
        expect(asked.dose!.id, 3);
        expect(asked.drawnVolume, _f('0.4'));
        expect(asked.doseOfDrawnVolume, amount('1.6'));
        expect(asked.volumeOfDose, _f('0.5'));
        for (final (answer, left) in [
          (dose(3, '1.6', strength: '4'), '6.4'),
          (dose(3, '2', strength: '4'), '6'),
        ]) {
          final answered = history.copyWith(doses: [first, answer]);
          expect(answered.now.amount, amount(left));
          expect(answered.now.strength.value, strength('4'));
          expect(answered.dosesWithOtherStrength, isEmpty);
        }
      });

      test('0.5 mL added', () {
        final history = vial(doses: [first], liquids: [_liquid(2, '0.5')]);

        expectNow(history.now, '8', '2.1', '80/21');
        expect(units(history, '2'), _f('52.5'));
        expect(
          history.now.strength.value!.stored,
          (_f('80/21') * _d(factor).toRational()).stored,
        );
      });

      test('published examples', () {
        expect(units(vial(start: '4'), '1'), _f('25'));
        expect(units(vial(total: '80', start: '20'), '4'), _f('20'));
      });

      test('two vials for one dose', () {
        final nearlyEmpty = vial(doses: [dose(1, '9')]).now;
        final split = SplitDraw(
          amount('3'),
          first: nearlyEmpty,
          second: vial(total: '8', start: '4').now,
          lost: _d('0.1'),
        );

        expect(split.fromFirst, amount('1'));
        expect(split.fromSecond, amount('2'));
        expect(split.draw.volume.value, _f('0.7'));
        expect(split.draw.units.value, _f('70'));
        expect(split.draw.doesNotFit, isEmpty);
        expect(
          SplitDraw(
            amount('3'),
            first: nearlyEmpty,
            second: vial(total: '2', start: '4').now,
            lost: _d('0.1'),
          ).draw.doesNotFit,
          {VialProblem.vialTooEmpty},
        );
      });
    });
  }

  test('the digits of a strength that never ends', () {
    expect(_f('80/21').stored, _d('3.809523809523809523'));
    expect(_f('1/3000000').stored.toString().replaceAll(RegExp('^0.0*'), ''),
        hasLength(greaterThanOrEqualTo(12)));
  });

  test('a blend: all parts by the same factor', () {
    final parts = [
      CompoundPart(compound: 'BPC-157', amount: _d('10')),
      CompoundPart(compound: 'TB-500', amount: _d('5')),
    ];
    final total = blendTotal(parts).value!;
    expect(total, _d('15'));
    final blend = Vial(
        id: 1, stage: VialStage.inUse, parts: parts, startStrength: _f('7.5'));
    final contents = VialContents.ofStrength(total, blend.startStrength!)
        .withAmount(_d('12'))
        .withLiquid(_f('0.4'));
    List<Rational> amounts(Rational of) => [
          for (final (_, amount) in blend.partsIn(of)) amount,
        ];

    expect(amounts(contents.strength.value!), [_f('4'), _f('2')]);
    expect(amounts(contents.strength.value! * _f('0.5')), [_f('2'), _f('1')]);
    expect(
      blendTotal([
        ...parts,
        CompoundPart(compound: 'hCG', amount: _d('5000'), rawUnit: 'IU'),
      ]),
      (value: null, problem: VialProblem.differentUnits),
    );
    expect(blendTotal(const []).problem, VialProblem.noDose);
    expect(
      blendTotal([
        ...parts,
        CompoundPart(compound: 'open', amount: Decimal.zero),
      ]),
      (value: null, problem: VialProblem.noDose),
    );
  });

  group('the calculator', () {
    final left = VialContents.ofStrength(_d('8'), _f('5'));

    test('powder and liquid', () {
      final powder = VialContents.powder(_d('10'));

      expect(powder.strength, (value: null, problem: VialProblem.notMixed));
      expect(powder.volume.value, Rational.zero);
      expect(powder.withLiquid(_f('2.5')).strength.value, _f('4'));
      expect(powder.liquidForStrength(_f('4')).value, _f('2.5'));
      expect(powder.draw(_d('1')).units,
          (value: null, problem: VialProblem.notMixed));
    });

    test('liquid for a wanted volume or strength', () {
      expect(left.liquidForVolume(_f('2')).value, _f('0.4'));
      expect(left.liquidForStrength(_f('4')).value, _f('0.4'));
      expect(left.liquidForStrength(_f('3')).value, _f('16/15'));
      for (final answer in [
        left.liquidForVolume(_f('1.6')),
        left.liquidForStrength(_f('5')),
        left.liquidForStrength(_f('6')),
      ]) {
        expect(answer, (value: null, problem: VialProblem.takesLiquidAway));
      }
      expect(left.liquidForStrength(Rational.zero).problem,
          VialProblem.notPositive);
      expect(left.withAmount(Decimal.zero).liquidForVolume(_f('2')).problem,
          VialProblem.empty);
    });

    test('nothing sensible typed', () {
      expect(left.withLiquid(Rational.zero).strength.problem,
          VialProblem.notPositive);
      expect(VialContents.ofStrength(_d('8'), Rational.zero).strength.problem,
          VialProblem.noStrength);
      expect(left.draw(_d('0')).units.problem, VialProblem.notPositive);
      expect(left.draw(_d('2'), lost: _d('-1')).units.problem,
          VialProblem.notPositive);
    });

    test('where a draw does not fit', () {
      Set<VialProblem> doesNotFit(String dose, SyringeSize? syringe,
              {String? lost}) =>
          left
              .draw(_d(dose),
                  syringe: syringe, lost: lost == null ? null : _d(lost))
              .doesNotFit;

      expect(doesNotFit('1.5', SyringeSize.units30), isEmpty);
      expect(doesNotFit('1.51', SyringeSize.units30),
          {VialProblem.syringeTooSmall});
      expect(doesNotFit('2.5', SyringeSize.units50), isEmpty);
      expect(doesNotFit('5', SyringeSize.units100), isEmpty);
      expect(doesNotFit('8', SyringeSize.ml3), isEmpty);
      expect(doesNotFit('8', null, lost: '0.01'), {VialProblem.vialTooEmpty});
      expect(doesNotFit('8.01', SyringeSize.units100),
          {VialProblem.syringeTooSmall, VialProblem.vialTooEmpty});
      expect(doesNotFit('7.5', null, lost: '0.1'), isEmpty);
      expect(doesNotFit('7.5', null, lost: '0.11'), {VialProblem.vialTooEmpty});
      for (final size in SyringeSize.values) {
        if (size.units case final units?) {
          expect(size.volume * _f('100'), Rational.fromInt(units));
        }
      }
    });
  });

  test('how much is missing, with the waste', () {
    final vial = VialContents.ofStrength(_d('4'), _f('20'));
    final empty = VialContents.ofStrength(_d('-1'), _f('20'));

    expect(vial.draw(_d('4')).missing, isNull);
    expect(vial.draw(_d('5')).missing, (amount: _d('1'), volume: _f('0.05')));
    expect(vial.draw(_d('4'), lost: _d('0.1')).missing,
        (amount: _d('2'), volume: _f('0.1')));
    expect(empty.draw(_d('2')).missing, (amount: _d('2'), volume: _f('0.1')));
    expect(
      SplitDraw(
        _d('6'),
        first: VialContents.ofStrength(_d('1'), _f('5')),
        second: vial,
        lost: _d('0.1'),
      ).draw.missing,
      (amount: _d('3'), volume: _f('0.15')),
    );
  });

  test('where a draw from two vials does not fit', () {
    Set<VialProblem> doesNotFit(String dose,
            {String lost = '0', SyringeSize? syringe}) =>
        SplitDraw(
          _d(dose),
          first: VialContents.ofStrength(_d('1'), _f('5')),
          second: VialContents.ofStrength(_d('4'), _f('20')),
          lost: _d(lost),
          syringe: syringe,
        ).draw.doesNotFit;

    expect(doesNotFit('5'), isEmpty);
    expect(doesNotFit('5.01'), {VialProblem.vialTooEmpty});
    expect(doesNotFit('3', lost: '0.1'), isEmpty);
    expect(doesNotFit('3', lost: '0.11'), {VialProblem.vialTooEmpty});
    expect(doesNotFit('3', syringe: SyringeSize.units30), isEmpty);
    expect(doesNotFit('3.2', syringe: SyringeSize.units30),
        {VialProblem.syringeTooSmall});
  });

  test('a stored strength of zero has no draw', () {
    IntakeSupply part(String strength) => IntakeSupply(
        id: 1,
        intakeId: 1,
        supplyItemId: 1,
        amount: _d('2'),
        strength: _d(strength));

    expect(part('0').volume, isNull);
    expect(part('5').volume, _f('0.4'));
  });

  group('order of time', () {
    final item = aMedicationSupplyItem(
      administrationRoute: AdministrationRoute.injection,
      id: 1,
      totalDose: _d('10'),
      usedDose: Decimal.zero,
      dosePerUnit: _d('5'),
    );
    final vial = Vial(
        id: 1, supplyItemId: 1, stage: VialStage.inUse, startStrength: _f('5'));
    SupplyAdjustment adjustment(String reason) => SupplyAdjustment(
        id: 1,
        supplyItemId: 1,
        change: _d('-2'),
        reason: reason,
        dateTime: _day(9));

    test('an adjustment without a time of its own counts from the start', () {
      Rational? now(String reason) => VialHistory(
            item,
            vial: vial,
            liquids: [_liquid(2, '0.4')],
            adjustments: [adjustment(reason)],
          ).now.strength.value;

      expect(now('import'), _f('4'));
      expect(now('edited'), _f('4'));
      expect(now(AdjustmentReason.spilled.name), _f('25/6'));
    });

    test('a correction keeps its note when the unit changes', () {
      final kept = VialHistory(item, vial: vial, adjustments: [
        SupplyAdjustment(
          id: 1,
          supplyItemId: 1,
          change: _d('-2'),
          reason: AdjustmentReason.spilled.name,
          note: 'Dropped',
          dateTime: _day(9),
        ),
      ])
          .withStart(
            totalDose: _d('20'),
            strength: _f('10'),
            molecule: item.molecule.copyWith(massUnit: 'pieces'),
          )
          .adjustments
          .single;
      expect((kept.note, kept.change), ('Dropped', _d('-4')));
    });

    test('a mixed powder starts after its liquid', () {
      final mixed = Vial(
          id: 1, supplyItemId: 1, stage: VialStage.inUse, mixedOn: _day(1));
      final history = VialHistory(
        item,
        vial: mixed,
        liquids: [
          _liquid(1, '1.5'),
          VialLiquid(id: 7, vialId: 1, volume: _f('0.5'), time: _day(1))
        ],
        adjustments: [adjustment('edited')],
      );

      expect(history.hasAddedLiquid, isFalse);
      expect(history.now.amount, _d('8'));
      expect(history.now.strength.value, _f('5'));
      expect(history.now.volume.value, _f('1.6'));
    });

    test('liquid in an empty or overdrawn vial has no strength', () {
      for (final taken in ['10', '12']) {
        final history = VialHistory(
          item,
          vial: vial,
          liquids: [_liquid(2, '0.4')],
          doses: [
            VialDose(id: 1, intakeId: 1, time: _day(1), amount: _d(taken)),
          ],
        );

        expect(history.now.strength,
            (value: null, problem: VialProblem.emptyWhenLiquidCame));
        expect(history.now.volume.value, isNull);
        expect(history.now.amount, Decimal.zero);
      }
    });

    test('added liquid without a strength at the start', () {
      final history = VialHistory(item, liquids: [_liquid(2, '0.4')]);

      expect(
          history.now.strength, (value: null, problem: VialProblem.noStrength));
    });

    test('a supply without liquid has the strength it says', () {
      final corrected = VialHistory(
        item.copyWith(dosePerUnit: _d('4')),
        vial: vial,
        doses: [
          VialDose(
              id: 1,
              intakeId: 1,
              time: _day(1),
              amount: _d('2'),
              lost: _d('0.1'),
              strength: _d('5')),
        ],
      );

      expect(corrected.now.strength.value, _f('4'));
      expect(corrected.drawn, _d('2.4'));
      expect(corrected.dosesWithOtherStrength, hasLength(1));
    });

    test('liquid counts before a dose of the same moment', () {
      final history = VialHistory(
        item,
        vial: vial,
        liquids: [_liquid(1, '0.5')],
        doses: [
          VialDose(id: 1, intakeId: 1, time: _day(1), amount: _d('2')),
        ],
      );

      expect(history.steps.last.volumeOfDose, _f('0.5'));
    });
  });

  test('the amount in a volume, a vial by strength and volume', () {
    final vial = VialContents.filled(_d('3'), strength: _d('0.4'));
    expect(vial.amount, _d('1.2'));
    expect(vial.volume.value, _f('3'));
    expect(vial.amountIn(_f('1/2')), _d('0.2'));
    expect(VialContents.powder(_d('1')).amountIn(_f('1')), isNull);
    expect(VialContents.filled(_d('0'), strength: _d('5')).amount, _d('0'));
  });

  test('how much of the syringe a draw fills', () {
    final vial = VialContents.ofStrength(_d('10'), _f('10/3'));
    expect(vial.draw(_d('1')).partOf(SyringeSize.units30), 1);
    expect(
        vial.draw(_d('1'), syringe: SyringeSize.units30).doesNotFit, isEmpty);
    expect(vial.draw(_d('2')).partOf(SyringeSize.units30), 1);
    expect(vial.draw(_d('1')).partOf(SyringeSize.ml3), closeTo(0.1, 1e-9));
  });

  group('one dose exchanged', () {
    VialDose dose(int intakeId, String amount) => VialDose(
          id: intakeId,
          intakeId: intakeId,
          time: _day(intakeId),
          amount: _d(amount),
        );
    final item = aMedicationSupplyItem(
      administrationRoute: AdministrationRoute.injection,
      totalDose: _d('10'),
      usedDose: _d('0'),
      dosePerUnit: _d('5'),
    );
    final history = VialHistory(
      item,
      vial: Vial(
        id: 1,
        stage: VialStage.inUse,
        startStrength: _f('5'),
        parts: [
          CompoundPart(compound: 'A', amount: _d('8')),
          CompoundPart(compound: 'B', amount: _d('2')),
        ],
      ),
      doses: [dose(1, '2'), dose(2, '3')],
      liquids: [
        VialLiquid(id: 9, vialId: 1, volume: _f('0.4'), time: _day(3)),
      ],
    );

    test('taken out, replaced and added', () {
      expect(history.now.volume.value, _f('1.4'));
      expect(history.withDose(1, null).now.amount, _d('7'));
      expect(history.withDose(1, null).now.volume.value, _f('1.8'));
      expect(history.withDose(1, dose(1, '1')).now.amount, _d('6'));
      expect(history.withDose(5, dose(5, '1')).now.amount, _d('4'));
      expect(history.stepOf(2)!.dose!.amount, _d('3'));
      expect(history.stepOf(7), isNull);
    });

    test('parts of a dose from two vials', () {
      expect(
        [
          for (final (part, share)
              in partsOfDose([(history, _d('1')), (history, _d('0.5'))]))
            (part.compound, share),
        ],
        [('A', _f('1.2')), ('B', _f('0.3'))],
      );
    });
  });

  test('a vial keeps everything in its row', () {
    final vial = Vial(
      id: 1,
      stage: VialStage.powder,
      name: 'BPC',
      amount: _d('10'),
      startStrength: _f('10/3'),
      mixedOn: _day(1),
      syringe: SyringeSize.units30,
      parts: [
        CompoundPart(
          compound: 'BPC-157',
          amount: _d('10'),
          displayUnit: DoseUnit.ug,
        ),
      ],
    );

    expect(Vial.fromMap(vial.toMap()).toMap(), vial.toMap());
    final read = Vial.fromMap(vial.toMap());
    expect((read.startStrength, read.syringe, read.mixedOn),
        (_f('10/3'), SyringeSize.units30, _day(1)));
  });

  test('another vial like this was neither mixed nor opened yet', () {
    final vial = Vial(
      id: 1,
      stage: VialStage.inUse,
      amount: _d('10'),
      mixedOn: _day(1),
      openedOn: Date(year: 2027, day: 2),
      expiresOn: Date(year: 2027, month: 1, day: 20),
      discardOn: Date(year: 2027, month: 1, day: 28),
      lot: 'L-1',
    ).another;
    expect(vial.amount, _d('10'));
    expect(
      [
        vial.mixedOn,
        vial.openedOn,
        vial.expiresOn,
        vial.discardOn,
        vial.lot,
      ],
      everyElement(isNull),
    );
  });

  test('another blend like this has what was corrected', () {
    CompoundPart part(String compound, String amount) =>
        CompoundPart(compound: compound, amount: _d(amount));
    final blend = VialHistory(
      aMedicationSupplyItem(
        administrationRoute: AdministrationRoute.injection,
        id: 1,
        totalDose: _d('15'),
        usedDose: _d('5'),
        dosePerUnit: _d('5'),
      ),
      vial: Vial(
        id: 1,
        supplyItemId: 1,
        stage: VialStage.inUse,
        startStrength: _f('5'),
        parts: [part('bpc-157', '10'), part('kpv', '5')],
      ),
    );
    expect(blend.another.parts, blend.vial!.parts);

    final corrected =
        blend.withStart(totalDose: _d('18'), strength: _f('6')).another;
    expect(corrected.amount, _d('18'));
    expect(
      [for (final it in corrected.parts) (it.compound, it.amount)],
      [('bpc-157', _d('12')), ('kpv', _d('6'))],
    );
  });
}
