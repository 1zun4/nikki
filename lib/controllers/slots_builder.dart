// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:collection/collection.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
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

  List<IntakeSlot> intakeSlots() => [
        for (final schedule in _medicationScheduleProvider.schedules)
          if (_regimenOf(schedule) case final regimen
              when regimen.status == RegimenStatus.active)
            ...switch (schedule.scheduling) {
              final AsNeededSchedule scheduling =>
                _asNeeded(regimen, scheduling),
              _ => _due(regimen),
            },
      ];

  List<IntakeSlot> _due(Regimen regimen) {
    final intakes = _medicationIntakeProvider
        .getTakenIntakesDescForSchedule(regimen.schedule.id);
    final history = DoseHistory(regimen, intakes);
    final overdue = history.overdue;
    final waits = regimen.schedule.scheduling is DynamicIntervalSchedule &&
        overdue.isNotEmpty;
    final next = waits ? null : history.nextDateFrom(Date.today());
    return [
      if (next != null)
        for (final dose in history.between(next, next))
          if (!dose.isExtra)
            _slot(dose, _statusOf(dose, history, intakes.firstOrNull)),
      for (final dose in overdue) _slot(dose, ScheduleStatus.overdue),
    ];
  }

  ScheduleStatus _statusOf(
    DoseRecord dose,
    DoseHistory history,
    MedicationIntake? lastIntake,
  ) {
    if (dose.skipped != null) return ScheduleStatus.skipped;
    if (dose.date.isAfterToday) return ScheduleStatus.upcoming;
    if (dose.intake != null) return ScheduleStatus.taken;
    if (dose.due.time != null) return ScheduleStatus.today;

    final previous =
        history.lastDateUntil(dose.date.subtract(const Duration(days: 1)));
    if (previous == null) return ScheduleStatus.today;
    return switch (history.doseAt(previous, null)?.state) {
      DoseState.open || DoseState.missed => ScheduleStatus.todayOverdue,
      DoseState.taken when lastIntake!.takenLocalDate!.isAfter(previous) =>
        ScheduleStatus.todayEarly,
      _ => ScheduleStatus.today,
    };
  }

  IntakeSlot _slot(DoseRecord dose, ScheduleStatus status) => IntakeSlot(
        schedule: dose.schedule,
        time: dose.due.time,
        status: status,
        date: dose.date,
        intake: dose.intake,
        skipped: dose.skipped,
        dose: dose.due.dose,
        draw: dose.due.draw,
      );

  List<IntakeSlot> _asNeeded(Regimen regimen, AsNeededSchedule scheduling) {
    final schedule = regimen.schedule;
    final date = scheduling.nextDate(schedule.startDate);
    final due = regimen.doseOn(date);
    return [
      if (!(regimen.state.endDate?.isBefore(date) ?? false))
        IntakeSlot(
          schedule: schedule,
          status: scheduling.statusFor(startDate: schedule.startDate),
          date: date,
          dose: due.dose,
          draw: due.draw,
        ),
    ];
  }
}
