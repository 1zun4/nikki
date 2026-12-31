import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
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

final _diaries = int.parse(Platform.environment['NIKKI_DIARIES'] ?? '300');

const _times = [
  TimeOfDay(hour: 8, minute: 0),
  TimeOfDay(hour: 20, minute: 0),
  TimeOfDay(hour: 1, minute: 30),
  TimeOfDay(hour: 2, minute: 30),
  TimeOfDay(hour: 12, minute: 15),
];

/// @agent claude-opus-5-6
void main() {
  setUpAll(initializeTimeZones);
  tearDown(() => logicalDayStartMinutes = 240);

  test('the history of $_diaries random diaries is as a simple model has it',
      () {
    for (var seed = 0; seed < _diaries; seed++) {
      logicalDayStartMinutes = seed.isEven ? 240 : 0;
      final diary = _Diary(Random(seed));
      withClock(Clock.fixed(diary.now), () {
        final history = DoseHistory(diary.regimen, diary.intakes);
        final from = diary.date(-3);
        final to = diary.date(diary.today + 40);
        final all = history.between(from, to);
        expect(
          all.map(diary.text).toList()..sort(),
          diary.expected(diary.today + 40),
          reason: 'seed $seed, $diary',
        );

        final first = diary.random.nextInt(diary.today + 30);
        final last = first + diary.random.nextInt(12);
        expect(
          history.between(diary.date(first), diary.date(last)).map(diary.text),
          unorderedEquals(all
              .where((it) =>
                  !it.date.isBefore(diary.date(first)) &&
                  !it.date.isAfter(diary.date(last)))
              .map(diary.text)),
          reason: 'seed $seed, days $first to $last, $diary',
        );
        expect(
          history.overdue.map(diary.text),
          unorderedEquals(all.where((it) => it.isOverdue).map(diary.text)),
          reason: 'seed $seed, $diary',
        );
      });
    }
  });
}

/// @agent claude-opus-5-6
typedef _Rule = (
  SchedulingStrategy,
  List<TimeOfDay?> Function(int day, int weekday),
);

/// @agent claude-opus-5-6
class _Part {
  final int from;
  final bool isActive;
  final int start;
  final int? end;
  final _Rule rule;

  _Part(this.from, this.isActive, this.start, this.end, this.rule);
}

/// @agent claude-opus-5-6
class _Dose {
  final int day;
  final TimeOfDay? time;
  DoseState? answer;
  MedicationIntake? intake;

  _Dose(this.day, this.time);

  bool get isFree => answer == null && intake == null;
}

/// @agent claude-opus-5-6
class _Diary {
  final Random random;
  final Date first;
  final List<_Part> parts = [];
  final List<MedicationIntake> intakes = [];
  final List<SkippedDose> skipped = [];
  final Map<int, bool> extras = {};
  late final int today = 25 + random.nextInt(40);
  late final DateTime now;
  late final Regimen regimen;

  _Diary(this.random)
      : first = [
          Date(year: 2026, month: 3, day: 5),
          Date(year: 2026, month: 10, day: 1),
          Date(year: 2026, month: 1, day: 1),
        ][random.nextInt(3)] {
    now = date(today)
        .toDateTimeAt(_times[random.nextInt(_times.length)])
        .add(Duration(minutes: random.nextInt(50)));
    _plan();
    _answer();
    regimen = Regimen(
      _schedule(parts.last),
      state: ScheduleState(scheduleId: 1, endDate: _endOf(parts.last)),
      changes: [
        for (final (index, part) in parts.skip(1).indexed)
          ScheduleChange(
            before: _schedule(parts[index]),
            endDate: _endOf(parts[index]),
            dateTime: date(part.from).toDateTime(),
            status: part.isActive ? RegimenStatus.active : RegimenStatus.paused,
          ),
      ],
      skippedDoses: skipped..shuffle(random),
      extraDoses: extras,
    );
    intakes.shuffle(random);
  }

  Date date(int day) => first.add(Duration(days: day));

  int _dayOf(Date date) => date.differenceInDays(first);

  Date? _endOf(_Part part) => part.end == null ? null : date(part.end!);

  MedicationSchedule _schedule(_Part part) => aMedicationSchedule(
        id: 1,
        scheduling: part.rule.$1,
        startDate: date(part.start),
        dose: Decimal.one,
      );

  void _plan() {
    var from = 0;
    var start = 0;
    int? end;
    var isActive = true;
    var rule = _randomRule(0);
    parts.add(_Part(0, true, 0, null, rule));
    for (var i = random.nextInt(4); i > 0; i--) {
      from += 1 + random.nextInt(20);
      if (from > today) break;
      switch (random.nextInt(4)) {
        case 0:
          isActive = !isActive;
        case 1:
          rule = _randomRule(start);
        case 2:
          start = from;
          rule = _randomRule(start);
          isActive = true;
        default:
          end = random.nextBool() ? from + random.nextInt(30) : null;
          if (random.nextBool()) rule = _randomRule(start);
      }
      parts.add(_Part(from, isActive, start, end, rule));
    }
  }

  void _answer() {
    var id = 1;
    void take(DateTime taken, [int? day, TimeOfDay? time]) =>
        intakes.add(aMedicationIntake(
          id: id++,
          scheduleId: 1,
          time: time,
          scheduledDate: day == null ? null : date(day),
          takenDateTime: taken.toUtc(),
        ).copyWith(takenTimeZone: 'Europe/Paris'));

    for (var day = 0; day <= today + 2; day++) {
      final before = _partBefore(day);
      for (final time in {
        ..._due(day),
        if (before != null) ..._dueBy(before, day),
      }) {
        final skip = SkippedDose(
          scheduleId: 1,
          date: date(day),
          time: time,
          state: random.nextBool() ? DoseState.skipped : DoseState.missed,
        );
        switch (random.nextInt(9)) {
          case 0 || 1 when day > today:
            take(now, day, time);
          case 0 || 1 || 2 when day <= today:
            final taken = (time == null
                    ? date(day).toDateTime()
                    : date(day).toDateTimeAt(time))
                .add(Duration(minutes: random.nextInt(3000) - 900));
            take(taken, day, time);
            if (random.nextInt(8) == 0) {
              take(taken.add(const Duration(minutes: 7)), day, time);
            }
            if (random.nextInt(8) == 0) skipped.add(skip);
          case 3 || 4 when day <= today:
            skipped.add(skip);
        }
      }
    }
    for (var i = 0; i < 4; i++) {
      if (random.nextBool()) extras[id] = random.nextBool();
      take(date(random.nextInt(today + 1)).toDateTimeAt(
          TimeOfDay(hour: random.nextInt(24), minute: random.nextInt(60))));
    }
  }

  _Part? _partBefore(int day) {
    final index = parts.indexWhere((it) => it.from == day);
    return index > 0 ? parts[index - 1] : null;
  }

  List<TimeOfDay?> _due(int day) =>
      _dueBy(parts.lastWhere((it) => it.from <= day), day);

  List<TimeOfDay?> _dueBy(_Part part, int day) => !part.isActive ||
          day < part.start ||
          (part.end != null && day > part.end!)
      ? const []
      : part.rule.$2(day, date(day).weekday);

  _Rule _randomRule(int start) {
    final times = ([..._times]..shuffle(random))
        .take(1 + random.nextInt(3))
        .sortedBy(first.toDateTimeAt);
    final doses = [for (final time in times) TimedDose(time: time)];
    final n = 1 + random.nextInt(12);
    final off = random.nextInt(5);
    final weekday = 1 + random.nextInt(7);
    switch (random.nextInt(7)) {
      case 0 || 1:
        return (DailySchedule(intakeTimes: times), (_, __) => times);
      case 2:
        return (
          IntervalDaysSchedule(intervalDays: n),
          (day, _) => (day - start) % n == 0 ? [null] : [],
        );
      case 3:
        final weekdays = {weekday, 1 + random.nextInt(7)};
        return (
          WeeklySchedule(daysOfWeek: weekdays.toList()),
          (_, today) => weekdays.contains(today) ? [null] : [],
        );
      case 4:
        final dayOfMonth = 1 + random.nextInt(28);
        return (
          MonthlySchedule(dayOfMonth: dayOfMonth),
          (day, _) => date(day).day == dayOfMonth ? [null] : [],
        );
      case 5:
        return (
          CycleSchedule(daysOn: n, daysOff: off, doses: doses),
          (day, _) => (day - start) % (n + off) < n ? times : [],
        );
      default:
        return (
          WashoutSchedule(
            weeksOn: 1,
            weeksOff: off,
            scheduling: BlocksSchedule(blocks: [
              WeekdayBlock(daysOfWeek: [weekday], doses: doses),
            ]),
          ),
          (day, today) =>
              today == weekday && (day - start) ~/ 7 % (1 + off) == 0
                  ? times
                  : [],
        );
    }
  }

  List<String> expected(int to) {
    final doses = [
      for (var day = 0; day <= to; day++)
        for (final time in _due(day)) _Dose(day, time),
    ];
    final extra = <MedicationIntake>[];
    final byTime = intakes.sortedBy((it) => it.takenDateTime!);

    _Dose? doseAt(int day, TimeOfDay? time) =>
        doses.firstWhereOrNull((it) => it.day == day && it.time == time);
    _Dose? nearest(Iterable<_Dose> free, TimeOfDay? time) => time == null
        ? free.firstOrNull
        : minBy(
            free,
            (it) => it.time == null
                ? Duration.zero
                : date(it.day)
                    .toDateTimeAt(it.time!)
                    .difference(date(it.day).toDateTimeAt(time))
                    .abs());
    _Dose? moved(int day, TimeOfDay? time) {
      final old = [
        for (var i = 1; i < parts.length; i++)
          if (parts[i].from <= day && day >= parts[i - 1].start)
            parts[i - 1].rule.$2(day, date(day).weekday),
      ].lastWhereOrNull((it) => it.contains(time));
      return nearest(
        doses.where((it) =>
            it.day == day && it.isFree && !(old?.contains(it.time) ?? false)),
        time,
      );
    }

    _Dose? dropped(int day, TimeOfDay? time) {
      if (_partBefore(day) == null) return null;
      final dose = _Dose(day, time);
      doses.add(dose);
      return dose;
    }

    final left = <MedicationIntake>[];
    for (final intake in byTime) {
      if (extras.containsKey(intake.id)) {
        extra.add(intake);
      } else if (intake.scheduledDate case final date?) {
        final dose = doseAt(_dayOf(date), intake.scheduledTime);
        if (dose != null && dose.isFree) {
          dose.intake = intake;
        } else {
          left.add(intake);
        }
      } else {
        left.add(intake);
      }
    }
    final lost = <SkippedDose>[];
    for (final skip in skipped) {
      final dose = doseAt(_dayOf(skip.date), skip.time);
      if (dose == null) {
        lost.add(skip);
      } else {
        dose.answer = skip.state;
      }
    }
    for (final skip in lost) {
      final day = _dayOf(skip.date);
      (moved(day, skip.time) ?? dropped(day, skip.time))?.answer = skip.state;
    }
    for (final intake in [...left]) {
      if (intake.scheduledDate == null) continue;
      final day = _dayOf(intake.scheduledDate!);
      if (doseAt(day, intake.scheduledTime) != null) continue;
      if (moved(day, intake.scheduledTime) case final dose?) {
        dose.intake = intake;
        left.remove(intake);
      }
    }
    for (final intake in [...left]) {
      if (intake.scheduledDate == null) continue;
      final day = _dayOf(intake.scheduledDate!);
      final dose = doseAt(day, intake.scheduledTime) ??
          dropped(day, intake.scheduledTime);
      if (dose != null && dose.intake == null) {
        dose.intake = intake;
        left.remove(intake);
      }
    }
    for (final intake in left) {
      final day = _dayOf(intake.scheduledDate ?? intake.takenLocalDate!);
      final last =
          maxBy(doses.map((it) => it.day).where((it) => it <= day), (it) => it);
      final free = doses.where((it) => it.day == last && it.isFree);
      final isWholeDay = doses.any((it) => it.day == last && it.time == null);
      final dose = isWholeDay
          ? free.firstOrNull
          : intake.scheduledDate == null && last == day && day < today
              ? nearest(
                  free, TimeOfDay.fromDateTime(intake.takenLocalDateTime!))
              : null;
      if (dose == null) {
        extra.add(intake);
      } else {
        dose.intake = intake;
      }
    }

    return [
      for (final dose in doses)
        _line(dose.day, dose.time, dose.intake?.id,
            dose.intake != null ? DoseState.taken : _stateOf(dose)),
      for (final intake in extra)
        '${_dayOf(intake.scheduledDate ?? intake.takenLocalDate!)} '
            'extra ${intake.id}',
    ]..sort();
  }

  DoseState _stateOf(_Dose dose) {
    if (dose.answer case final answer?) return answer;
    if (dose.day > today) return DoseState.planned;
    if (dose.day == today) return DoseState.open;
    if (parts.skip(1).any((it) => !it.isActive && it.from > dose.day)) {
      return DoseState.missed;
    }
    if (today - dose.day < 7) return DoseState.open;
    var next = dose.day + 1;
    while (next < dose.day + 500 && _due(next).isEmpty) {
      next++;
    }
    return next > today && next < dose.day + 500
        ? DoseState.open
        : DoseState.missed;
  }

  String _line(int day, TimeOfDay? time, int? intake, DoseState state) => [
        day,
        time == null ? '-' : '${time.hour}:${time.minute}',
        state.name,
        if (intake != null) intake,
      ].join(' ');

  String text(DoseRecord record) => record.isExtra
      ? '${_dayOf(record.date)} extra ${record.intake!.id}'
      : _line(_dayOf(record.date), record.due.time, record.intake?.id,
          record.state);

  @override
  String toString() => [
        'today $today, now $now, first $first',
        for (final part in parts)
          'from ${part.from}: active ${part.isActive}, start ${part.start}, '
              'end ${part.end}, ${part.rule.$1}',
      ].join('\n');
}
