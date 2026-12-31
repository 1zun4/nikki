import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/scheduling_strategy.dart';

/// @agent claude-opus-5-6
typedef ScheduleCase = ({
  String name,
  SchedulingStrategy scheduling,
  Date startDate,
  Date today,
  List<String> doses,
});

/// @agent claude-opus-5-6
Decimal mg(String value) => Decimal.parse(value);

/// @agent claude-opus-5-6
TimedDose at(int hour, [int minute = 0, String? dose]) => TimedDose(
      time: TimeOfDay(hour: hour, minute: minute),
      dose: dose == null ? null : mg(dose),
    );

/// @agent claude-opus-5-6
WeekdayBlock on(List<int> daysOfWeek, List<TimedDose> doses) =>
    WeekdayBlock(daysOfWeek: daysOfWeek, doses: doses);

/// @agent claude-opus-5-6
String describe(Date date, TimeOfDay? time, Decimal dose) =>
    '${'${date.month}'.padLeft(2, '0')}-${'${date.day}'.padLeft(2, '0')} '
    '${time == null ? '' : '${time.hour}:${'${time.minute}'.padLeft(2, '0')} '}'
    '$dose';

List<String> _days(String dates, String doses) => [
      for (final date in dates.split(' '))
        for (final dose in doses.split(', ')) '$date $dose',
    ];

const scheduleDose = '1';

/// @agent claude-opus-5-6
final List<ScheduleCase> scheduleTable = [
  (
    name: 'daily around the turn of the year',
    scheduling: const DailySchedule(intakeTimes: [
      TimeOfDay(hour: 8, minute: 0),
      TimeOfDay(hour: 1, minute: 30),
    ]),
    startDate: Date(year: 2026, month: 12, day: 29),
    today: Date(year: 2026, month: 12, day: 31),
    doses: [
      ..._days('12-29 12-30 12-31', '8:00 1, 1:30 1'),
      for (var day = 1; day <= 30; day++)
        ..._days('01-${'$day'.padLeft(2, '0')}', '8:00 1, 1:30 1'),
    ],
  ),
  (
    name: 'cycle of 3 days on and 1 off, turn of the year, before 04:00',
    scheduling: CycleSchedule(
      daysOn: 3,
      daysOff: 1,
      doses: [at(1, 30, '0.5'), at(23, 30)],
    ),
    startDate: Date(year: 2026, month: 12, day: 20),
    today: Date(year: 2026, month: 12, day: 31),
    doses: _days(
      '12-20 12-21 12-22 12-24 12-25 12-26 12-28 12-29 12-30 '
          '01-01 01-02 01-03 01-05 01-06 01-07 01-09 01-10 01-11 '
          '01-13 01-14 01-15 01-17 01-18 01-19 01-21 01-22 01-23 '
          '01-25 01-26 01-27 01-29 01-30',
      '23:30 1, 1:30 0.5',
    ),
  ),
  (
    name: 'cycle of 5 days on and 2 off over the clock change in spring',
    scheduling: CycleSchedule(daysOn: 5, daysOff: 2, doses: [at(2, 30)]),
    startDate: Date(year: 2026, month: 3, day: 4),
    today: Date(year: 2026, month: 3, day: 28),
    doses: _days(
      '03-04 03-05 03-06 03-07 03-08 03-11 03-12 03-13 03-14 03-15 '
          '03-18 03-19 03-20 03-21 03-22 03-25 03-26 03-27 03-28 03-29 '
          '04-01 04-02 04-03 04-04 04-05 04-08 04-09 04-10 04-11 04-12 '
          '04-15 04-16 04-17 04-18 04-19 04-22 04-23 04-24 04-25 04-26',
      '2:30 1',
    ),
  ),
  (
    name: 'blocks with two doses on Monday over the clock change in autumn',
    scheduling: BlocksSchedule(blocks: [
      on([1, 4], [at(8, 0, '30')]),
      on([1, 3], [at(20, 0, '20')]),
      on([7], [at(3, 0)]),
    ]),
    startDate: Date(year: 2026, month: 10, day: 7),
    today: Date(year: 2026, month: 10, day: 25),
    doses: [
      '10-07 20:00 20', '10-08 8:00 30', '10-11 3:00 1', //
      '10-12 8:00 30', '10-12 20:00 20', '10-14 20:00 20', '10-15 8:00 30',
      '10-18 3:00 1',
      '10-19 8:00 30', '10-19 20:00 20', '10-21 20:00 20', '10-22 8:00 30',
      '10-25 3:00 1',
      '10-26 8:00 30', '10-26 20:00 20', '10-28 20:00 20', '10-29 8:00 30',
      '11-01 3:00 1',
      '11-02 8:00 30', '11-02 20:00 20', '11-04 20:00 20', '11-05 8:00 30',
      '11-08 3:00 1',
      '11-09 8:00 30', '11-09 20:00 20', '11-11 20:00 20', '11-12 8:00 30',
      '11-15 3:00 1',
      '11-16 8:00 30', '11-16 20:00 20', '11-18 20:00 20', '11-19 8:00 30',
      '11-22 3:00 1',
      '11-23 8:00 30', '11-23 20:00 20',
    ],
  ),
  (
    name: 'titration whose second step adds a weekday',
    scheduling: TitrationSchedule(steps: [
      TitrationStep(
        startWeek: 1,
        dose: mg('2.5'),
        scheduling: BlocksSchedule(blocks: [
          on([1], [at(8)])
        ]),
      ),
      TitrationStep(
        startWeek: 3,
        dose: mg('5'),
        scheduling: BlocksSchedule(blocks: [
          on([1, 4], [at(9)])
        ]),
      ),
      TitrationStep(
        startWeek: 6,
        dose: mg('7.5'),
        scheduling: CycleSchedule(daysOn: 1, daysOff: 2, doses: [at(9)]),
      ),
    ]),
    startDate: Date(year: 2026, month: 6, day: 1),
    today: Date(year: 2026, month: 6, day: 15),
    doses: [
      ..._days('06-01 06-08', '8:00 2.5'),
      ..._days('06-15 06-18 06-22 06-25 06-29 07-02', '9:00 5'),
      ..._days('07-07 07-10 07-13', '9:00 7.5'),
    ],
  ),
  (
    name: 'washout around a cycle',
    scheduling: WashoutSchedule(
      weeksOn: 2,
      weeksOff: 1,
      scheduling: CycleSchedule(daysOn: 3, daysOff: 1, doses: [at(22)]),
    ),
    startDate: Date(year: 2026, month: 6, day: 1),
    today: Date(year: 2026, month: 6, day: 20),
    doses: _days(
      '06-01 06-02 06-03 06-05 06-06 06-07 06-09 06-10 06-11 06-13 06-14 '
          '06-22 06-23 06-25 06-26 06-27 06-29 06-30 07-01 07-03 07-04 07-05 '
          '07-13 07-15 07-16 07-17 07-19 07-20',
      '22:00 1',
    ),
  ),
  (
    name: 'washout around a titration keeps counting the weeks',
    scheduling: WashoutSchedule(
      weeksOn: 3,
      weeksOff: 2,
      scheduling: TitrationSchedule(steps: [
        for (final (week, dose) in [(1, '1'), (4, '2'), (6, '3')])
          TitrationStep(
            startWeek: week,
            dose: mg(dose),
            scheduling: BlocksSchedule(blocks: [
              on([5], [at(8)])
            ]),
          ),
      ]),
    ),
    startDate: Date(year: 2026, month: 6, day: 1),
    today: Date(year: 2026, month: 6, day: 20),
    doses: [
      ..._days('06-05 06-12 06-19', '8:00 1'),
      ..._days('07-10 07-17', '8:00 3'),
    ],
  ),
];
