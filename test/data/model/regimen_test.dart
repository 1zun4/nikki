import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/slots_builder.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';

import '../../controllers/slots_builder_test.mocks.dart';
import '../../fixtures.dart';
import '../../schedule_table.dart';

Date _june(int day) => Date(year: 2026, month: 6, day: day);

/// @agent claude-opus-5-6
void main() {
  late MockMedicationIntakeProvider intakes;
  late MockMedicationScheduleProvider schedules;

  setUp(() {
    intakes = MockMedicationIntakeProvider();
    schedules = MockMedicationScheduleProvider();
  });

  MedicationSchedule schedule(SchedulingStrategy scheduling, {Date? start}) =>
      aMedicationSchedule(
        id: 1,
        scheduling: scheduling,
        startDate: start ?? _june(1),
        dose: Decimal.one,
      );

  ScheduleChange change(
    MedicationSchedule before,
    int day,
    RegimenStatus status, {
    Date? endDate,
  }) =>
      ScheduleChange(
        id: day,
        before: before,
        dateTime: DateTime(2026, 6, day, 12),
        status: status,
        endDate: endDate,
      );

  List<String> dosesOf(Regimen regimen, int from, int to) => [
        for (final (date, due)
            in regimen.dosesBetween(_june(from), _june(to + 1)))
          describe(date, due.time, due.dose),
      ];

  List<IntakeSlot> slotsAt(DateTime now, Regimen regimen) {
    when(schedules.schedules).thenReturn([regimen.schedule]);
    return withClock(
      Clock.fixed(now),
      () => SlotsBuilder(intakes, schedules, (_) => regimen).intakeSlots(),
    );
  }

  List<String> namesOf(List<IntakeSlot> slots) => [
        for (final slot in slots)
          '${slot.status.name} ${describe(slot.date, slot.time, slot.dose)}',
      ];

  group('a rule changed in the middle of a week', () {
    final before = schedule(BlocksSchedule(blocks: [
      on([1, 3, 5], [at(8)]),
    ]));
    final regimen = Regimen(
      before.copyWith(
        dose: mg('2'),
        scheduling: BlocksSchedule(blocks: [
          on([2, 4], [at(9)]),
        ]),
      ),
      changes: [change(before, 10, RegimenStatus.active)],
    );

    test('past days keep the rule and the amount of their day', () {
      expect(dosesOf(regimen, 1, 18), [
        '06-01 8:00 1',
        '06-03 8:00 1',
        '06-05 8:00 1',
        '06-08 8:00 1',
        '06-11 9:00 2',
        '06-16 9:00 2',
        '06-18 9:00 2',
      ]);
    });

    test('the unanswered doses of the old rule wait for an answer', () {
      expect(namesOf(slotsAt(DateTime(2026, 6, 10, 12), regimen)), [
        'upcoming 06-11 9:00 2',
        'overdue 06-05 8:00 1',
        'overdue 06-08 8:00 1',
      ]);
      expect(namesOf(slotsAt(DateTime(2026, 6, 11, 9), regimen)), [
        'today 06-11 9:00 2',
        'overdue 06-05 8:00 1',
        'overdue 06-08 8:00 1',
      ]);
    });

    test('two changes on one day keep the rule from before the first', () {
      final twice = Regimen(regimen.schedule, changes: [
        ...regimen.changes,
        ScheduleChange(
          before: before.copyWith(dose: mg('7')),
          dateTime: DateTime(2026, 6, 10, 13),
          status: RegimenStatus.active,
        ),
      ]);

      expect(dosesOf(twice, 1, 18), dosesOf(regimen, 1, 18));
    });
  });

  group('pause and resume', () {
    final plan = schedule(CycleSchedule(daysOn: 3, daysOff: 1, doses: [at(8)]));
    final paused = [change(plan, 6, RegimenStatus.paused)];
    final resumed = [...paused, change(plan, 12, RegimenStatus.active)];

    test('days of a pause have no doses, the rhythm goes on', () {
      expect(dosesOf(Regimen(plan, changes: resumed), 1, 14), [
        '06-01 8:00 1',
        '06-02 8:00 1',
        '06-03 8:00 1',
        '06-05 8:00 1',
        '06-13 8:00 1',
        '06-14 8:00 1',
      ]);
      expect(dosesOf(Regimen(plan, changes: paused), 6, 30), isEmpty);
    });

    test('a paused or ended schedule is neither on Home nor reminded of', () {
      for (final status in [RegimenStatus.paused, RegimenStatus.ended]) {
        final regimen = Regimen(plan, changes: [change(plan, 6, status)]);
        when(schedules.schedules).thenReturn([plan]);

        expect(slotsAt(DateTime(2026, 6, 6, 7), regimen), isEmpty);
        withClock(Clock.fixed(DateTime(2026, 6, 6, 7)), () {
          expect(
            NotificationPlanner(intakes, schedules, (_) => regimen)
                .planNotifications(maxScheduled: 50),
            isEmpty,
          );
        });
      }
    });

    test('what was missed before the pause does not come back', () {
      expect(
        namesOf(
            slotsAt(DateTime(2026, 6, 12, 7), Regimen(plan, changes: resumed))),
        ['upcoming 06-13 8:00 1'],
      );
    });

    test('pausing and resuming on one day changes nothing', () {
      final regimen = Regimen(plan, changes: [
        change(plan, 6, RegimenStatus.paused),
        change(plan, 6, RegimenStatus.active),
      ]);

      expect(dosesOf(regimen, 1, 20), dosesOf(Regimen(plan), 1, 20));
    });

    test('an interval of Mona is not overdue for a day of the pause', () {
      final interval = schedule(const IntervalDaysSchedule(intervalDays: 5));
      final regimen = Regimen(interval, changes: [
        change(interval, 5, RegimenStatus.paused),
        change(interval, 8, RegimenStatus.active),
      ]);

      expect(namesOf(slotsAt(DateTime(2026, 6, 8, 12), regimen)),
          ['upcoming 06-11 1']);
      expect(namesOf(slotsAt(DateTime(2026, 6, 8, 12), Regimen(interval))),
          ['upcoming 06-11 1', 'overdue 06-06 1']);
    });
  });

  group('end date', () {
    final plan = schedule(BlocksSchedule(blocks: [
      on([1, 4], [at(8)]),
    ]));
    final regimen = Regimen(
      plan,
      state: ScheduleState(scheduleId: 1, endDate: _june(8)),
    );

    test('the last day still has its dose', () {
      expect(dosesOf(regimen, 1, 30),
          ['06-01 8:00 1', '06-04 8:00 1', '06-08 8:00 1']);
    });

    test('an unanswered last dose stays for a week', () {
      expect(namesOf(slotsAt(DateTime(2026, 6, 14, 12), regimen)),
          ['overdue 06-08 8:00 1']);
      expect(slotsAt(DateTime(2026, 6, 15, 12), regimen), isEmpty);
    });

    test("also ends Mona's types", () {
      final interval = schedule(const IntervalDaysSchedule(
        intervalDays: 5,
        notificationTimes: [TimeOfDay(hour: 8, minute: 0)],
      ));
      final ending = Regimen(
        interval,
        state: ScheduleState(scheduleId: 1, endDate: _june(8)),
      );

      expect(slotsAt(DateTime(2026, 6, 1, 7), ending), hasLength(1));
      withClock(Clock.fixed(DateTime(2026, 6, 1, 7)), () {
        expect(
          NotificationPlanner(intakes, schedules, (_) => ending)
              .planNotifications(maxScheduled: 50)
              .map((plan) => plan.dateTime),
          [DateTime(2026, 6, 1, 8), DateTime(2026, 6, 6, 8)],
        );
      });
    });

    test('a later end date does not add past doses', () {
      final longer = Regimen(plan, changes: [
        change(plan, 20, RegimenStatus.active, endDate: _june(8)),
      ]);

      expect(dosesOf(longer, 5, 25),
          ['06-08 8:00 1', '06-22 8:00 1', '06-25 8:00 1']);
    });
  });

  test('an unanswered dose stays across the days off for a week', () {
    final regimen = Regimen(schedule(BlocksSchedule(blocks: [
      on([1], [at(8), at(20)]),
      on([4], [at(20)]),
    ])));

    expect(namesOf(slotsAt(DateTime(2026, 6, 3, 12), regimen)), [
      'upcoming 06-04 20:00 1',
      'overdue 06-01 8:00 1',
      'overdue 06-01 20:00 1',
    ]);
    expect(namesOf(slotsAt(DateTime(2026, 6, 4, 19, 59), regimen)), [
      'today 06-04 20:00 1',
      'overdue 06-01 8:00 1',
      'overdue 06-01 20:00 1',
    ]);
    expect(namesOf(slotsAt(DateTime(2026, 6, 8, 12), regimen)), [
      'today 06-08 8:00 1',
      'today 06-08 20:00 1',
      'overdue 06-04 20:00 1',
    ]);
  });

  test('a dose at 02:30 belongs to the day before until 04:00', () {
    final regimen = Regimen(
        schedule(CycleSchedule(daysOn: 1, daysOff: 1, doses: [at(2, 30)])));

    expect(namesOf(slotsAt(DateTime(2026, 6, 2, 3, 59), regimen)),
        ['today 06-01 2:30 1']);
    expect(namesOf(slotsAt(DateTime(2026, 6, 2, 4), regimen)),
        ['upcoming 06-03 2:30 1', 'overdue 06-01 2:30 1']);
  });

  test('realigning counts from the new day and leaves the past', () {
    final before =
        schedule(CycleSchedule(daysOn: 2, daysOff: 2, doses: [at(8)]));
    final regimen = Regimen(
      before.copyWith(startDate: _june(8)),
      changes: [change(before, 7, RegimenStatus.active)],
    );

    expect(dosesOf(regimen, 1, 13), [
      '06-01 8:00 1',
      '06-02 8:00 1',
      '06-05 8:00 1',
      '06-06 8:00 1',
      '06-08 8:00 1',
      '06-09 8:00 1',
      '06-12 8:00 1',
      '06-13 8:00 1',
    ]);
  });

  test('a reminder only schedule has no amounts', () {
    final regimen = Regimen(
      schedule(CycleSchedule(
        daysOn: 1,
        daysOff: 0,
        doses: [at(8, 0, '5')],
      )),
      state: const ScheduleState(scheduleId: 1, reminderOnly: true, draw: 'x'),
    );

    expect(dosesOf(regimen, 1, 1), ['06-01 8:00 0']);
    expect(regimen.dosesOn(_june(1)).single.draw, isNull);
    expect(regimen.doseOn(_june(1)).dose, Decimal.zero);
  });

  group('the dose for a date', () {
    final regimen = Regimen(schedule(TitrationSchedule(steps: [
      TitrationStep(
        startWeek: 1,
        dose: mg('2.5'),
        scheduling: BlocksSchedule(blocks: [
          on([1], [at(8), at(20, 0, '3')]),
        ]),
      ),
      TitrationStep(
        startWeek: 2,
        dose: mg('5'),
        scheduling: BlocksSchedule(blocks: [
          on([3], [at(8)]),
        ]),
      ),
    ])));

    test('is the one closest in time', () {
      Decimal at(int hour) =>
          regimen.doseOn(_june(1), time: TimeOfDay(hour: hour, minute: 0)).dose;

      expect([at(8), at(13), at(15), at(20)],
          [mg('2.5'), mg('2.5'), mg('3'), mg('3')]);
    });

    test('is the last one on a day without', () {
      expect(regimen.doseOn(_june(5)).dose, mg('3'));
      expect(regimen.doseOn(_june(30)).dose, mg('5'));
    });

    test('is the first one before the start', () {
      expect(
          regimen.doseOn(Date(year: 2026, month: 5, day: 20)).dose, mg('2.5'));
    });

    test('goes by the new rule on a day off after a change', () {
      final before =
          schedule(CycleSchedule(daysOn: 1, daysOff: 6, doses: [at(8)]));
      final changed = Regimen(
        before.copyWith(dose: mg('4')),
        changes: [change(before, 3, RegimenStatus.active)],
      );

      expect(changed.doseOn(_june(3)).dose, mg('4'));
    });
  });

  group('the day before something changes', () {
    List<String> announced(SchedulingStrategy scheduling) {
      final plan = schedule(scheduling);
      when(schedules.schedules).thenReturn([plan]);
      return withClock(
          Clock.fixed(DateTime(2026, 6, 1, 7)),
          () => [
                for (final it in NotificationPlanner(intakes, schedules)
                    .planNotifications(maxScheduled: 40))
                  if (it.startsPhase case final phase?)
                    '${it.dateTime.day}. ${it.dateTime.hour}:00 '
                        '${phase.kind.name} ${phase.dose ?? phase.length}',
              ].take(3).toList());
    }

    test('a cycle says so', () {
      expect(announced(CycleSchedule(daysOn: 5, daysOff: 2, doses: [at(8)])), [
        '5. 8:00 daysOff 2',
        '7. 8:00 daysOn 5',
        '12. 8:00 daysOff 2',
      ]);
    });

    test('a cycle with single days on does not', () {
      expect(announced(CycleSchedule(daysOn: 1, daysOff: 2, doses: [at(8)])),
          isEmpty);
    });

    test('a titration says so', () {
      expect(
        announced(TitrationSchedule(steps: [
          for (final (week, dose) in [(1, '1'), (2, '2'), (3, '3')])
            TitrationStep(
              startWeek: week,
              dose: mg(dose),
              scheduling: BlocksSchedule(blocks: [
                on([1], [at(9)]),
              ]),
            ),
        ])),
        ['7. 9:00 step 2', '14. 9:00 step 3'],
      );
    });

    test('a washout says so once, not also for the cycle inside', () {
      expect(
        announced(WashoutSchedule(
          weeksOn: 1,
          weeksOff: 1,
          scheduling: CycleSchedule(daysOn: 5, daysOff: 2, doses: [at(8)]),
        )),
        ['5. 8:00 daysOff 2', '7. 8:00 weeksOff 1', '14. 8:00 weeksOn 1'],
      );
    });
  });

  test('the newest line stays the newest when the clock goes back', () {
    final plan = schedule(const AsNeededSchedule());
    final paused = withClock(Clock.fixed(DateTime(2026, 6, 6, 12)),
        () => Regimen(plan).changedTo(RegimenStatus.paused));
    final resumed = withClock(Clock.fixed(DateTime(2026, 6, 5, 12)),
        () => Regimen(plan, changes: [paused]).changedTo(RegimenStatus.active));

    expect(resumed.dateTime.isAfter(paused.dateTime), isTrue);
    expect(resumed.date, paused.date);
  });

  test('a change survives the database', () {
    final before = schedule(
        CycleSchedule(daysOn: 1, daysOff: 1, doses: [at(8, 0, '0.25')]));
    final stored = ScheduleChange(
      before: before,
      dateTime: DateTime(2026, 6, 6, 2),
      status: RegimenStatus.paused,
      endDate: _june(30),
      draw: '50 units',
      reminderOnly: true,
      reason: 'holiday',
      symptoms: 'tired',
    );

    final read = ScheduleChange.fromMap(stored.toMap());

    expect(read.toMap(), stored.toMap());
    expect(read.date, _june(5));
    expect(read.scheduling, before.scheduling);
    expect(read.oldRule, stored.oldRule);
  });
}
