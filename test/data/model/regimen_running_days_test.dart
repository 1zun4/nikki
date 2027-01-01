import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';

import '../../fixtures.dart';

final _start = Date(year: 2026, month: 12, day: 1);

/// @agent claude-opus-5-6
Date _day(int index) => _start.add(Duration(days: index));

/// @agent claude-opus-5-6
List<int> _running(Regimen regimen, {int from = -5, int to = 70}) => [
      for (var index = from; index < to; index++)
        if (regimen.runsOn(_day(index))) index,
    ];

/// @agent claude-opus-5-6
List<int> _days(int from, int to) => [for (var i = from; i < to; i++) i];

/// @agent claude-opus-5-6
void main() {
  Regimen regimen(
    SchedulingStrategy scheduling, {
    List<ScheduleChange> changes = const [],
    Date? endDate,
  }) {
    final schedule =
        aMedicationSchedule(scheduling: scheduling, startDate: _start);
    return Regimen(
      schedule,
      changes: changes,
      state: ScheduleState(scheduleId: schedule.id, endDate: endDate),
    );
  }

  test('runs between the doses too, across the turn of the year', () {
    expect(_running(regimen(anIntervalStrategy())), _days(0, 70));
  });

  test('ends with the last day', () {
    expect(_running(regimen(anIntervalStrategy(), endDate: _day(9))),
        _days(0, 10));
  });

  test('leaves out a pause', () {
    final before =
        aMedicationSchedule(scheduling: aDailyStrategy(), startDate: _start);
    ScheduleChange change(int day, RegimenStatus status) => ScheduleChange(
          before: before,
          dateTime: DateTime(2026, 12, 1 + day, 12),
          status: status,
        );
    expect(
      _running(regimen(aDailyStrategy(), changes: [
        change(10, RegimenStatus.paused),
        change(20, RegimenStatus.active),
        change(40, RegimenStatus.ended),
      ])),
      [..._days(0, 10), ..._days(20, 40)],
    );
  });

  test('leaves out the weeks and days off', () {
    expect(
      _running(regimen(WashoutSchedule(
        weeksOn: 2,
        weeksOff: 3,
        scheduling: anIntervalStrategy(),
      ))),
      [..._days(0, 14), ..._days(35, 49)],
    );
    expect(
      _running(
        regimen(const CycleSchedule(daysOn: 5, daysOff: 2, doses: [])),
        to: 14,
      ),
      [..._days(0, 5), ..._days(7, 12)],
    );
  });

  test('judges a past day by the rule of its day', () {
    final before = aMedicationSchedule(
      scheduling: WashoutSchedule(
        weeksOn: 1,
        weeksOff: 1,
        scheduling: anIntervalStrategy(),
      ),
      startDate: _start,
    );
    expect(
      _running(
        regimen(aDailyStrategy(), changes: [
          ScheduleChange(
            before: before,
            dateTime: DateTime(2026, 12, 12, 12),
            status: RegimenStatus.active,
          ),
        ]),
        to: 20,
      ),
      [..._days(0, 7), ..._days(11, 20)],
    );
  });

  test('never calls a schedule as needed running', () {
    withClock(Clock.fixed(DateTime(2026, 12, 20)), () {
      expect(_running(regimen(anAsNeededStrategy())), isEmpty);
    });
  });
}
