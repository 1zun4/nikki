import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/vial.dart';
import 'package:rational/rational.dart';

import '../fixtures.dart';

const _daily = DailySchedule(intakeTimes: [TimeOfDay(hour: 9, minute: 0)]);

Decimal _mg(String value) => Decimal.parse(value);

Date _on(int month, int day) => Date(year: 2026, month: month, day: day);

/// @agent claude-opus-5-6
void main() {
  T today<T>(T Function() body) =>
      withClock(Clock.fixed(DateTime(2026, 3, 1, 8)), body);

  MedicationSchedule schedule({
    String dose = '1',
    SchedulingStrategy scheduling = _daily,
    AdministrationRoute route = AdministrationRoute.injection,
    Date? start,
  }) =>
      aMedicationSchedule(
        administrationRoute: route,
        scheduling: scheduling,
        startDate: start ?? _on(3, 1),
        dose: _mg(dose),
      );

  StockedItem vial(
    int id,
    String left, {
    String total = '10',
    VialStage stage = VialStage.inUse,
    AdministrationRoute route = AdministrationRoute.injection,
    Molecule molecule = KnownMolecules.estradiol,
    Date? expiresOn,
    Date? discardOn,
    int? owner,
  }) =>
      StockedItem(
        aMedicationSupplyItem(
          id: id,
          totalDose: _mg(total),
          usedDose: _mg(total) - _mg(left),
          molecule: molecule,
          administrationRoute: route,
        ),
        vial: Vial(
          id: id,
          supplyItemId: id,
          stage: stage,
          expiresOn: expiresOn,
          discardOn: discardOn,
        ),
        stage: stage,
        owner: owner,
      );

  StockedPowder powder(int id, String amount) => StockedPowder(Vial(
        id: id,
        stage: VialStage.powder,
        name: 'Powder',
        molecule: KnownMolecules.estradiol,
        administrationRoute: AdministrationRoute.injection,
        amount: _mg(amount),
      ));

  StockedBottle bottle(String left, {VialStage stage = VialStage.inUse}) =>
      StockedBottle(
        MixingLiquid(id: 90, volume: _mg('30'), stage: stage),
        Rational.parse(left),
      );

  Map<int, Date?> runOut(
    List<Stocked> stock,
    List<Regimen> regimens, {
    List<MedicationIntake> intakes = const [],
  }) =>
      today(() => {
            for (final notice in stockNotices(
              stock,
              [for (final it in regimens) DoseHistory(it, intakes)],
              const StockLimits(),
            ))
              if (notice.runsOutOn != null) notice.part.id: notice.runsOutOn,
          });

  List<int> low(List<Stocked> stock,
          [StockLimits limits = const StockLimits()]) =>
      today(() => [
            for (final notice in stockNotices(stock, const [], limits))
              if (notice.isLow) notice.part.id,
          ]);

  group('runs out', () {
    test('on the day of the first dose that is not covered', () {
      expect(runOut([vial(1, '3.5')], [Regimen(schedule())]), {1: _on(3, 4)});
      expect(runOut([vial(1, '3')], [Regimen(schedule())]), {1: _on(3, 4)});
      expect(runOut([vial(1, '4')], [Regimen(schedule())]), {1: _on(3, 5)});
    });

    test('earlier when the dose rises on its way', () {
      final rising = schedule(
        scheduling: TitrationSchedule(steps: [
          TitrationStep(startWeek: 1, dose: _mg('1'), scheduling: _daily),
          TitrationStep(startWeek: 2, dose: _mg('3'), scheduling: _daily),
        ]),
      );

      expect(runOut([vial(1, '10')], [Regimen(rising)]), {1: _on(3, 9)});
      expect(runOut([vial(1, '10')], [Regimen(schedule())]), {1: _on(3, 11)});
    });

    test('later with days off, never while paused or after the last day', () {
      final cycle = schedule(
        scheduling: CycleSchedule(daysOn: 2, daysOff: 5, doses: const [
          TimedDose(time: TimeOfDay(hour: 9, minute: 0)),
        ]),
      );
      expect(runOut([vial(1, '3')], [Regimen(cycle)]), {1: _on(3, 9)});

      final daily = schedule();
      final paused = Regimen(daily, changes: [
        ScheduleChange(
          before: daily,
          dateTime: DateTime(2026, 3, 1, 7),
          status: RegimenStatus.paused,
        ),
      ]);
      expect(runOut([vial(1, '3')], [paused]), isEmpty);

      final ending = Regimen(
        daily,
        state: ScheduleState(scheduleId: daily.id, endDate: _on(3, 3)),
      );
      expect(runOut([vial(1, '3')], [ending]), isEmpty);
      expect(runOut([vial(1, '2')], [ending]), {1: _on(3, 3)});
    });

    test('later when the dose of today is taken', () {
      final daily = schedule();
      final taken = aMedicationIntake(
        scheduleId: daily.id,
        takenDateTime: DateTime(2026, 3, 1, 7).toUtc(),
        scheduledDate: _on(3, 1),
        time: const TimeOfDay(hour: 9, minute: 0),
      );

      expect(runOut([vial(1, '3')], [Regimen(daily)], intakes: [taken]),
          {1: _on(3, 5)});
    });

    test('together with reserve and powder, said once at the vial in use', () {
      final stock = [
        vial(2, '2', stage: VialStage.reserve),
        vial(1, '2'),
        powder(3, '2'),
        vial(4, '9', stage: VialStage.discarded),
        vial(5, '0', stage: VialStage.empty),
      ];

      expect(runOut(stock, [Regimen(schedule())]), {1: _on(3, 7)});
      expect(runOut(stock.take(1).toList(), [Regimen(schedule())]),
          {2: _on(3, 3)});
    });

    test('with every schedule that uses it and none that does not', () {
      expect(
        runOut([
          vial(1, '4')
        ], [
          Regimen(schedule()),
          Regimen(schedule()),
          Regimen(schedule(route: AdministrationRoute.oral)),
        ]),
        {1: _on(3, 3)},
      );
    });

    test('nowhere without a planned amount', () {
      final daily = schedule();

      expect(runOut([vial(1, '3')], const []), isEmpty);
      expect(
        runOut([
          vial(1, '3')
        ], [
          Regimen(schedule(scheduling: const AsNeededSchedule())),
          Regimen(
            daily,
            state: ScheduleState(scheduleId: daily.id, reminderOnly: true),
          ),
        ]),
        isEmpty,
      );
    });
  });

  group('doses left', () {
    Map<int, int?> doses(
      List<Stocked> stock,
      List<Regimen> regimens, {
      Map<int, List<Regimen>> others = const {},
    }) =>
        today(() => {
              for (final notice in stockNotices(
                stock,
                [for (final it in regimens) DoseHistory(it, const [])],
                const StockLimits(),
                others: {
                  for (final MapEntry(:key, :value) in others.entries)
                    key: [for (final it in value) DoseHistory(it, const [])],
                },
              ))
                if (notice.dosesLeft != null) notice.part.id: notice.dosesLeft,
            });

    test('only whole ones, for each container by itself', () {
      expect(
        doses([
          vial(1, '3.9'),
          vial(2, '10', stage: VialStage.reserve),
          powder(3, '5.5'),
          vial(4, '0.5'),
          vial(5, '9', stage: VialStage.discarded),
          vial(6, '0', stage: VialStage.empty),
        ], [
          Regimen(schedule())
        ]),
        {1: 3, 2: 10, 3: 5, 4: 0},
      );
    });

    test('also for a pack that lasts longer than a year', () {
      expect(doses([vial(1, '500', total: '500')], [Regimen(schedule())]),
          {1: 500});
    });

    test('with the amounts in the order they come', () {
      final rising = schedule(
        scheduling: TitrationSchedule(steps: [
          TitrationStep(startWeek: 1, dose: _mg('1'), scheduling: _daily),
          TitrationStep(startWeek: 2, dose: _mg('3'), scheduling: _daily),
        ]),
      );

      expect(doses([vial(1, '5')], [Regimen(rising)]), {1: 5});
      expect(doses([vial(1, '13')], [Regimen(rising)]), {1: 9});
      expect(
        doses([vial(2, '10', stage: VialStage.reserve), vial(1, '8')],
            [Regimen(rising)]),
        {1: 7, 2: 3},
      );
      expect(
          doses([vial(1, '9000', total: '9000')], [Regimen(rising)]), isEmpty);
    });

    test('of several schedules and people, each with their own', () {
      final big = Regimen(schedule(dose: '2'));
      final small = Regimen(schedule());

      expect(doses([vial(1, '7')], [big, small]), {1: 4});
      expect(
        doses([
          vial(1, '7')
        ], [
          small
        ], others: {
          7: [big]
        }),
        {1: 5},
      );
      expect(
        doses([
          vial(1, '7', owner: yourself),
          vial(2, '7', owner: 7),
        ], [
          small
        ], others: {
          7: [big]
        }),
        {1: 7, 2: 3},
      );
      expect(
        doses([
          vial(1, '2', owner: yourself),
          vial(2, '4', owner: 7),
        ], [
          Regimen(schedule(dose: '3'))
        ], others: {
          7: [Regimen(schedule()), big]
        }),
        {1: 0, 2: 3},
      );
    });

    test('from a supply that a paused schedule uses, but no ended one', () {
      final daily = schedule();
      Regimen marked(RegimenStatus status) => Regimen(daily, changes: [
            ScheduleChange(
              before: daily,
              dateTime: DateTime(2026, 3, 1, 7),
              status: status,
            ),
          ]);
      final reminder = Regimen(
        daily,
        state: ScheduleState(scheduleId: daily.id, reminderOnly: true),
      );
      final part = vial(1, '5');

      today(() {
        expect(Regimen(daily).uses(part), isTrue);
        expect(marked(RegimenStatus.paused).uses(part), isTrue);
        expect(marked(RegimenStatus.ended).uses(part), isFalse);
        expect(reminder.uses(part), isFalse);
      });
    });

    test('as needed only when every amount is the same', () {
      Regimen needed(String dose) =>
          Regimen(schedule(dose: dose, scheduling: const AsNeededSchedule()));

      expect(doses([vial(1, '7')], [needed('2')]), {1: 3});
      expect(doses([vial(1, '7')], [needed('1'), Regimen(schedule())]), {1: 7});
      expect(
          doses([vial(1, '7')], [needed('2'), Regimen(schedule())]), isEmpty);
      expect(doses([vial(1, '7')], [needed('2'), needed('1')]), isEmpty);
    });

    test('nothing without a schedule that draws from it', () {
      final daily = schedule();
      final paused = Regimen(daily, changes: [
        ScheduleChange(
          before: daily,
          dateTime: DateTime(2026, 3, 1, 7),
          status: RegimenStatus.paused,
        ),
      ]);
      final reminder = Regimen(
        daily,
        state: ScheduleState(scheduleId: daily.id, reminderOnly: true),
      );
      final pausedNeed = schedule(scheduling: const AsNeededSchedule());

      for (final regimen in [
        paused,
        reminder,
        Regimen(schedule(route: AdministrationRoute.oral)),
        Regimen(pausedNeed, changes: [
          ScheduleChange(
            before: pausedNeed,
            dateTime: DateTime(2026, 3, 1, 7),
            status: RegimenStatus.paused,
          ),
        ]),
      ]) {
        expect(doses([vial(1, '7')], [regimen]), isEmpty);
      }
      expect(doses([vial(1, '7')], const []), isEmpty);
    });
  });

  group('with two people', () {
    List<StockNotice> notices(List<Stocked> stock) => today(() => stockNotices(
          stock,
          [DoseHistory(Regimen(schedule()), const [])],
          const StockLimits(),
          others: {
            7: [DoseHistory(Regimen(schedule()), const [])],
          },
        ));
    Map<int, Date?> dates(List<Stocked> stock) =>
        {for (final it in notices(stock)) it.part.id: it.runsOutOn};

    test('a shared vial runs out for both', () {
      expect(dates([vial(1, '10')]), {1: _on(3, 6)});
    });

    test('what is kept for one person lasts for them alone', () {
      final stock = [vial(1, '6', owner: yourself), vial(2, '3', owner: 7)];
      expect(dates(stock), {1: _on(3, 7), 2: _on(3, 4)});
      expect(
        {for (final it in notices(stock)) it.runOutKey},
        hasLength(2),
      );
    });

    test('their own goes first and leaves the shared one to the other', () {
      expect(
        dates([vial(1, '5', owner: yourself), vial(2, '5')]),
        {1: _on(3, 6), 2: _on(3, 6)},
      );
    });
  });

  group('is low', () {
    test('a vial in use by percent', () {
      expect(low([vial(1, '2'), vial(2, '2.01')]), [1]);
      expect(low([vial(1, '2')], const StockLimits(vialPercent: 19)), isEmpty);
      expect(
          low([vial(1, '2')], const StockLimits(vialPercent: null)), isEmpty);
    });

    test('not in reserve, not empty, not discarded', () {
      expect(
        low([
          vial(1, '1', stage: VialStage.reserve),
          vial(2, '0', stage: VialStage.empty),
          vial(3, '1', stage: VialStage.discarded),
          powder(4, '1'),
        ]),
        isEmpty,
      );
    });

    test('a bottle by mL', () {
      expect(low([bottle('5')]), [90]);
      expect(low([bottle('5.1')]), isEmpty);
      expect(low([bottle('0')]), isEmpty);
      expect(low([bottle('5', stage: VialStage.reserve)]), isEmpty);
      expect(low([bottle('5')], const StockLimits(bottleMilliliters: null)),
          isEmpty);
    });

    test('tablets and needles by pieces', () {
      final tablets =
          vial(1, '10', total: '100', route: AdministrationRoute.oral);
      final needles = StockedItem(aConsumableSupplyItem(id: 2, amount: 10));
      final none = StockedItem(aConsumableSupplyItem(id: 3, amount: 0));

      expect(low([tablets, needles, none]), [1, 2, 3]);
      expect(low([tablets, needles, none], const StockLimits(pieces: 9)), [3]);
      expect(low([tablets, needles, none], const StockLimits(pieces: null)),
          isEmpty);
    });
  });

  test('a full bottle that was opened is not unopened', () {
    StockedBottle full(Date? openedOn) => StockedBottle(
          MixingLiquid(
            id: 90,
            volume: _mg('30'),
            stage: VialStage.reserve,
            openedOn: openedOn,
          ),
          Rational.fromInt(30),
        );

    expect(full(null).isUnopened, isTrue);
    expect(full(_on(3, 1)).isUnopened, isFalse);
  });

  test('says what is due first, and only within the chosen days', () {
    today(() {
      final part = vial(1, '9', expiresOn: _on(4, 1), discardOn: _on(3, 8));
      final notice = stockNotices([part], const [], const StockLimits()).single;

      expect(notice.dueOn, _on(3, 8));
      expect(part.isToDiscard, isTrue);
      expect(notice.isUrgent(const StockLimits()), isTrue);
      expect(notice.isUrgent(const StockLimits(daysBefore: 6)), isFalse);
      expect(notice.isUrgent(const StockLimits(daysBefore: null)), isFalse);
    });
    today(() {
      final past = vial(1, '9', expiresOn: _on(1, 1));
      expect(
        stockNotices([past], const [], const StockLimits())
            .single
            .isUrgent(const StockLimits()),
        isTrue,
      );
    });
    expect(vial(1, '9', expiresOn: _on(3, 1), discardOn: _on(3, 8)).isToDiscard,
        isFalse);
  });

  test('limits keep what is switched off', () {
    const limits = StockLimits(vialPercent: null, daysBefore: 3);

    expect(StockLimits.parse('$limits'), limits);
    expect(StockLimits.parse(null), const StockLimits());
    expect(limits, isNot(const StockLimits()));
  });
}
