import 'dart:math';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:timezone/data/latest.dart';

import '../../fixtures.dart';
import '../../schedule_table.dart';

const _eight = TimeOfDay(hour: 8, minute: 0);
const _nine = TimeOfDay(hour: 9, minute: 0);
const _evening = TimeOfDay(hour: 20, minute: 0);
const _late = TimeOfDay(hour: 1, minute: 30);

Date _date(int month, int day) => Date(year: 2026, month: month, day: day);

Date _june(int day) => _date(6, day);

String _day(Date date) =>
    '${'${date.month}'.padLeft(2, '0')}-${'${date.day}'.padLeft(2, '0')}';

String _text(DoseRecord it) => [
      _day(it.date),
      if (it.due.time case final time?)
        '${time.hour}:${'${time.minute}'.padLeft(2, '0')}',
      if (it.isExtra) 'extra',
      if (it.isExtra && it.counts) 'counted',
      it.state.name,
    ].join(' ');

MedicationSchedule _schedule(
  SchedulingStrategy scheduling, {
  Date? start,
  int id = 1,
}) =>
    aMedicationSchedule(
      id: id,
      scheduling: scheduling,
      startDate: start ?? _june(1),
      dose: Decimal.one,
    );

ScheduleChange _change(
  MedicationSchedule before,
  DateTime dateTime,
  RegimenStatus status,
) =>
    ScheduleChange(before: before, dateTime: dateTime, status: status);

MedicationIntake _taken(
  DateTime dateTime, {
  Date? date,
  TimeOfDay? time,
  int? id,
}) =>
    aMedicationIntake(
      id: id,
      scheduleId: 1,
      time: time,
      scheduledDate: date,
      takenDateTime: dateTime.toUtc(),
    ).copyWith(takenTimeZone: 'Europe/Paris');

SkippedDose _skipped(
  Date date, {
  TimeOfDay? time,
  DoseState state = DoseState.skipped,
}) =>
    SkippedDose(scheduleId: 1, date: date, time: time, state: state);

/// @agent claude-opus-5-6
void main() {
  setUpAll(initializeTimeZones);

  List<String> happened(
    DateTime now,
    Regimen regimen,
    List<MedicationIntake> intakes, {
    required Date from,
    required Date to,
  }) =>
      withClock(
        Clock.fixed(now),
        () => [
          for (final it in DoseHistory(regimen, intakes).between(from, to))
            _text(it),
        ],
      );

  group('worked out by hand', () {
    test('two doses a day, one after midnight, open for seven days', () {
      final regimen = Regimen(
        _schedule(const DailySchedule(intakeTimes: [_eight, _late])),
        skippedDoses: [_skipped(_june(3), time: _late)],
      );

      expect(
        happened(
          DateTime(2026, 6, 10, 12),
          regimen,
          [
            _taken(DateTime(2026, 6, 2, 8, 5), date: _june(2), time: _eight),
            _taken(DateTime(2026, 6, 3, 1, 45), date: _june(2), time: _late),
          ],
          from: _june(2),
          to: _june(11),
        ),
        [
          '06-02 8:00 taken', '06-02 1:30 taken', //
          '06-03 8:00 missed', '06-03 1:30 skipped',
          for (final day in ['04', '05', '06', '07', '08', '09', '10']) ...[
            '06-$day 8:00 open',
            '06-$day 1:30 open',
          ],
          '06-11 8:00 planned', '06-11 1:30 planned',
        ],
      );
    });

    test('at 3 in the morning it is still yesterday', () {
      expect(
        happened(
          DateTime(2026, 6, 11, 3),
          Regimen(_schedule(const DailySchedule(intakeTimes: [_late]))),
          [],
          from: _june(10),
          to: _june(11),
        ),
        ['06-10 1:30 open', '06-11 1:30 planned'],
      );
    });

    test('a weekly dose taken late, one taken early, one twice', () {
      expect(
        happened(
          DateTime(2026, 6, 24, 12),
          Regimen(_schedule(const WeeklySchedule(daysOfWeek: [1]))),
          [
            _taken(DateTime(2026, 6, 3, 9)),
            _taken(DateTime(2026, 6, 7, 9), date: _june(8)),
            _taken(DateTime(2026, 6, 16, 9), date: _june(15)),
            _taken(DateTime(2026, 6, 16, 10), date: _june(15)),
          ],
          from: _june(1),
          to: _june(29),
        ),
        [
          '06-01 taken', '06-08 taken', '06-15 taken', //
          '06-15 10:00 extra taken', '06-22 open', '06-29 planned',
        ]..sort(),
      );
    });

    test('a monthly dose stays open until the next one is due', () {
      final regimen = Regimen(_schedule(const MonthlySchedule(dayOfMonth: 2)));
      List<String> on(Date today) => happened(
            today.toDateTime(),
            regimen,
            [],
            from: _june(1),
            to: _june(30),
          );

      expect(on(_date(7, 1)), ['06-02 open']);
      expect(on(_date(7, 2)), ['06-02 missed']);
    });

    test('a pause has no doses, an open one before it is missed', () {
      final schedule = _schedule(const DailySchedule(intakeTimes: [_eight]));
      final regimen = Regimen(schedule, changes: [
        _change(schedule, DateTime(2026, 6, 4, 12), RegimenStatus.paused),
        _change(schedule, DateTime(2026, 6, 7, 12), RegimenStatus.active),
      ]);

      expect(
        happened(
          DateTime(2026, 6, 8, 12),
          regimen,
          [
            _taken(DateTime(2026, 6, 2, 8), date: _june(2), time: _eight),
            _taken(DateTime(2026, 6, 4, 8), date: _june(4), time: _eight),
          ],
          from: _june(1),
          to: _june(9),
        ),
        [
          '06-01 8:00 missed', '06-02 8:00 taken', '06-03 8:00 missed', //
          '06-04 8:00 taken', '06-07 8:00 open', '06-08 8:00 open',
          '06-09 8:00 planned',
        ],
      );
    });

    test('a washout misses nothing', () {
      expect(
        happened(
          DateTime(2026, 6, 24, 12),
          Regimen(_schedule(WashoutSchedule(
            weeksOn: 1,
            weeksOff: 1,
            scheduling: CycleSchedule(daysOn: 1, daysOff: 2, doses: [at(8)]),
          ))),
          [],
          from: _june(1),
          to: _date(7, 1),
        ),
        [
          '06-01 8:00 missed', '06-04 8:00 missed', '06-07 8:00 missed', //
          '06-16 8:00 missed', '06-19 8:00 open',
          '07-01 8:00 planned',
        ],
      );
    });

    test('a changed rule judges only the days after it', () {
      final before = _schedule(const DailySchedule(intakeTimes: [_eight]));
      final regimen = Regimen(
        _schedule(const DailySchedule(intakeTimes: [_nine, _evening])),
        changes: [
          _change(before, DateTime(2026, 6, 3, 12), RegimenStatus.active),
        ],
      );

      expect(
        happened(
          DateTime(2026, 6, 3, 13),
          regimen,
          [_taken(DateTime(2026, 6, 3, 8), date: _june(3), time: _eight)],
          from: _june(2),
          to: _june(3),
        ),
        ['06-02 8:00 open', '06-03 9:00 taken', '06-03 20:00 open'],
      );
    });

    test('an interval counts from the last dose, taken or skipped', () {
      const scheduling = DynamicIntervalSchedule(intervalDays: 5);
      List<String> on(int day, {List<SkippedDose> skipped = const []}) =>
          happened(
            DateTime(2026, 6, day, 12),
            Regimen(_schedule(scheduling), skippedDoses: skipped),
            [_taken(DateTime(2026, 6, 2, 9))],
            from: _june(1),
            to: _june(20),
          );

      expect(on(20), ['06-02 taken', '06-07 open']);
      expect(on(8),
          ['06-02 taken', '06-07 open', '06-13 planned', '06-18 planned']);
      expect(
        on(8, skipped: [_skipped(_june(7))]),
        ['06-02 taken', '06-07 skipped', '06-12 planned', '06-17 planned'],
      );
    });

    test('doses before Nikki knew the schedule are not missed', () {
      final id = DateTime(2026, 6, 5, 10).millisecondsSinceEpoch;
      expect(
        happened(
          DateTime(2026, 6, 6, 12),
          Regimen(_schedule(
            const DailySchedule(intakeTimes: [_eight]),
            id: id,
          )),
          [_taken(DateTime(2026, 6, 3, 8), date: _june(3), time: _eight)],
          from: _june(1),
          to: _june(6),
        ),
        ['06-03 8:00 taken', '06-05 8:00 open', '06-06 8:00 open'],
      );
    });

    test('extra doses count only when somebody says so', () {
      final regimen = Regimen(
        _schedule(const DailySchedule(intakeTimes: [_eight])),
        extraDoses: const {11: false, 12: true},
      );
      final intakes = [
        _taken(DateTime(2026, 6, 2, 8), date: _june(2), time: _eight),
        _taken(DateTime(2026, 6, 1, 14), id: 11),
        _taken(DateTime(2026, 6, 2, 14), id: 12),
      ];

      expect(
        happened(DateTime(2026, 6, 9, 12), regimen, intakes,
            from: _june(1), to: _june(2)),
        [
          '06-01 8:00 missed', '06-01 14:00 extra taken', //
          '06-02 8:00 taken', '06-02 14:00 extra counted taken',
        ],
      );
      final adherence = withClock(
        Clock.fixed(DateTime(2026, 6, 9, 12)),
        () => Adherence.of(
          DoseHistory(regimen, intakes).between(_june(1), _june(2)),
        ),
      );
      expect(
        [adherence.taken, adherence.missed, adherence.percent],
        [2, 1, 66],
      );
    });

    test('a dose without a slot fills one of its day once the day is over', () {
      final regimen = Regimen(
        _schedule(const DailySchedule(intakeTimes: [_eight, _evening])),
      );
      final intakes = [_taken(DateTime(2026, 6, 2, 19))];
      List<String> on(int day) => happened(
            DateTime(2026, 6, day, 21),
            regimen,
            intakes,
            from: _june(2),
            to: _june(2),
          );

      expect(on(2),
          ['06-02 8:00 open', '06-02 19:00 extra taken', '06-02 20:00 open']);
      expect(on(3), ['06-02 8:00 open', '06-02 20:00 taken']);
    });

    test('a missed dose taken later is taken', () {
      final regimen = Regimen(
        _schedule(const DailySchedule(intakeTimes: [_eight])),
        skippedDoses: [
          _skipped(_june(1), time: _eight, state: DoseState.missed),
        ],
      );
      List<String> after(List<MedicationIntake> intakes) => happened(
            DateTime(2026, 6, 9, 12),
            regimen,
            intakes,
            from: _june(1),
            to: _june(1),
          );

      expect(after([]), ['06-01 8:00 missed']);
      expect(
        after([
          _taken(DateTime(2026, 6, 9, 12), date: _june(1), time: _eight),
        ]),
        ['06-01 8:00 taken'],
      );
    });

    test('doses in the night of both clock changes', () {
      for (final (date, now) in [
        (_date(3, 28), DateTime(2026, 3, 30, 12)),
        (_date(10, 24), DateTime(2026, 10, 26, 12)),
      ]) {
        const time = TimeOfDay(hour: 2, minute: 30);
        final next = date.add(const Duration(days: 1));
        expect(
          happened(
            now,
            Regimen(_schedule(
              const DailySchedule(intakeTimes: [time]),
              start: date,
            )),
            [_taken(date.toDateTimeAt(time), date: date, time: time)],
            from: date,
            to: next,
          ),
          ['${_day(date)} 2:30 taken', '${_day(next)} 2:30 open'],
        );
      }
    });

    test('an as-needed schedule has no adherence', () {
      final records = withClock(
        Clock.fixed(DateTime(2026, 6, 3, 12)),
        () => DoseHistory(
          Regimen(_schedule(const AsNeededSchedule()),
              extraDoses: const {5: true}),
          [_taken(DateTime(2026, 6, 2, 9), id: 5)],
        ).between(_june(1), _june(3)),
      );

      expect(records.map(_text), ['06-02 9:00 taken']);
      expect(Adherence.of(records).percent, null);
    });

    test('the same doses fill the schedule table', () {
      for (final it in scheduleTable) {
        withClock(Clock.fixed(it.today.toDateTime()), () {
          final history = DoseHistory(
            Regimen(_schedule(it.scheduling, start: it.startDate)),
            [],
          );
          final last = it.today.add(const Duration(days: 30));
          expect(
            [
              for (final record in history.between(it.startDate, last))
                describe(record.date, record.due.time, record.due.dose),
            ]..sort(),
            [...it.doses]..sort(),
            reason: it.name,
          );
        });
      }
    });
  });

  group('the dose a new entry belongs to', () {
    DoseRecord? doseFor(
      SchedulingStrategy scheduling,
      DateTime taken, [
      List<MedicationIntake> intakes = const [],
    ]) =>
        withClock(
          Clock.fixed(DateTime(2026, 6, 24, 12)),
          () => DoseHistory(Regimen(_schedule(scheduling)), intakes)
              .doseFor(taken),
        );
    const daily = DailySchedule(intakeTimes: [_eight, _evening]);
    const weekly = WeeklySchedule(daysOfWeek: [1]);

    test('is the nearest one of the day that is not taken', () {
      expect(doseFor(daily, DateTime(2026, 6, 24, 9))!.due.time, _eight);
      expect(
        doseFor(daily, DateTime(2026, 6, 24, 9), [
          _taken(DateTime(2026, 6, 24, 8), date: _june(24), time: _eight),
        ])!
            .due
            .time,
        _evening,
      );
    });

    test('is the last weekly one unless it is taken', () {
      expect(doseFor(weekly, DateTime(2026, 6, 24, 9))!.date, _june(22));
      expect(
        doseFor(weekly, DateTime(2026, 6, 24, 9), [
          _taken(DateTime(2026, 6, 22, 8), date: _june(22)),
        ]),
        null,
      );
    });

    test('is none as needed', () {
      expect(doseFor(const AsNeededSchedule(), DateTime(2026, 6, 24, 9)), null);
    });
  });

  test('agrees with a simple model on 1,000 random schedules', () {
    final random = Random(20261231);
    for (var round = 0; round < 1000; round++) {
      final model = _Model(random);
      withClock(Clock.fixed(model.now), () {
        final history = DoseHistory(model.regimen, model.intakes);
        final all = history.between(model.start, model.end);
        expect(all.map(_text).toList()..sort(), model.expected..sort(),
            reason: 'round $round, today ${model.today}');

        final from =
            model.start.add(Duration(days: random.nextInt(model.days - 20)));
        final to = from.add(Duration(days: random.nextInt(20)));
        expect(
          history.between(from, to).map(_text),
          all
              .where((it) => !it.date.isBefore(from) && !it.date.isAfter(to))
              .map(_text),
          reason: 'round $round, $from to $to',
        );
        expect(
          history.overdue.map(_text),
          all.where((it) => it.isOverdue).map(_text),
          reason: 'round $round',
        );
      });
    }
  });
}

class _Model {
  final Random random;
  final int days = 90;
  final Date start;
  late final Date today = start.add(Duration(days: 20 + random.nextInt(50)));
  late final Date end = start.add(Duration(days: days - 1));
  late final DateTime now = today.toDateTimeAt(
      random.nextBool() ? _late : const TimeOfDay(hour: 13, minute: 0));
  final List<MedicationIntake> intakes = [];
  final List<String> expected = [];
  late final Regimen regimen;

  _Model(this.random)
      : start = [
          _date(3, 1),
          _date(10, 1),
          _date(1, 1),
        ][random.nextInt(3)]
            .add(Duration(days: random.nextInt(25))) {
    final rules = [for (var i = 0; i < 3; i++) _randomRule()];
    final first = today.differenceInDays(start) ~/ 3;
    final turns = [first, first * 2];
    final statuses = [
      RegimenStatus.active,
      if (random.nextBool()) RegimenStatus.paused else RegimenStatus.active,
      if (random.nextInt(4) == 0)
        RegimenStatus.paused
      else
        RegimenStatus.active,
    ];
    final schedules = [
      for (final rule in rules) _schedule(rule.$1, start: start),
    ];

    final due = <Date, List<TimeOfDay?>>{};
    for (var i = 0; i < days; i++) {
      final part = turns.where((turn) => turn <= i).length;
      if (statuses[part] != RegimenStatus.active) continue;
      final date = start.add(Duration(days: i));
      final times = rules[part].$2(i, date.weekday);
      if (times.isNotEmpty) due[date] = times;
    }

    final skipped = <SkippedDose>[];
    final extras = <int, bool>{};
    var id = 1;
    for (final MapEntry(key: date, value: times) in due.entries) {
      for (final time in times) {
        final action = date.isAfter(today) ? 9 : random.nextInt(6);
        final name = [
          _day(date),
          if (time != null) '${time.hour}:${'${time.minute}'.padLeft(2, '0')}',
        ].join(' ');
        switch (action) {
          case 0 || 1:
            intakes.add(_taken(
              (time == null ? date.toDateTime() : date.toDateTimeAt(time))
                  .add(Duration(minutes: random.nextInt(4000))),
              date: date,
              time: time,
              id: id++,
            ));
            expected.add('$name taken');
          case 2:
            skipped.add(_skipped(date, time: time));
            expected.add('$name skipped');
          case 3:
            skipped.add(_skipped(date, time: time, state: DoseState.missed));
            expected.add('$name missed');
          default:
            expected.add('$name ${_unanswered(date, due, turns, statuses)}');
        }
      }
    }
    for (var i = 0; i < 3; i++) {
      final date = start.add(
          Duration(days: random.nextInt(today.differenceInDays(start) + 1)));
      final counts = random.nextBool();
      extras[id] = counts;
      final minute = random.nextInt(60);
      intakes.add(_taken(
        DateTime(date.year, date.month, date.day, 15, minute),
        id: id++,
      ));
      expected.add('${_day(date)} 15:${'$minute'.padLeft(2, '0')} extra '
          '${counts ? 'counted ' : ''}taken');
    }
    intakes.shuffle(random);

    regimen = Regimen(
      schedules.last,
      state: const ScheduleState(scheduleId: 1),
      changes: [
        for (var i = 0; i < 2; i++)
          _change(
            schedules[i],
            start.add(Duration(days: turns[i])).toDateTime(),
            statuses[i + 1],
          ),
      ],
      skippedDoses: skipped..shuffle(random),
      extraDoses: extras,
    );
  }

  String _unanswered(
    Date date,
    Map<Date, List<TimeOfDay?>> due,
    List<int> turns,
    List<RegimenStatus> statuses,
  ) {
    if (date.isAfter(today)) return 'planned';
    if (date == today) return 'open';
    for (var i = 0; i < 2; i++) {
      final turn = start.add(Duration(days: turns[i]));
      if (statuses[i + 1] == RegimenStatus.paused && turn.isAfter(date)) {
        return 'missed';
      }
    }
    if (today.differenceInDays(date) < 7) return 'open';
    final isReplaced =
        due.keys.any((it) => it.isAfter(date) && !it.isAfter(today));
    final comesAgain = due.keys.any((it) => it.isAfter(today));
    return !isReplaced && comesAgain ? 'open' : 'missed';
  }

  (SchedulingStrategy, List<TimeOfDay?> Function(int day, int weekday))
      _randomRule() {
    final times = [
      [_eight],
      [_eight, _evening],
      [_eight, _late],
    ][random.nextInt(3)];
    final doses = [for (final time in times) TimedDose(time: time)];
    final n = 1 + random.nextInt(9);
    final off = random.nextInt(4);
    switch (random.nextInt(5)) {
      case 0:
        return (DailySchedule(intakeTimes: times), (_, __) => times);
      case 1:
        return (
          IntervalDaysSchedule(intervalDays: n),
          (day, _) => day % n == 0 ? [null] : [],
        );
      case 2:
        final weekdays = {1 + random.nextInt(7), 1 + random.nextInt(7)};
        return (
          WeeklySchedule(daysOfWeek: weekdays.toList()),
          (_, weekday) => weekdays.contains(weekday) ? [null] : [],
        );
      case 3:
        final pattern = [
          for (var i = 0; i < n; i++) true,
          for (var i = 0; i < off; i++) false,
        ];
        return (
          CycleSchedule(daysOn: n, daysOff: off, doses: doses),
          (day, _) => pattern[day % pattern.length] ? times : [],
        );
      default:
        final weekday = 1 + random.nextInt(7);
        return (
          WashoutSchedule(
            weeksOn: 1,
            weeksOff: off,
            scheduling: BlocksSchedule(blocks: [
              WeekdayBlock(daysOfWeek: [weekday], doses: doses),
            ]),
          ),
          (day, today) =>
              today == weekday && day ~/ 7 % (1 + off) == 0 ? times : [],
        );
    }
  }
}
