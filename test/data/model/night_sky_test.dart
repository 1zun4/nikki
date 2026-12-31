import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/night_sky.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:timezone/data/latest.dart';

import '../../fixtures.dart';
import '../../schedule_table.dart';

const _eight = TimeOfDay(hour: 8, minute: 0);
const _evening = TimeOfDay(hour: 20, minute: 0);
const _late = TimeOfDay(hour: 1, minute: 30);
const _daily = DailySchedule(intakeTimes: [_eight]);

Date _june(int day) => Date(year: 2026, month: 6, day: day);

MedicationSchedule _schedule(
  SchedulingStrategy scheduling, {
  int id = 1,
  Date? start,
}) =>
    aMedicationSchedule(
      id: id,
      scheduling: scheduling,
      startDate: start ?? _june(1),
    );

MedicationIntake _taken(
  Date date, {
  int id = 1,
  TimeOfDay time = _eight,
  DateTime? at,
}) =>
    aMedicationIntake(
      scheduleId: id,
      time: time,
      scheduledDate: date,
      takenDateTime: (at ?? date.toDateTimeAt(time)).toUtc(),
    ).copyWith(takenTimeZone: 'Europe/Paris');

List<MedicationIntake> _takenOn(Iterable<int> days, {int id = 1}) =>
    [for (final day in days) _taken(_june(day), id: id)];

SkippedDose _skipped(int day, {String? reason, DoseState? state}) =>
    SkippedDose(
      scheduleId: 1,
      date: _june(day),
      time: _eight,
      reason: reason,
      state: state ?? DoseState.skipped,
    );

Map<int, int> _shining(
  List<(Regimen, List<MedicationIntake>)> schedules, {
  List<MedicationIntake> withoutSchedule = const [],
  DateTime? now,
}) =>
    withClock(
      Clock.fixed(now ?? DateTime(2026, 6, 20, 12)),
      () => {
        for (final star in NightSky.of(
          [
            for (final (regimen, intakes) in schedules)
              DoseHistory(regimen, intakes),
          ],
          withoutSchedule: withoutSchedule,
        ).stars)
          star.date.day: star.run,
      },
    );

/// @agent claude-opus-5-6
void main() {
  setUpAll(initializeTimeZones);

  test('a day shines when every due dose was taken', () {
    final regimen = Regimen(
        _schedule(const DailySchedule(intakeTimes: [_eight, _evening])));
    expect(
      _shining([
        (
          regimen,
          [
            _taken(_june(1)),
            _taken(_june(1), time: _evening),
            _taken(_june(2)),
            _taken(_june(3)),
            _taken(_june(3), time: _evening),
          ]
        ),
      ]),
      {1: 1, 3: 1},
    );
  });

  test('every schedule of the day counts', () {
    expect(
      _shining([
        (Regimen(_schedule(_daily)), _takenOn([1, 2, 3])),
        (Regimen(_schedule(_daily, id: 2)), _takenOn([1, 3], id: 2)),
      ]),
      {1: 1, 3: 1},
    );
  });

  test('a day without a due dose is dark and the run goes on', () {
    final everyThirdDay = _schedule(IntervalDaysSchedule(
        intervalDays: 3, notificationTimes: const [_eight]));
    expect(
      _shining([
        (
          Regimen(everyThirdDay),
          [
            for (final day in [1, 4, 7])
              aMedicationIntake(
                scheduleId: 1,
                scheduledDate: _june(day),
                takenDateTime: DateTime.utc(2026, 6, day, 8),
              ),
          ]
        ),
      ]),
      {1: 1, 4: 2, 7: 3},
    );
  });

  test('a pause is dark and the run goes on after it', () {
    final schedule = _schedule(_daily);
    ScheduleChange change(int day, RegimenStatus status) => ScheduleChange(
          before: schedule,
          dateTime: DateTime(2026, 6, day, 6),
          status: status,
        );
    expect(
      _shining([
        (
          Regimen(schedule, changes: [
            change(3, RegimenStatus.paused),
            change(8, RegimenStatus.active),
          ]),
          _takenOn([1, 2, 8, 9])
        ),
      ]),
      {1: 1, 2: 2, 8: 3, 9: 4},
    );
  });

  test('a past day is judged by the rule it had', () {
    final before =
        _schedule(const DailySchedule(intakeTimes: [_eight, _evening]));
    final change = ScheduleChange(
      before: before,
      dateTime: DateTime(2026, 6, 4, 6),
      status: RegimenStatus.active,
    );
    final evenings = [
      for (final day in [1, 3]) _taken(_june(day), time: _evening),
    ];
    expect(
      _shining([
        (
          Regimen(_schedule(_daily), changes: [change]),
          [
            ..._takenOn([1, 2, 3, 4, 5]),
            ...evenings
          ],
        ),
      ]),
      {1: 1, 3: 1, 4: 2, 5: 3},
    );
  });

  test('a run crosses the 29th of February and the turn of the year', () {
    for (final start in [
      Date(year: 2028, month: 2, day: 27),
      Date(year: 2027, month: 12, day: 30),
    ]) {
      final days = [
        for (var i = 0; i < 4; i++) start.add(Duration(days: i)),
      ];
      final stars = withClock(
        Clock.fixed(DateTime(2028, 6, 1, 12)),
        () => NightSky.of([
          DoseHistory(
            Regimen(_schedule(_daily, start: start)),
            [for (final day in days) _taken(day)],
          ),
        ]).stars,
      );
      expect(stars, [for (final (i, day) in days.indexed) Star(day, i + 1)]);
      expect([for (final star in stars) '${star.date}'.substring(5, 10)],
          anyOf(contains('02-29'), contains('01-01')));
    }
  });

  test('an ended schedule keeps its stars and darkens no later day', () {
    final ended = _schedule(_daily);
    expect(
      _shining([
        (
          Regimen(ended,
              state: ScheduleState(scheduleId: 1, endDate: _june(2))),
          _takenOn([1, 2])
        ),
        (
          Regimen(_schedule(_daily, id: 2, start: _june(5))),
          _takenOn([5, 6], id: 2)
        ),
      ]),
      {1: 1, 2: 2, 5: 3, 6: 4},
    );
  });

  test('washout weeks are dark and the run goes on after them', () {
    final washout = _schedule(const WashoutSchedule(
      weeksOn: 1,
      weeksOff: 1,
      scheduling: _daily,
    ));
    expect(
      _shining([
        (
          Regimen(washout),
          _takenOn([1, 2, 3, 4, 5, 6, 7, 15, 16]),
        ),
      ]),
      {1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7, 15: 8, 16: 9},
    );
  });

  test('"as needed" gives no star and takes none', () {
    final asNeeded = (
      Regimen(_schedule(const AsNeededSchedule(), id: 2)),
      [
        for (final day in [2, 5])
          aMedicationIntake(
            scheduleId: 2,
            takenDateTime: DateTime.utc(2026, 6, day, 10),
          ),
      ]
    );
    expect(_shining([asNeeded]), isEmpty);
    expect(
      _shining([
        (Regimen(_schedule(_daily)), _takenOn([1, 2])),
        asNeeded,
      ]),
      {1: 1, 2: 2},
    );
  });

  test('an extra dose gives no star', () {
    final regimen = Regimen(
      _schedule(WeeklySchedule(
          daysOfWeek: const [DateTime.monday],
          notificationTimes: const [_eight])),
      extraDoses: const {77: true},
    );
    expect(
      _shining([
        (
          regimen,
          [
            aMedicationIntake(
              id: 77,
              scheduleId: 1,
              takenDateTime: DateTime.utc(2026, 6, 3, 10),
            ),
          ]
        ),
      ]),
      isEmpty,
    );
  });

  test('a reminder without an amount counts like any other dose', () {
    final regimen = Regimen(
      _schedule(_daily),
      state: const ScheduleState(scheduleId: 1, reminderOnly: true),
    );
    expect(
      _shining([
        (
          regimen,
          [
            for (final it in _takenOn([1, 3]))
              it.copyWith(takenDose: Decimal.zero),
          ]
        ),
      ]),
      {1: 1, 3: 1},
    );
  });

  test('a skipped day is dark and the run goes on, a reason changes nothing',
      () {
    for (final reason in [null, 'Travelling']) {
      expect(
        _shining([
          (
            Regimen(_schedule(_daily),
                skippedDoses: [_skipped(3, reason: reason)]),
            _takenOn([1, 2, 4, 5])
          ),
        ]),
        {1: 1, 2: 2, 4: 3, 5: 4},
      );
    }
  });

  test('a run starts anew after a missed dose, answered or not', () {
    for (final skipped in [
      <SkippedDose>[],
      [_skipped(3, state: DoseState.missed)],
    ]) {
      expect(
        _shining([
          (
            Regimen(_schedule(_daily), skippedDoses: skipped),
            _takenOn([1, 2, 4, 5])
          ),
        ]),
        {1: 1, 2: 2, 4: 1, 5: 2},
      );
    }
  });

  test('a skipped dose beside a missed one does not carry the run', () {
    expect(
      _shining([
        (
          Regimen(_schedule(_daily), skippedDoses: [_skipped(2)]),
          _takenOn([1, 3])
        ),
        (Regimen(_schedule(_daily, id: 2)), _takenOn([1, 3], id: 2)),
      ]),
      {1: 1, 3: 1},
    );
  });

  test('a dose still open today leaves today dark and the sky as it is', () {
    final regimen = Regimen(
        _schedule(const DailySchedule(intakeTimes: [_eight, _evening])));
    final both = [
      for (final day in [1, 2]) ...[
        _taken(_june(day)),
        _taken(_june(day), time: _evening),
      ],
      _taken(_june(3)),
    ];
    final now = DateTime(2026, 6, 3, 12);
    expect(_shining([(regimen, both)], now: now), {1: 1, 2: 2});
    expect(
      _shining([
        (regimen, [...both, _taken(_june(3), time: _evening)]),
      ], now: now),
      {1: 1, 2: 2, 3: 3},
    );
  });

  test('a dose before 04:00 belongs to the day before', () {
    final regimen =
        Regimen(_schedule(const DailySchedule(intakeTimes: [_late])));
    final taken = [
      for (final day in [1, 2]) _taken(_june(day), time: _late),
    ];
    expect(taken.last.takenLocalDateTime!.day, 3);
    expect(
      _shining([(regimen, taken)], now: DateTime(2026, 6, 3, 3, 30)),
      {1: 1, 2: 2},
    );
  });

  test('a planned dose taken early shines on its own day only', () {
    final regimen = Regimen(_schedule(_daily));
    final taken = [
      _taken(_june(1)),
      _taken(_june(2), at: DateTime(2026, 6, 1, 22)),
    ];
    expect(_shining([(regimen, taken)], now: DateTime(2026, 6, 1, 23)), {1: 1});
    expect(
      _shining([(regimen, taken)], now: DateTime(2026, 6, 2, 9)),
      {1: 1, 2: 2},
    );
  });

  test('a dose entered later lights its day and joins the runs', () {
    final regimen = Regimen(_schedule(_daily));
    final before = _takenOn([1, 2, 4, 5]);
    expect(_shining([(regimen, before)]), {1: 1, 2: 2, 4: 1, 5: 2});
    expect(
      _shining([
        (regimen, [...before, _taken(_june(3), at: DateTime(2026, 6, 19, 18))]),
      ]),
      {1: 1, 2: 2, 3: 3, 4: 4, 5: 5},
    );
  });

  test('a schedule deleted later keeps its stars', () {
    final deleted = [
      for (final it in _takenOn([1, 2])) it.copyWith(scheduleId: null),
    ];
    expect(_shining([], withoutSchedule: deleted), {1: 1, 2: 2});
    expect(
      _shining([
        (
          Regimen(_schedule(_daily, id: 2, start: _june(2))),
          _takenOn([3], id: 2)
        ),
      ], withoutSchedule: deleted),
      {1: 1, 3: 1},
    );
  });

  test('a dose for tomorrow has no star yet, also without its schedule', () {
    final early = _taken(_june(2), at: DateTime(2026, 6, 1, 22))
        .copyWith(scheduleId: null);
    expect(
      _shining([], withoutSchedule: [early], now: DateTime(2026, 6, 1, 23)),
      isEmpty,
    );
  });

  test('a dose that never belonged to a schedule gives no star', () {
    expect(
      _shining([], withoutSchedule: [
        aMedicationIntake(takenDateTime: DateTime.utc(2026, 6, 3, 10))
            .copyWith(scheduleId: null),
      ]),
      isEmpty,
    );
  });

  test('both clock changes of a year leave the run whole', () {
    for (final (month, day) in [(3, 27), (10, 23)]) {
      final start = Date(year: 2026, month: month, day: day);
      final days = [
        for (var i = 0; i < 5; i++) start.add(Duration(days: i)),
      ];
      final stars = withClock(
        Clock.fixed(DateTime(2026, 12, 1, 12)),
        () => NightSky.of([
          DoseHistory(
            Regimen(_schedule(const DailySchedule(intakeTimes: [_late]),
                start: start)),
            [for (final day in days) _taken(day, time: _late)],
          ),
        ]).stars,
      );
      expect(stars, [for (final (i, day) in days.indexed) Star(day, i + 1)]);
    }
  });

  test('a star grows with its run up to a year', () {
    final brightness = [
      for (final run in [1, 2, 7, 30, 100, 365, 1000])
        Star(_june(1), run).brightness,
    ];
    expect(brightness.first, 0);
    expect(brightness[5], 1);
    expect(brightness.last, 1);
    for (var i = 1; i < 6; i++) {
      expect(brightness[i], greaterThan(brightness[i - 1]));
    }
  });

  test('every kind of schedule shines on the days its doses were taken', () {
    for (final it in scheduleTable) {
      withClock(Clock.fixed(it.today.toDateTime()), () {
        final regimen = Regimen(_schedule(it.scheduling, start: it.startDate));
        final due = [
          for (final (date, dose) in regimen.dosesBetween(
              it.startDate, it.today.add(const Duration(days: 1))))
            aMedicationIntake(
              scheduleId: 1,
              scheduledDate: date,
              takenDateTime: date
                  .toDateTimeAt(
                      dose.time ?? const TimeOfDay(hour: 12, minute: 0))
                  .toUtc(),
            ).copyWith(scheduledTime: dose.time, takenTimeZone: 'Europe/Paris'),
        ];
        final days = {for (final intake in due) intake.scheduledDate!};
        expect(
          NightSky.of([DoseHistory(regimen, due)]).stars,
          [for (final (i, day) in days.indexed) Star(day, i + 1)],
          reason: it.name,
        );
      });
    }
  });
}
