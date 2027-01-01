import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/services/import/peptide_tracker/times.dart';

const _day = Duration(days: 1);
const _everyDay = {1, 2, 3, 4, 5, 6, 7};

/// @agent claude-opus-5-6
typedef PlannedDose = ({TimeOfDay time, Decimal dose});

/// @agent claude-opus-5-6
typedef RuleFrom = ({Date from, Rule rule});

/// @agent claude-opus-5-6
typedef DosingRhythm = ({Set<int> weekdays, int daysOn, int daysOff});

/// @agent claude-opus-5-6
class DosingPeriod {
  final Date starts;
  final Date? ends;
  final Date countsFrom;
  final DosingRhythm? rhythm;
  final List<TimeOfDay> times;
  final Decimal? dose;
  final String? draw;

  const DosingPeriod({
    required this.starts,
    this.ends,
    required this.countsFrom,
    required this.rhythm,
    required this.times,
    required this.dose,
    this.draw,
  });

  bool isOn(Date date) =>
      !date.isBefore(starts) && !(ends?.isBefore(date) ?? false);
}

/// @agent claude-opus-5-6
Rule asNeededRule(Date startDate, {Decimal? dose, String? draw}) => (
      scheduling: const AsNeededSchedule(),
      startDate: startDate,
      endDate: null,
      dose: dose ?? Decimal.zero,
      draw: dose == null ? null : draw,
      reminderOnly: dose == null,
    );

/// @agent claude-opus-5-6
List<RuleFrom>? rulesOf(
  List<DosingPeriod> periods,
  ExportTimes times, {
  required Date today,
  void Function(Date night, {required bool isMissing})? onOddNight,
}) {
  final starts = {
    for (final period in periods) ...[
      period.starts,
      if (period.ends case final end?) end.add(_day),
    ],
  }.sortedBy((date) => date.value);
  final rules = <RuleFrom>[];
  for (final from in starts) {
    final active = [
      for (final period in periods)
        if (period.isOn(from)) period,
    ];
    if (active.isEmpty) continue;
    final rule = _ruleOf(active, from, times);
    if (rule == null) return null;
    final (start, found) = rule;
    if (rules.isEmpty && found.startDate.isBefore(start)) {
      rules.add((
        from: found.startDate,
        rule: asNeededRule(found.startDate, dose: found.dose),
      ));
    }
    rules.add((from: start, rule: found));
  }
  return _withNightsAtTheEdges(rules, times, today, onOddNight);
}

/// @agent claude-opus-5-6
List<RuleFrom> _withNightsAtTheEdges(
  List<RuleFrom> rules,
  ExportTimes times,
  Date today,
  void Function(Date night, {required bool isMissing})? onOddNight,
) {
  if (rules.isEmpty) return rules;
  final eve = rules.first.from.subtract(_day);
  final nights = _partOf(rules.first.rule, times, eve, isEarly: true);
  final hasEve = nights != null && !rules.first.from.isAfter(today);
  if (nights != null && !hasEve) onOddNight?.call(eve, isMissing: true);
  final before = [
    if (hasEve) (from: eve, rule: nights),
    ...rules.take(rules.length - 1),
  ];
  final (:from, :rule) = rules.last;
  final end = rule.endDate;
  if (end == null || _partOf(rule, times, end, isEarly: true) == null) {
    return [...before, rules.last];
  }
  final lastDay = _partOf(rule, times, end, isEarly: false);
  if (lastDay == null) {
    return [...before, (from: from, rule: _endedOn(rule, end.subtract(_day)))];
  }
  final weeks = (end.daysSince(from) + 6) ~/ 7;
  if (weeks == 0) return [...before, (from: from, rule: lastDay)];
  final start = end.subtract(Duration(days: weeks * 7));
  final isLate = from.isAfter(today) && (before.isNotEmpty || start != from);
  if (isLate || weeks >= maxWeeks) {
    onOddNight?.call(end, isMissing: false);
    return [...before, rules.last];
  }
  return [
    if (before.isEmpty && start != from)
      (from: start, rule: asNeededRule(start, dose: rule.dose))
    else
      ...before,
    (
      from: from,
      rule: (
        scheduling: TitrationSchedule(steps: [
          for (final (week, part) in [(1, rule), (weeks + 1, lastDay)])
            TitrationStep(
              startWeek: week,
              dose: part.dose,
              draw: part.draw,
              scheduling: part.scheduling,
            ),
        ]),
        startDate: start,
        endDate: end,
        dose: rule.dose,
        draw: rule.draw,
        reminderOnly: rule.reminderOnly,
      ),
    ),
  ];
}

/// @agent claude-opus-5-6
Rule? _partOf(Rule rule, ExportTimes times, Date date,
    {required bool isEarly}) {
  final scheduling = rule.scheduling;
  if (scheduling is! BlocksSchedule) return null;
  final doses = [
    for (final block in scheduling.blocks) ...block.doses,
  ];
  if (!doses.any((it) => times.isEarly(it.time)) ||
      doses.every((it) => times.isEarly(it.time))) {
    return null;
  }
  final blocks = [
    for (final block in scheduling.blocks)
      if (block.daysOfWeek.contains(date.weekday) &&
          times.isEarly(block.doses.first.time) == isEarly)
        WeekdayBlock(daysOfWeek: [date.weekday], doses: block.doses),
  ];
  if (blocks.isEmpty) return null;
  return (
    scheduling: BlocksSchedule(blocks: blocks),
    startDate: date,
    endDate: date,
    dose: rule.dose,
    draw: rule.draw,
    reminderOnly: rule.reminderOnly,
  );
}

/// @agent claude-opus-5-6
(Date, Rule)? _ruleOf(List<DosingPeriod> active, Date from, ExportTimes times) {
  if (active.any((period) => period.rhythm == null)) return null;
  final allTimes = [for (final period in active) ...period.times];
  final isEarly = allTimes.isNotEmpty && allTimes.every(times.isEarly);
  final start = isEarly ? from.subtract(_day) : from;
  final end = [
    for (final period in active)
      if (period.ends case final end?) end,
  ].sortedBy((date) => date.value).firstOrNull;
  final first = active.first;
  final isSame = active.every(
      (period) => period.dose == first.dose && period.draw == first.draw);
  List<TimedDose> dosesAt(DosingPeriod period, Iterable<TimeOfDay> times) => [
        for (final time in times)
          isSame
              ? TimedDose(time: time)
              : TimedDose(
                  time: time,
                  dose: period.dose ?? Decimal.zero,
                  draw: period.dose == null ? null : period.draw,
                ),
      ].byTime;

  Rule rule(SchedulingStrategy scheduling, Date startDate) => (
        scheduling: scheduling,
        startDate: startDate,
        endDate: isEarly ? end?.subtract(_day) : end,
        dose: active.map((period) => period.dose).nonNulls.firstOrNull ??
            Decimal.zero,
        draw: active.firstWhereOrNull((period) => period.dose != null)?.draw,
        reminderOnly: active.every((period) => period.dose == null),
      );

  final byWeekday = active.every((period) => period.rhythm!.daysOn == 0);
  if (byWeekday) {
    if (active.any((period) => period.times.isEmpty)) {
      if (active.length > 1) return null;
      return (
        start,
        rule(
          WeeklySchedule(daysOfWeek: first.rhythm!.weekdays.sorted(_byNumber)),
          start,
        ),
      );
    }
    final blocks = <WeekdayBlock>[
      for (final period in active)
        for (final early in [false, true])
          if (period.times.where((time) => times.isEarly(time) == early)
              case final matching when matching.isNotEmpty)
            WeekdayBlock(
              daysOfWeek: [
                for (final day in period.rhythm!.weekdays)
                  early ? (day + 5) % 7 + 1 : day,
              ].sorted(_byNumber),
              doses: dosesAt(period, matching),
            ),
    ];
    if (blocks.length == 1 && blocks.single.daysOfWeek.length == 7) {
      return (
        start,
        rule(
          CycleSchedule(daysOn: 1, daysOff: 0, doses: blocks.single.doses),
          start,
        ),
      );
    }
    final scheduling = BlocksSchedule(blocks: blocks);
    return scheduling.hasClash ? null : (start, rule(scheduling, start));
  }

  final (:weekdays, :daysOn, :daysOff) = first.rhythm!;
  final length = daysOn + daysOff;
  if (weekdays.isNotEmpty ||
      active.any((period) =>
          !_isSameRhythm(period.rhythm!, first.rhythm!) ||
          period.countsFrom != first.countsFrom)) {
    return null;
  }
  if (!isEarly && daysOff > 0 && allTimes.any(times.isEarly)) return null;
  final counted = isEarly ? first.countsFrom.subtract(_day) : first.countsFrom;
  final offset = counted.daysSince(start);
  final anchor = offset >= 0
      ? counted
      : counted.add(Duration(days: (-offset + length - 1) ~/ length * length));
  final isCut = offset < 0 && daysOn > 1 && -offset % length != 0;
  if (active.any((period) => period.times.isEmpty)) {
    if (active.length > 1 || daysOn > 1) return null;
    return (start, rule(IntervalDaysSchedule(intervalDays: length), anchor));
  }
  final scheduling = CycleSchedule(
    daysOn: daysOn,
    daysOff: daysOff,
    doses: [
      for (final period in active) ...dosesAt(period, period.times),
    ].byTime,
  );
  if (scheduling.intakeTimes.toSet().length != scheduling.doses.length) {
    return null;
  }
  return (
    start,
    rule(
      scheduling,
      isCut ? anchor.subtract(Duration(days: length)) : anchor,
    ),
  );
}

/// @agent claude-opus-5-6
int _byNumber(int a, int b) => a.compareTo(b);

/// @agent claude-opus-5-6
bool _isSameRhythm(DosingRhythm a, DosingRhythm b) =>
    a.daysOn == b.daysOn &&
    a.daysOff == b.daysOff &&
    const SetEquality<int>().equals(a.weekdays, b.weekdays);

/// @agent claude-opus-5-6
Rule? titrationOf(List<RuleFrom> rules) {
  final start = rules.first.from;
  for (final (index, (:from, :rule)) in rules.indexed) {
    final offset = from.daysSince(start);
    final length = switch (rule.scheduling) {
      CycleSchedule(:final daysOn, :final daysOff) => daysOn + daysOff,
      IntervalDaysSchedule(:final intervalDays) => intervalDays,
      _ => 1,
    };
    final next = rules.elementAtOrNull(index + 1)?.from;
    if (offset % 7 != 0 ||
        rule.startDate != from ||
        offset % length != 0 ||
        rule.reminderOnly ||
        rule.scheduling is AsNeededSchedule ||
        next != null &&
            rule.endDate != null &&
            rule.endDate!.add(_day) != next) {
      return null;
    }
  }
  return (
    scheduling: TitrationSchedule(steps: [
      for (final (:from, :rule) in rules)
        TitrationStep(
          startWeek: from.daysSince(start) ~/ 7 + 1,
          dose: rule.dose,
          draw: rule.draw,
          scheduling: rule.scheduling,
        ),
    ]),
    startDate: start,
    endDate: rules.last.rule.endDate,
    dose: rules.first.rule.dose,
    draw: rules.first.rule.draw,
    reminderOnly: false,
  );
}

/// @agent claude-opus-5-6
Set<(int, Decimal)> _dosesBy(Rule rule, Date date) {
  if (rule.startDate.isAfter(date) || (rule.endDate?.isBefore(date) ?? false)) {
    return const {};
  }
  return {
    for (final due in rule.scheduling.dosesOn(
      date,
      startDate: rule.startDate,
      dose: rule.dose,
      draw: rule.draw,
    ))
      if (due.time case final time?)
        (_minutes(time), rule.reminderOnly ? Decimal.zero : due.dose),
  };
}

int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

/// @agent claude-opus-5-6
List<RuleFrom> pastRules(
  List<RuleFrom> known,
  Map<Date, List<PlannedDose>> planned, {
  required bool Function(Date date) isStopped,
  required bool isComplete,
  required Date today,
}) {
  if (planned.isEmpty ||
      known.any((it) =>
          it.rule.scheduling is WeeklySchedule ||
          it.rule.scheduling is IntervalDaysSchedule)) {
    return known;
  }
  final days = planned.keys.sortedBy((date) => date.value);
  final last = days.last;
  final doses = {
    for (final MapEntry(key: date, value: list) in planned.entries)
      date: {for (final it in list) (_minutes(it.time), it.dose)},
  };
  const same = SetEquality<(int, Decimal)>();

  int daysMatching(Rule rule, Date from, {Date? before, bool isLoose = false}) {
    var day = from;
    while (!day.isAfter(last) && (before == null || day.isBefore(before))) {
      final expected = _dosesBy(rule, day);
      final found = doses[day] ?? const <(int, Decimal)>{};
      final matches = isStopped(day) ||
          (isLoose || !day.isBefore(today)
              ? expected.containsAll(found)
              : same.equals(expected, found));
      if (!matches) break;
      day = day.add(_day);
    }
    return day.daysSince(from);
  }

  final found = <RuleFrom>[];
  var day = days.first;
  while (!day.isAfter(last)) {
    final own = known.lastWhereOrNull((it) => !it.from.isAfter(day));
    final next = known.firstWhereOrNull((it) => it.from.isAfter(day))?.from;
    var best = own?.rule;
    var length = own == null
        ? 0
        : daysMatching(own.rule, day, before: next, isLoose: !isComplete);
    final reachesEnd = length > 0 &&
        (day.add(Duration(days: length)).isAfter(last) ||
            day.add(Duration(days: length)) == next);
    if (!reachesEnd) {
      for (final rule in _guesses(known, doses, days, day)) {
        final matching = daysMatching(rule, day);
        if (matching > length) {
          best = rule;
          length = matching;
        }
      }
    }
    if (length == 0) {
      best = asNeededRule(day, dose: planned[day]?.firstOrNull?.dose);
      length = 1;
    }
    if (found.lastOrNull?.rule != best) found.add((from: day, rule: best!));
    day = day.add(Duration(days: length));
  }

  final tail = known.lastWhereOrNull((it) => !it.from.isAfter(day));
  if (tail == null) {
    final (:from, :rule) = found.removeLast();
    found.add((from: from, rule: _endedOn(rule, last)));
  }
  final first = known.lastWhereOrNull((it) => !it.from.isAfter(days.first));
  return [
    if (first != null)
      for (final it in known)
        if (it.from.isBefore(first.from)) it,
    ...found,
    if (tail != null && tail.rule != found.last.rule)
      (from: day, rule: tail.rule),
    for (final it in known)
      if (it.from.isAfter(day)) it,
  ];
}

/// @agent claude-opus-5-6
Iterable<Rule> _guesses(
  List<RuleFrom> known,
  Map<Date, Set<(int, Decimal)>> doses,
  List<Date> days,
  Date day,
) sync* {
  for (final (from: _, :rule) in known) {
    yield rule;
    if (rule.scheduling is BlocksSchedule ||
        rule.scheduling is CycleSchedule &&
            (rule.scheduling as CycleSchedule).daysOff == 0) {
      yield (
        scheduling: rule.scheduling,
        startDate: day,
        endDate: null,
        dose: rule.dose,
        draw: rule.draw,
        reminderOnly: rule.reminderOnly,
      );
    }
  }
  final index =
      lowerBound(days, day, compare: (a, b) => a.value.compareTo(b.value));
  if (index == days.length) return;
  final first = days[index];
  if (first != day) {
    yield asNeededRule(day, dose: doses[first]!.first.$2);
  }
  var daysOn = 1;
  while (index + daysOn < days.length &&
      days[index + daysOn].daysSince(first) == daysOn) {
    daysOn++;
  }
  final gap = index + 1 < days.length ? days[index + 1].daysSince(first) : 1;
  yield _ruleFor(first, doses[first]!,
      (timed) => CycleSchedule(daysOn: 1, daysOff: gap - 1, doses: timed));
  if (index + daysOn < days.length) {
    final off = days[index + daysOn].daysSince(first) - daysOn;
    yield _ruleFor(first, doses[first]!,
        (timed) => CycleSchedule(daysOn: daysOn, daysOff: off, doses: timed));
  }
  final week = {
    for (final weekday in _everyDay)
      if (doses[day.add(Duration(days: (weekday - day.weekday) % 7))]
          case final found?)
        weekday: found,
  };
  if (week.isEmpty) return;
  final amounts = {
    for (final found in week.values)
      for (final (_, dose) in found) dose,
  };
  final blocks = <WeekdayBlock>[];
  final left = week.keys.toSet();
  while (left.isNotEmpty) {
    final found = week[left.first]!;
    final alike = [
      for (final weekday in left)
        if (const SetEquality<(int, Decimal)>().equals(week[weekday], found))
          weekday,
    ];
    left.removeAll(alike);
    blocks.add(WeekdayBlock(
      daysOfWeek: alike..sort(),
      doses: _timed(found, hasOwnDose: amounts.length > 1),
    ));
  }
  yield (
    scheduling: BlocksSchedule(blocks: blocks),
    startDate: day,
    endDate: null,
    dose: amounts.first,
    draw: null,
    reminderOnly: amounts.every((dose) => dose == Decimal.zero),
  );
}

/// @agent claude-opus-5-6
Rule _ruleFor(
  Date startDate,
  Set<(int, Decimal)> doses,
  SchedulingStrategy Function(List<TimedDose> timed) scheduling,
) {
  final amounts = {for (final (_, dose) in doses) dose};
  return (
    scheduling: scheduling(_timed(doses, hasOwnDose: amounts.length > 1)),
    startDate: startDate,
    endDate: null,
    dose: amounts.first,
    draw: null,
    reminderOnly: amounts.every((dose) => dose == Decimal.zero),
  );
}

/// @agent claude-opus-5-6
List<TimedDose> _timed(Set<(int, Decimal)> doses, {required bool hasOwnDose}) =>
    [
      for (final (minutes, dose) in doses)
        TimedDose(
          time: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
          dose: hasOwnDose ? dose : null,
        ),
    ].byTime;

/// @agent claude-opus-5-6
Rule _endedOn(Rule rule, Date date) => (
      scheduling: rule.scheduling,
      startDate: rule.startDate,
      endDate: date,
      dose: rule.dose,
      draw: rule.draw,
      reminderOnly: rule.reminderOnly,
    );
