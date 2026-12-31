import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/slots_builder.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/scheduling_strategy.dart';

import '../../controllers/slots_builder_test.mocks.dart';
import '../../fixtures.dart';
import '../../schedule_table.dart';
import '../../util/test_clock.dart';

const _day = Duration(days: 1);

/// @agent claude-opus-5-6
void main() {
  List<Date> window(ScheduleCase it) => [
        for (var i = -30; i <= 30; i++) it.today.add(Duration(days: i)),
      ];

  for (final it in scheduleTable) {
    group(it.name, () {
      final schedule = aMedicationSchedule(
        id: 1,
        scheduling: it.scheduling,
        startDate: it.startDate,
        dose: Decimal.parse(scheduleDose),
      );
      late MockMedicationIntakeProvider intakes;
      late MockMedicationScheduleProvider schedules;

      setUp(() {
        intakes = MockMedicationIntakeProvider();
        schedules = MockMedicationScheduleProvider();
        when(schedules.schedules).thenReturn([schedule]);
      });

      test('says which doses are due on a date', () {
        expect([
          for (final date in window(it))
            for (final due in it.scheduling.dosesOn(
              date,
              startDate: it.startDate,
              dose: Decimal.parse(scheduleDose),
            ))
              describe(date, due.time, due.dose),
        ], it.doses);
      });

      test('Home shows the same doses', () {
        expect([
          for (final date in window(it))
            ...withFixedClock(
              at: date.toDateTimeAt(const TimeOfDay(hour: 4, minute: 0)),
              () => [
                for (final slot in SlotsBuilder(intakes, schedules)
                    .intakeSlots()
                    .where((slot) => slot.status == ScheduleStatus.today))
                  describe(slot.date, slot.time, slot.dose),
              ],
            ),
        ], it.doses);
      });

      test('reminders come for the same doses', () {
        final from = window(it).first;
        final plans = withFixedClock(
          at: from.toDateTimeAt(const TimeOfDay(hour: 4, minute: 0)),
          () => NotificationPlanner(intakes, schedules)
              .planNotifications(maxScheduled: 400)
              .where((plan) =>
                  plan.startsPhase == null &&
                  !plan.scheduledDate!.isAfter(window(it).last))
              .toList(),
        );

        expect([
          for (final plan in plans)
            describe(plan.scheduledDate!, plan.scheduledTime, plan.dose!),
        ], it.doses);
        for (final plan in plans) {
          expect(
            plan.dateTime,
            plan.scheduledDate!.toDateTimeAt(plan.scheduledTime!),
          );
        }
      });

      test('survives JSON', () {
        expect(
          SchedulingStrategyMapper.fromMap(
              jsonDecode(jsonEncode(it.scheduling.toMap()))),
          it.scheduling,
        );
      });
    });
  }

  test('a plan has the shape that is stored', () {
    expect(
      jsonEncode(WashoutSchedule(
        weeksOn: 8,
        weeksOff: 4,
        scheduling: TitrationSchedule(steps: [
          TitrationStep(
            startWeek: 1,
            dose: mg('2.5'),
            draw: '10 units',
            scheduling: CycleSchedule(
              daysOn: 5,
              daysOff: 2,
              doses: [at(8, 0, '0.25'), at(20)],
            ),
          ),
          TitrationStep(
            startWeek: 5,
            dose: mg('5'),
            scheduling: BlocksSchedule(blocks: [
              on([1, 4], [at(8)]),
            ]),
          ),
        ]),
      ).toMap()),
      '{"weeksOn":8,"weeksOff":4,"scheduling":{"steps":['
      '{"startWeek":1,"dose":"2.5","draw":"10 units","scheduling":'
      '{"daysOn":5,"daysOff":2,"doses":[{"time":"8:0","dose":"0.25"},'
      '{"time":"20:0"}],"notify":true,"type":"cycle"}},'
      '{"startWeek":5,"dose":"5","scheduling":{"blocks":['
      '{"daysOfWeek":[1,4],"doses":[{"time":"8:0"}]}],"notify":true,'
      '"type":"blocks"}}],"type":"titration"},"type":"washout"}',
    );
  });

  test("Mona's types answer the same question", () {
    final start = Date(year: 2026, month: 1, day: 31);
    List<String> dates(SchedulingStrategy scheduling) => [
          for (var i = -5; i < 100; i++)
            if (start.add(_day * i) case final date
                when scheduling
                    .dosesOn(date, startDate: start, dose: Decimal.one)
                    .isNotEmpty)
              '${date.month}-${date.day}',
        ];

    expect(dates(const IntervalDaysSchedule(intervalDays: 30)),
        ['1-31', '3-2', '4-1', '5-1']);
    expect(dates(const WeeklySchedule(daysOfWeek: [6])).take(3),
        ['1-31', '2-7', '2-14']);
    expect(dates(const MonthlySchedule(dayOfMonth: 28, intervalMonths: 2)),
        ['2-28', '4-28']);
    expect(dates(const AsNeededSchedule()), isEmpty);
    expect(dates(const DynamicIntervalSchedule(intervalDays: 1)), isEmpty);
  });

  test('a draw belongs to its amount', () {
    List<String?> draws(SchedulingStrategy scheduling) => [
          for (final due in scheduling.dosesOn(
            Date(year: 2026, month: 6, day: 1),
            startDate: Date(year: 2026, month: 6, day: 1),
            dose: Decimal.one,
            draw: '10 units',
          ))
            due.draw,
        ];

    expect(
      draws(CycleSchedule(daysOn: 1, daysOff: 0, doses: [
        at(8),
        at(9, 0, '2'),
        TimedDose(
          time: const TimeOfDay(hour: 10, minute: 0),
          dose: mg('3'),
          draw: '30 units',
        ),
      ])),
      ['10 units', null, '30 units'],
    );
    expect(
      draws(TitrationSchedule(steps: [
        TitrationStep(
          startWeek: 1,
          dose: mg('2'),
          scheduling:
              const DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)]),
        ),
      ])),
      [null],
    );
  });

  test('blocks clash only on the same day and time', () {
    expect(
      BlocksSchedule(blocks: [
        on([1, 2], [at(8)]),
        on([2, 3], [at(8)]),
      ]).hasClash,
      isTrue,
    );
    expect(
      BlocksSchedule(blocks: [
        on([1, 2], [at(8)]),
        on([2, 3], [at(9)]),
      ]).hasClash,
      isFalse,
    );
  });
}
