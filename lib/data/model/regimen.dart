import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/model/skipped_dose.dart';

const _day = Duration(days: 1);
const _searchedDays = maxWeeks * 7 + 100;

/// @agent claude-opus-5-6
@immutable
class Regimen {
  final MedicationSchedule schedule;
  final ScheduleState state;
  final List<ScheduleChange> changes;
  final List<SkippedDose> skippedDoses;
  final Map<int, bool> extraDoses;
  final SiteGroup? siteGroup;

  Regimen(
    this.schedule, {
    ScheduleState? state,
    this.changes = const [],
    this.skippedDoses = const [],
    this.extraDoses = const {},
    this.siteGroup,
  }) : state = state ?? ScheduleState(scheduleId: schedule.id);

  Iterable<ScheduleChange> get symptomNotes =>
      changes.where((it) => it.symptoms?.trim().isNotEmpty ?? false);

  RegimenStatus get status =>
      changes.lastOrNull?.status ?? RegimenStatus.active;

  ScheduleChange changedTo(
    RegimenStatus status, {
    String? reason,
    String? symptoms,
  }) =>
      ScheduleChange(
        before: schedule,
        endDate: state.endDate,
        draw: state.draw,
        reminderOnly: state.reminderOnly,
        dateTime: _afterLastChange(clock.now()),
        status: status,
        reason: reason,
        symptoms: symptoms,
      );

  DateTime _afterLastChange(DateTime now) => switch (changes.lastOrNull) {
        final last? when !now.isAfter(last.dateTime) =>
          last.dateTime.add(const Duration(milliseconds: 1)),
        _ => now,
      };

  bool get isOver => state.endDate?.isBeforeToday ?? false;

  bool get isFinished => status == RegimenStatus.ended || isOver;

  bool get isRunning => status == RegimenStatus.active && !isOver;

  Date? get statusSince => status == RegimenStatus.active
      ? null
      : changes.reversed.takeWhile((it) => it.status == status).last.date;

  RegimenStatus statusOn(Date date) =>
      changes.lastWhereOrNull((it) => !it.date.isAfter(date))?.status ??
      RegimenStatus.active;

  Rule get currentRule => (
        scheduling: schedule.scheduling,
        startDate: schedule.startDate,
        endDate: state.endDate,
        dose: schedule.dose,
        draw: state.draw,
        reminderOnly: state.reminderOnly,
      );

  Rule ruleOn(Date date) =>
      switch (changes.firstWhereOrNull((it) => it.date.isAfter(date))) {
        final change? => change.oldRule,
        null => currentRule,
      };

  bool isPlannedOn(Date date) =>
      statusOn(date) == RegimenStatus.active &&
      !(ruleOn(date).endDate?.isBefore(date) ?? false);

  bool runsOn(Date date) =>
      isPlannedOn(date) &&
      !date.isBefore(ruleOn(date).startDate) &&
      ruleOn(date).scheduling is! AsNeededSchedule &&
      !phasesOn(date).any((phase) =>
          phase.kind == PhaseKind.daysOff || phase.kind == PhaseKind.weeksOff);

  List<DueDose> dosesOn(Date date) =>
      isPlannedOn(date) ? _dosesBy(ruleOn(date), date) : const [];

  List<Phase> phasesOn(Date date) {
    if (!isPlannedOn(date)) return const [];
    final rule = ruleOn(date);
    return [
      for (final phase
          in rule.scheduling.phasesOn(date, startDate: rule.startDate))
        rule.reminderOnly
            ? (
                kind: phase.kind,
                length: phase.length,
                dose: null,
                scheduling: phase.scheduling,
              )
            : phase,
    ];
  }

  List<DueDose> _dosesBy(Rule rule, Date date) => [
        for (final due in rule.scheduling.dosesOn(
          date,
          startDate: rule.startDate,
          dose: rule.dose,
          draw: rule.draw,
        ))
          rule.reminderOnly
              ? (time: due.time, dose: Decimal.zero, draw: null)
              : due,
      ];

  List<DueDose> dosesBefore(ScheduleChange change, Date date) =>
      _dosesBy(change.oldRule, date);

  Iterable<(Date, DueDose)> dosesBetween(Date from, Date before) sync* {
    for (var day = from; day.isBefore(before); day = day.add(_day)) {
      for (final due in dosesOn(day)) {
        yield (day, due);
      }
    }
  }

  Date? nextDateFrom(Date date) {
    final start = schedule.startDate;
    return _search(
      date.isBefore(start) && changes.isEmpty ? start : date,
      _day,
      dosesOn,
    );
  }

  Date? lastDateBefore(Date date) =>
      _search(date.subtract(_day), -_day, dosesOn);

  bool wasStoppedAfter(Date date) => changes
      .any((it) => it.status != RegimenStatus.active && it.date.isAfter(date));

  Date? _search(
      Date from, Duration step, List<DueDose> Function(Date date) dosesOn) {
    final first = [
      schedule.startDate,
      for (final change in changes) change.startDate,
    ].reduce((a, b) => a.isBefore(b) ? a : b);
    var day = from;
    for (var i = 0; i < _searchedDays; i++) {
      if (step.isNegative && day.isBefore(first)) return null;
      if (dosesOn(day).isNotEmpty) return day;
      day = day.add(step);
    }
    return null;
  }

  DueDose doseOn(Date date, {TimeOfDay? time}) {
    final rule = ruleOn(date);
    List<DueDose> dosesOn(Date day) => _dosesBy(rule, day);
    final day = switch (rule.scheduling) {
      AsNeededSchedule() || DynamicIntervalSchedule() => null,
      _ => _search(date, -_day, dosesOn) ?? _search(date, _day, dosesOn),
    };
    if (day == null) {
      return (
        time: null,
        dose: rule.reminderOnly ? Decimal.zero : rule.dose,
        draw: rule.reminderOnly ? null : rule.draw,
      );
    }
    final doses = dosesOn(day);
    if (day != date || time == null) {
      return day.isBefore(date) ? doses.last : doses.first;
    }
    final moment = date.toDateTimeAt(time);
    return minBy(
      doses,
      (due) => due.time == null
          ? Duration.zero
          : date.toDateTimeAt(due.time!).difference(moment).abs(),
    )!;
  }
}
