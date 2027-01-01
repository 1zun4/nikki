import 'dart:math';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/vial.dart';

import '../fixtures.dart';
import '../vials.dart';

const _nine = TimeOfDay(hour: 9, minute: 0);
const _nineteen = TimeOfDay(hour: 19, minute: 0);

/// @agent claude-opus-5-6
typedef _Plan = ({Regimen regimen, int Function(int day) micrograms});

Decimal _mg(int micrograms) =>
    (Decimal.fromInt(micrograms) / Decimal.fromInt(1000)).toDecimal();

/// @agent claude-opus-5-6
void main() {
  final now = DateTime(2026, 3, 20, 8);
  final today = Date(year: 2026, month: 3, day: 20);
  Date on(int day) => today.add(Duration(days: day));

  _Plan plan(Random random) {
    final start = -random.nextInt(60);
    final dose = (1 + random.nextInt(8)) * 250;
    final daily = DailySchedule(intakeTimes: const [_nine]);
    final (SchedulingStrategy scheduling, int Function(int age) amount) =
        switch (random.nextInt(6)) {
      0 => (daily, (_) => dose),
      1 => (
          DailySchedule(intakeTimes: const [_nine, _nineteen]),
          (_) => 2 * dose
        ),
      2 => () {
          final gap = 2 + random.nextInt(9);
          return (
            IntervalDaysSchedule(
                intervalDays: gap, notificationTimes: const [_nine]),
            (int age) => age % gap == 0 ? dose : 0
          );
        }(),
      3 => () {
          final days = {1 + random.nextInt(7), 1 + random.nextInt(7)}.toList()
            ..sort();
          return (
            WeeklySchedule(daysOfWeek: days, notificationTimes: const [_nine]),
            (int age) =>
                days.contains(DateTime.utc(2026, 3, 20 + start + age).weekday)
                    ? dose
                    : 0
          );
        }(),
      4 => () {
          final daysOn = 1 + random.nextInt(9);
          final daysOff = 1 + random.nextInt(9);
          return (
            CycleSchedule(
                daysOn: daysOn,
                daysOff: daysOff,
                doses: const [TimedDose(time: _nine)]),
            (int age) => age % (daysOn + daysOff) < daysOn ? dose : 0
          );
        }(),
      _ => () {
          final second = 2 + random.nextInt(8);
          return (
            TitrationSchedule(steps: [
              TitrationStep(startWeek: 1, dose: _mg(dose), scheduling: daily),
              TitrationStep(
                  startWeek: second, dose: _mg(3 * dose), scheduling: daily),
            ]),
            (int age) => age < (second - 1) * 7 ? dose : 3 * dose
          );
        }(),
    };
    final schedule = aMedicationSchedule(
      administrationRoute: AdministrationRoute.injection,
      scheduling: scheduling,
      startDate: on(start),
      dose: _mg(dose),
    );
    final end = random.nextInt(3) == 0 ? random.nextInt(40) : null;
    final isPaused = random.nextInt(8) == 0;
    final isSkipped = random.nextInt(3) == 0 && amount(-start) > 0;
    final skipped = [
      for (final time in switch (scheduling) {
        DailySchedule(:final intakeTimes) => intakeTimes,
        CycleSchedule() || TitrationSchedule() => const [_nine],
        _ => const [null],
      })
        if (isSkipped)
          SkippedDose(scheduleId: schedule.id, date: today, time: time),
    ];
    return (
      regimen: Regimen(
        schedule,
        state: ScheduleState(
            scheduleId: schedule.id, endDate: end == null ? null : on(end)),
        changes: [
          if (isPaused)
            ScheduleChange(
              before: schedule,
              endDate: end == null ? null : on(end),
              dateTime: DateTime(2026, 3, 20, 7),
              status: RegimenStatus.paused,
            ),
        ],
        skippedDoses: skipped,
      ),
      micrograms: (day) =>
          isPaused || end != null && day > end || isSkipped && day == 0
              ? 0
              : amount(day - start),
    );
  }

  Date? expected(int left, Iterable<_Plan> plans) {
    var rest = left;
    for (var day = 0; day < 365; day++) {
      for (final plan in plans) {
        rest -= plan.micrograms(day);
      }
      if (rest < 0) return on(day);
    }
    return null;
  }

  Date? runOut(List<Stocked> stock, Iterable<_Plan> plans) => stockNotices(
        stock,
        [for (final plan in plans) DoseHistory(plan.regimen, const [])],
        const StockLimits(),
      ).map((it) => it.runsOutOn).nonNulls.firstOrNull;

  test('random plans run out when counting by hand says so', () {
    withClock(Clock.fixed(now), () {
      var found = 0;
      for (var seed = 0; seed < 600; seed++) {
        final random = Random(seed);
        final plans = [
          for (var i = random.nextInt(4); i >= 0; i--) plan(random)
        ];
        final stages = [
          for (var i = random.nextInt(4); i >= 0; i--)
            VialStage.values[random.nextInt(VialStage.values.length)],
        ];
        var left = 0;
        final stock = <Stocked>[];
        for (final (index, stage) in stages.indexed) {
          final amount = (1 + random.nextInt(80)) * 250;
          if (stage == VialStage.powder ||
              stage == VialStage.inUse ||
              stage == VialStage.reserve) {
            left += amount;
          }
          stock.add(stage == VialStage.powder
              ? StockedPowder(Vial(
                  id: index,
                  stage: stage,
                  molecule: KnownMolecules.estradiol,
                  administrationRoute: AdministrationRoute.injection,
                  amount: _mg(amount),
                ))
              : StockedItem(
                  aMedicationSupplyItem(
                    id: index,
                    totalDose: _mg(amount * 2),
                    usedDose: _mg(amount),
                    administrationRoute: AdministrationRoute.injection,
                  ),
                  stage: stage,
                ));
        }
        final day = left == 0 ? null : expected(left, plans);
        if (day != null) found++;
        expect(runOut(stock, plans), day, reason: 'seed $seed');
      }
      expect(found, greaterThan(300));
    });
  });

  test('random plans leave the doses that counting by hand leaves', () {
    withClock(Clock.fixed(now), () {
      var mixed = 0;
      for (var seed = 0; seed < 400; seed++) {
        final random = Random(seed);
        final plans = [
          for (var i = random.nextInt(3); i >= 0; i--) plan(random)
        ];
        final amounts = [
          for (var i = random.nextInt(3); i >= 0; i--)
            (1 + random.nextInt(80)) * 250,
        ];
        final stock = [
          for (final (id, amount) in amounts.indexed)
            StockedItem(
              aMedicationSupplyItem(
                id: id,
                totalDose: _mg(amount),
                usedDose: Decimal.zero,
                administrationRoute: AdministrationRoute.injection,
              ),
              stage: id == 0 ? VialStage.inUse : VialStage.reserve,
            ),
        ];
        final due = [
          for (var day = 0; day < 392; day++)
            for (final dose in [
              for (final plan in plans)
                if (plan.regimen.schedule.scheduling
                    case DailySchedule(:final intakeTimes)
                    when intakeTimes.length == 2) ...[
                  (0, plan.micrograms(day) ~/ 2),
                  (2, plan.micrograms(day) ~/ 2),
                ] else
                  (
                    switch (plan.regimen.schedule.scheduling) {
                      IntervalDaysSchedule() || WeeklySchedule() => 1,
                      _ => 0,
                    },
                    plan.micrograms(day),
                  ),
            ].where((it) => it.$2 > 0).sortedBy<num>((it) => it.$1))
              dose.$2,
        ];
        final expected = <int, int>{};
        if (due.toSet().length == 1) {
          for (final (id, amount) in amounts.indexed) {
            expected[id] = amount ~/ due.first;
          }
        } else if (due.isNotEmpty) {
          var next = 0;
          for (final (id, amount) in amounts.indexed) {
            var left = amount;
            var count = 0;
            while (next < due.length && left >= due[next]) {
              left -= due[next++];
              count++;
            }
            if (next == due.length) break;
            expected[id] = count;
          }
          mixed++;
        }

        expect(
          {
            for (final notice in stockNotices(
              stock,
              [for (final plan in plans) DoseHistory(plan.regimen, const [])],
              const StockLimits(),
            ))
              if (notice.dosesLeft case final count?) notice.part.id: count,
          },
          expected,
          reason: 'seed $seed',
        );
      }
      expect(mixed, greaterThan(150));
    });
  });

  test('random doses, waste and liquid leave what counting by hand leaves',
      () async {
    for (var seed = 0; seed < 25; seed++) {
      final random = Random(seed);
      final diary = await VialDiary.open(await VialDiary.fastDatabase());
      final contents = <int, (double, double)>{};
      for (var id = 1; id <= 3; id++) {
        await diary.addMonaVial(id, total: '40', strength: '10');
        contents[id] = (40, 4);
      }
      for (var day = 0; day < 8; day++) {
        final main = 1 + random.nextInt(3);
        final (mg, mL) = contents[main]!;
        if (random.nextInt(4) == 0) {
          expect(await diary.addLiquid(diary.liquid(main, day, '0.5')), isNull);
          contents[main] = (mg, mL + 0.5);
          continue;
        }
        final wasted = random.nextBool() ? 0.05 : 0.0;
        final deadSpace = random.nextBool() ? 0.02 : 0.0;
        final other = random.nextBool() ? main % 3 + 1 : null;
        await diary.take(
          main,
          day,
          other == null ? '1.5' : '2.5',
          wasted: wasted == 0 ? null : '$wasted',
          deadSpace: deadSpace == 0 ? null : '20',
          otherVials: {if (other != null) other: Decimal.one},
        );
        final strength = mg / mL;
        final drawn = 1.5 + (wasted + deadSpace) * strength;
        contents[main] = (mg - drawn, mL - drawn / strength);
        if (other != null) {
          final (otherMg, otherMl) = contents[other]!;
          contents[other] = (otherMg - 1, otherMl - otherMl / otherMg);
        }
      }
      for (final MapEntry(key: id, value: (mg, _)) in contents.entries) {
        final part = diary.supplies.stock.firstWhere((it) => it.id == id);
        expect(part.amount.toDouble(), closeTo(mg, 1e-6), reason: 'seed $seed');
      }
    }
  });
}
