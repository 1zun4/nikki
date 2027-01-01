import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/util/ids.dart';

const _day = Duration(days: 1);
const _daysOpen = 7;
const _searchedDays = maxIntervalDays + _daysOpen;

/// @agent claude-opus-5-6
enum DoseState { taken, skipped, missed, open, planned }

/// @agent claude-opus-5-6
@immutable
class DoseRecord {
  final MedicationSchedule schedule;
  final Date date;
  final DueDose due;
  final DoseState state;
  final MedicationIntake? intake;
  final SkippedDose? skipped;
  final bool isExtra;
  final bool isAsNeeded;
  final bool counts;

  const DoseRecord({
    required this.schedule,
    required this.date,
    required this.due,
    required this.state,
    this.intake,
    this.skipped,
    this.isExtra = false,
    this.isAsNeeded = false,
    this.counts = true,
  });

  bool get isPlannedDose => !isExtra && !isAsNeeded;

  bool get isAnswered => intake != null || skipped != null;

  bool get isOverdue => state == DoseState.open && date.isBeforeToday;

  DateTime get dateTime =>
      due.time == null ? date.toDateTime() : date.toDateTimeAt(due.time!);
}

/// @agent claude-opus-5-6
class Adherence {
  final int taken;
  final int skipped;
  final int missed;

  Adherence.of(Iterable<DoseRecord> records)
      : taken = _count(records, DoseState.taken),
        skipped = _count(records, DoseState.skipped),
        missed = _count(records, DoseState.missed);

  static int _count(Iterable<DoseRecord> records, DoseState state) =>
      records.where((it) => it.counts && it.state == state).length;

  int get total => taken + skipped + missed;

  int? get percent => total == 0 ? null : taken * 100 ~/ total;
}

/// @agent claude-opus-5-6
class DoseHistory {
  final Regimen regimen;
  final List<MedicationIntake> _intakes;

  DoseHistory(this.regimen, Iterable<MedicationIntake> intakes)
      : _intakes = intakes
            .where((it) => it.isTaken)
            .sortedBy((it) => it.takenDateTime!);

  late final Date firstDate = minBy([
    regimen.schedule.startDate,
    for (final change in regimen.changes) change.startDate,
    for (final intake in _intakes) intake.day,
  ], (it) => it.value)!;

  late final Date? _createdOn = isCreationTime(regimen.schedule.id)
      ? DateTime.fromMillisecondsSinceEpoch(regimen.schedule.id).toDate
      : null;

  late final Set<Date> _answeredDates = {
    for (final intake in _intakes)
      if (!_isExplicitExtra(intake)) intake.day,
    for (final skipped in regimen.skippedDoses) skipped.date,
  };

  late final Date? nextDynamicDate = _findNextDynamicDate();

  bool get _hasDynamicRule => [
        regimen.schedule.scheduling,
        for (final change in regimen.changes) change.scheduling,
      ].any((it) => it is DynamicIntervalSchedule);

  bool _isExplicitExtra(MedicationIntake intake) =>
      intake.scheduledDate == null && regimen.extraDoses.containsKey(intake.id);

  bool _isDynamicOn(Date date) =>
      regimen.ruleOn(date).scheduling is DynamicIntervalSchedule;

  bool _isAsNeededOn(Date date) =>
      regimen.ruleOn(date).scheduling is AsNeededSchedule;

  Date? _findNextDynamicDate() {
    final scheduling = regimen.schedule.scheduling;
    if (scheduling is! DynamicIntervalSchedule) return null;
    final last = maxBy([
      for (final intake in _intakes)
        if (!_isExplicitExtra(intake)) intake.takenLocalDate!,
      for (final skipped in regimen.skippedDoses) skipped.date,
    ], (it) => it.value);
    var date = scheduling.intakeDate(regimen.schedule.startDate, last);
    while (!date.isAfterToday &&
        (!regimen.isPlannedOn(date) || regimen.wasStoppedAfter(date))) {
      date = date.add(_day);
    }
    return regimen.isPlannedOn(date) ? date : null;
  }

  bool _isDynamicDate(Date date) {
    if (_answeredDates.contains(date)) return true;
    final next = nextDynamicDate;
    final scheduling = regimen.schedule.scheduling;
    if (next == null || scheduling is! DynamicIntervalSchedule) return false;
    final base = next.isBeforeToday ? Date.today() : next;
    return date == next ||
        date.isAfter(base) &&
            date.differenceInDays(base) % scheduling.intervalDays == 0;
  }

  List<DueDose> _dosesOn(Date date) {
    if (!_isDynamicOn(date)) return regimen.dosesOn(date);
    return regimen.isPlannedOn(date) && _isDynamicDate(date)
        ? [regimen.doseOn(date)]
        : const [];
  }

  Date? nextDateFrom(Date date) {
    if (!_hasDynamicRule) return regimen.nextDateFrom(date);
    for (var i = 0; i < _searchedDays; i++) {
      final day = date.add(Duration(days: i));
      if (_dosesOn(day).isNotEmpty) return day;
    }
    return null;
  }

  Date? lastDateUntil(Date date) {
    if (!_hasDynamicRule) return regimen.lastDateBefore(date.add(_day));
    for (var day = date; !day.isBefore(firstDate); day = day.subtract(_day)) {
      if (_dosesOn(day).isNotEmpty) return day;
    }
    return null;
  }

  Adherence lastDays(int count) {
    final today = Date.today();
    final from = today.subtract(Duration(days: count - 1));
    return Adherence.of(
      firstDate.isAfter(today)
          ? const []
          : between(from.isBefore(firstDate) ? firstDate : from, today)
              .where((it) => !it.date.isBefore(from)),
    );
  }

  List<DoseRecord> between(Date from, Date to) {
    final first = lastDateUntil(from) ?? from;
    final next = nextDateFrom(to.add(_day));
    final slots = <Date, List<_Slot>>{};
    for (var day = first; !day.isAfter(to); day = day.add(_day)) {
      final doses = _dosesOn(day);
      if (doses.isNotEmpty) {
        slots[day] = [for (final due in doses) _Slot(day, due)];
      }
    }

    final (extras, open) = _split(
      _intakes.where((it) =>
          !it.day.isBefore(first) && !(next != null && !it.day.isBefore(next))),
    );
    open.removeWhere((it) => _take(
          _slotAt(slots, it.scheduledDate, it.scheduledTime),
          it,
        ));
    _markSkipped(slots);
    open
      ..removeWhere((it) => _take(_movedSlot(slots, it), it))
      ..removeWhere((it) => _take(_slotBeforeChange(slots, it), it))
      ..removeWhere((it) => _take(_unnamedSlot(slots, it), it));

    return [
      for (final day in slots.values)
        for (final slot in day)
          if (_recordOf(slot) case final record?) record,
      for (final intake in extras.followedBy(open)) _extra(intake),
    ]
        .where((it) => !it.date.isBefore(from) && !it.date.isAfter(to))
        .sortedBy((it) => it.dateTime);
  }

  Set<(Date, TimeOfDay?)> answeredFrom(Date date) {
    final last = maxBy(_answeredDates, (it) => it.value);
    if (last == null || last.isBefore(date)) return const {};
    return {
      for (final record in between(date, last))
        if (!record.isExtra && record.isAnswered)
          (record.date, record.due.time),
    };
  }

  DoseRecord? doseAt(Date date, TimeOfDay? time) => between(date, date)
      .firstWhereOrNull((it) => !it.isExtra && it.due.time == time);

  bool isLogged(Date date, TimeOfDay? time) {
    if (_intakes
        .any((it) => it.scheduledDate == date && it.scheduledTime == time)) {
      return true;
    }
    final intake = doseAt(date, time)?.intake;
    return intake != null && (time == null || intake.scheduledDate != null);
  }

  bool hasUnnamedOn(Date date) => _intakes.any((it) =>
      it.scheduledDate == null &&
      it.scheduledTime == null &&
      it.takenLocalDate == date &&
      !_isExplicitExtra(it));

  List<DoseRecord> get overdue {
    final yesterday = Date.today().subtract(_day);
    final week = Date.today().subtract(const Duration(days: _daysOpen));
    final last = lastDateUntil(yesterday);
    return between(last != null && last.isBefore(week) ? last : week, yesterday)
        .where((it) => it.isOverdue)
        .toList();
  }

  DoseRecord? doseFor(DateTime taken) {
    final date = taken.toDate;
    if (_isAsNeededOn(date)) return null;
    final doses = between(date, date).where((it) => !it.isExtra);
    if (doses.isNotEmpty) {
      return minBy(
        doses.where((it) => it.state != DoseState.taken),
        (it) => it.dateTime.difference(taken).abs(),
      );
    }
    if (_isDynamicOn(date)) {
      return DoseRecord(
        schedule: regimen.schedule,
        date: date,
        due: regimen.doseOn(date),
        state: DoseState.open,
      );
    }
    final last = lastDateUntil(date);
    final dose = last == null ? null : doseAt(last, null);
    return dose?.state == DoseState.taken ? null : dose;
  }

  (List<MedicationIntake>, List<MedicationIntake>) _split(
    Iterable<MedicationIntake> intakes,
  ) {
    final extras = <MedicationIntake>[];
    final others = <MedicationIntake>[];
    for (final intake in intakes) {
      (_isExplicitExtra(intake) ? extras : others).add(intake);
    }
    return (extras, others);
  }

  bool _take(_Slot? slot, MedicationIntake intake) {
    if (slot == null || slot.intake != null) return false;
    slot.intake = intake;
    return true;
  }

  _Slot? _slotAt(Map<Date, List<_Slot>> slots, Date? date, TimeOfDay? time) =>
      slots[date]?.firstWhereOrNull((it) => it.due.time == time);

  void _markSkipped(Map<Date, List<_Slot>> slots) {
    final moved = <SkippedDose>[];
    for (final skipped in regimen.skippedDoses) {
      final slot = _slotAt(slots, skipped.date, skipped.time);
      if (slot == null) {
        moved.add(skipped);
      } else {
        slot.skipped = skipped;
      }
    }
    for (final skipped in moved) {
      (_newSlot(slots, skipped.date, skipped.time) ??
              _droppedSlot(slots, skipped.date, skipped.time))
          ?.skipped = skipped;
    }
  }

  _Slot? _nearestFree(List<_Slot>? slots, TimeOfDay? time) {
    final free = (slots ?? const <_Slot>[])
        .where((it) => it.intake == null && it.skipped == null);
    if (time == null) return free.firstOrNull;
    return minBy(free, (it) {
      if (it.due.time == null) return Duration.zero;
      return it.date
          .toDateTimeAt(it.due.time!)
          .difference(it.date.toDateTimeAt(time))
          .abs();
    });
  }

  _Slot? _movedSlot(Map<Date, List<_Slot>> slots, MedicationIntake intake) =>
      _slotAt(slots, intake.scheduledDate, intake.scheduledTime) == null
          ? _newSlot(slots, intake.scheduledDate, intake.scheduledTime)
          : null;

  _Slot? _newSlot(
    Map<Date, List<_Slot>> slots,
    Date? date,
    TimeOfDay? time,
  ) {
    final before = {
      for (final due in _oldDoses(date, time)) due.time,
    };
    return _nearestFree(
      slots[date]?.where((it) => !before.contains(it.due.time)).toList(),
      time,
    );
  }

  List<DueDose> _oldDoses(Date? date, TimeOfDay? time) {
    if (date == null) return const [];
    for (final change in regimen.changes.reversed) {
      if (change.date.isAfter(date)) continue;
      final doses = regimen.dosesBefore(change, date);
      if (doses.any((it) => it.time == time)) return doses;
    }
    return const [];
  }

  _Slot? _unnamedSlot(Map<Date, List<_Slot>> slots, MedicationIntake intake) {
    if (_isAsNeededOn(intake.day)) return null;
    final day = _lastDay(slots, intake.day);
    final doses = slots[day];
    if (doses == null) return null;
    if (doses.first.due.time == null) return _nearestFree(doses, null);
    return intake.scheduledDate == null &&
            day == intake.day &&
            intake.day.isBeforeToday
        ? _nearestFree(
            doses, TimeOfDay.fromDateTime(intake.takenLocalDateTime!))
        : null;
  }

  _Slot? _slotBeforeChange(
    Map<Date, List<_Slot>> slots,
    MedicationIntake intake,
  ) {
    final date = intake.scheduledDate;
    return date == null
        ? null
        : _slotAt(slots, date, intake.scheduledTime) ??
            _droppedSlot(slots, date, intake.scheduledTime);
  }

  _Slot? _droppedSlot(
    Map<Date, List<_Slot>> slots,
    Date date,
    TimeOfDay? time,
  ) {
    if (_isAsNeededOn(date) || !regimen.changes.any((it) => it.date == date)) {
      return null;
    }
    final slot = _Slot(
      date,
      _oldDoses(date, time).firstWhereOrNull((it) => it.time == time) ??
          (time: time, dose: regimen.doseOn(date).dose, draw: null),
    );
    slots.putIfAbsent(date, () => []).add(slot);
    return slot;
  }

  Date? _lastDay(Map<Date, List<_Slot>> slots, Date from) {
    final first = slots.keys.firstOrNull;
    if (first == null) return null;
    for (var day = from; !day.isBefore(first); day = day.subtract(_day)) {
      if (slots.containsKey(day)) return day;
    }
    return null;
  }

  DoseRecord? _recordOf(_Slot slot) {
    final state = _stateOf(slot);
    if (state == null) return null;
    return DoseRecord(
      schedule: regimen.schedule,
      date: slot.date,
      due: slot.due,
      state: state,
      intake: slot.intake,
      skipped: slot.intake == null ? slot.skipped : null,
    );
  }

  DoseState? _stateOf(_Slot slot) {
    if (slot.intake != null) return DoseState.taken;
    if (slot.skipped case final skipped?) return skipped.state;
    final date = slot.date;
    if (date.isAfterToday) return DoseState.planned;
    if (date.isToday) return DoseState.open;
    if (regimen.ruleOn(date).scheduling
        case DynamicIntervalSchedule(:final intervalDays)) {
      final next = date.add(Duration(days: intervalDays));
      return regimen.isOver && !next.isAfterToday
          ? DoseState.missed
          : DoseState.open;
    }
    if (_createdOn case final created? when date.isBefore(created)) return null;
    if (regimen.wasStoppedAfter(date)) return DoseState.missed;
    if (date.daysAwayFromToday < _daysOpen) return DoseState.open;
    return nextDateFrom(date.add(_day))?.isAfterToday ?? false
        ? DoseState.open
        : DoseState.missed;
  }

  DoseRecord _extra(MedicationIntake intake) {
    final isAsNeeded = _isAsNeededOn(intake.day);
    return DoseRecord(
      schedule: regimen.schedule,
      date: intake.day,
      due: (
        time: TimeOfDay.fromDateTime(intake.takenLocalDateTime!),
        dose: intake.takenDose,
        draw: null,
      ),
      state: DoseState.taken,
      intake: intake,
      isExtra: !isAsNeeded,
      isAsNeeded: isAsNeeded,
      counts: !isAsNeeded && (regimen.extraDoses[intake.id] ?? false),
    );
  }
}

/// @agent claude-opus-5-6
class _Slot {
  final Date date;
  final DueDose due;
  MedicationIntake? intake;
  SkippedDose? skipped;

  _Slot(this.date, this.due);
}
