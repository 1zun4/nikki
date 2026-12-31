// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';

/// @agent claude-opus-5-6
class SlotsBuilder {
  final MedicationIntakeProvider _medicationIntakeProvider;
  final MedicationScheduleProvider _medicationScheduleProvider;
  final Regimen Function(MedicationSchedule schedule) _regimenOf;

  const SlotsBuilder(
      this._medicationIntakeProvider, this._medicationScheduleProvider,
      [this._regimenOf = Regimen.new]);

  List<IntakeSlot> intakeSlots() {
    return [
      for (final schedule in _medicationScheduleProvider.schedules)
        if (_regimenOf(schedule) case final regimen
            when regimen.status == RegimenStatus.active)
          ...switch (schedule.scheduling) {
            IntervalDaysSchedule scheduling => _once(
                regimen,
                _interval(schedule, scheduling),
                next: scheduling.nextDate(schedule.startDate),
              ),
            DynamicIntervalSchedule scheduling => _untilEnd(
                regimen,
                _dynamicInterval(schedule, scheduling),
              ),
            DailySchedule() || DatedSchedule() => _timed(regimen),
            WeeklySchedule scheduling => _once(
                regimen,
                _weekly(schedule, scheduling),
                next: scheduling.nextDate(schedule.startDate),
              ),
            MonthlySchedule scheduling => _once(
                regimen,
                _monthly(schedule, scheduling),
                next: scheduling.nextDate(schedule.startDate),
              ),
            AsNeededSchedule scheduling => _untilEnd(
                regimen,
                _asNeeded(schedule, scheduling),
              ),
          },
    ];
  }

  List<IntakeSlot> _once(Regimen regimen, IntakeSlot slot,
          {required Date next}) =>
      _untilEnd(
        regimen,
        slot.status == ScheduleStatus.overdue &&
                regimen.dosesOn(slot.date).isEmpty
            ? IntakeSlot(
                schedule: slot.schedule,
                status: ScheduleStatus.upcoming,
                date: next,
              )
            : slot,
      );

  List<IntakeSlot> _untilEnd(Regimen regimen, IntakeSlot slot) => [
        if (!(regimen.state.endDate?.isBefore(slot.date) ?? false))
          IntakeSlot(
            schedule: slot.schedule,
            status: slot.status,
            date: slot.date,
            intake: slot.intake,
            dose: regimen.state.reminderOnly ? Decimal.zero : null,
            draw: regimen.state.reminderOnly ? null : regimen.state.draw,
          ),
      ];

  IntakeSlot _interval(
    MedicationSchedule schedule,
    IntervalDaysSchedule scheduling,
  ) {
    final lastTaken = _medicationIntakeProvider
        .getLastIntakeLocalDateForSchedule(schedule.id);
    final lastIntake =
        _medicationIntakeProvider.getLastTakenIntakeForSchedule(schedule.id);

    final status = scheduling.statusFor(
      startDate: schedule.startDate,
      lastTaken: lastTaken,
    );
    return IntakeSlot(
      schedule: schedule,
      status: status,
      date: status == ScheduleStatus.overdue
          ? scheduling.previousDate(schedule.startDate)!
          : scheduling.nextDate(schedule.startDate),
      intake: status == ScheduleStatus.taken ? lastIntake : null,
    );
  }

  IntakeSlot _dynamicInterval(
    MedicationSchedule schedule,
    DynamicIntervalSchedule scheduling,
  ) {
    final lastTaken = _medicationIntakeProvider
        .getLastIntakeLocalDateForSchedule(schedule.id);
    final lastIntake =
        _medicationIntakeProvider.getLastTakenIntakeForSchedule(schedule.id);

    final status = scheduling.statusFor(
      startDate: schedule.startDate,
      lastTaken: lastTaken,
    );
    return IntakeSlot(
      schedule: schedule,
      status: status,
      date: scheduling.intakeDate(schedule.startDate, lastTaken),
      intake: status == ScheduleStatus.taken ? lastIntake : null,
    );
  }

  IntakeSlot _monthly(
    MedicationSchedule schedule,
    MonthlySchedule scheduling,
  ) {
    final lastTaken = _medicationIntakeProvider
        .getLastIntakeLocalDateForSchedule(schedule.id);
    final lastIntake =
        _medicationIntakeProvider.getLastTakenIntakeForSchedule(schedule.id);

    final status = scheduling.statusFor(
      startDate: schedule.startDate,
      lastTaken: lastTaken,
    );
    return IntakeSlot(
      schedule: schedule,
      status: status,
      date: status == ScheduleStatus.overdue
          ? scheduling.previousDate(schedule.startDate)!
          : scheduling.nextDate(schedule.startDate),
      intake: status == ScheduleStatus.taken ? lastIntake : null,
    );
  }

  List<IntakeSlot> _timed(Regimen regimen) {
    final today = Date.today();
    final date = regimen.nextDateFrom(today);
    final last = regimen.lastDateBefore(today);
    return [
      if (date != null)
        for (final due in regimen.dosesOn(date))
          if (_takenFor(regimen, date, due) case final intake)
            _slot(
              regimen,
              date,
              due,
              date.isAfterToday
                  ? ScheduleStatus.upcoming
                  : intake != null
                      ? ScheduleStatus.taken
                      : ScheduleStatus.today,
              intake: intake,
            ),
      if (last != null && !regimen.wasStoppedAfter(last))
        for (final due in regimen.dosesOn(last))
          if (due.time != null &&
              _takenFor(regimen, last, due) == null &&
              clock.now().isBefore(_replacedAt(regimen, due, last, date)))
            _slot(regimen, last, due, ScheduleStatus.overdue),
    ];
  }

  DateTime _replacedAt(Regimen regimen, DueDose due, Date last, Date? next) {
    final day = next ?? last.add(const Duration(days: 1));
    final doses = next == null ? [due] : regimen.dosesOn(next);
    final replacement =
        doses.firstWhereOrNull((it) => it.time == due.time) ?? doses.first;
    return day.toDateTimeAt(replacement.time!);
  }

  MedicationIntake? _takenFor(Regimen regimen, Date date, DueDose due) =>
      _medicationIntakeProvider
          .getIntakesForSchedulePlannedOn(regimen.schedule.id, date)
          .firstWhereOrNull((it) => it.scheduledTime == due.time);

  IntakeSlot _slot(
    Regimen regimen,
    Date date,
    DueDose due,
    ScheduleStatus status, {
    MedicationIntake? intake,
  }) =>
      IntakeSlot(
        schedule: regimen.schedule,
        time: due.time,
        status: status,
        date: date,
        intake: intake,
        dose: due.dose,
        draw: due.draw,
      );

  IntakeSlot _weekly(
    MedicationSchedule schedule,
    WeeklySchedule scheduling,
  ) {
    final lastTaken = _medicationIntakeProvider
        .getLastIntakeLocalDateForSchedule(schedule.id);
    final lastIntake =
        _medicationIntakeProvider.getLastTakenIntakeForSchedule(schedule.id);

    final status = scheduling.statusFor(
      startDate: schedule.startDate,
      date: Date.today(),
      lastTaken: lastTaken,
    );
    return IntakeSlot(
      schedule: schedule,
      status: status,
      date: status == ScheduleStatus.overdue
          ? scheduling.previousDate(schedule.startDate)!
          : scheduling.nextDate(schedule.startDate),
      intake: status == ScheduleStatus.taken ? lastIntake : null,
    );
  }

  IntakeSlot _asNeeded(
    MedicationSchedule schedule,
    AsNeededSchedule scheduling,
  ) {
    return IntakeSlot(
      schedule: schedule,
      status: scheduling.statusFor(startDate: schedule.startDate),
      date: scheduling.nextDate(schedule.startDate),
    );
  }
}
