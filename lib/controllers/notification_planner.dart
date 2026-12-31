// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/planned_notification.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';

/// @agent claude-opus-5-6
class NotificationPlanner {
  final MedicationIntakeProvider _medicationIntakeProvider;
  final MedicationScheduleProvider _medicationScheduleProvider;
  final Regimen Function(MedicationSchedule schedule) _regimenOf;

  const NotificationPlanner(
      this._medicationIntakeProvider, this._medicationScheduleProvider,
      [this._regimenOf = Regimen.new]);

  List<PlannedNotification> planNotifications({required int maxScheduled}) {
    final plansPerSchedule = [
      for (final schedule in _medicationScheduleProvider.schedules)
        if (_regimenOf(schedule) case final regimen
            when schedule.scheduling.isNotifiable &&
                regimen.status == RegimenStatus.active)
          _plansForSchedule(
                  regimen, maxScheduled + 1) // + 1 in case today is dropped
              .where((plan) => !(regimen.state.endDate
                      ?.isBefore(plan.scheduledDate ?? plan.dateTime.toDate) ??
                  false))
              .toList(),
    ];

    final plans = <PlannedNotification>[];
    for (int round = 0; plans.length < maxScheduled; round++) {
      final roundPlans = [
        for (final schedulePlans in plansPerSchedule)
          if (round < schedulePlans.length) schedulePlans[round],
      ];
      if (roundPlans.isEmpty) break;

      plans.addAll(roundPlans.take(maxScheduled - plans.length));
    }

    return plans;
  }

  List<PlannedNotification> _plansForSchedule(Regimen regimen, int daysAhead) {
    final schedule = regimen.schedule;
    return switch (schedule.scheduling) {
      IntervalDaysSchedule scheduling =>
        _intervalPlans(schedule, scheduling, daysAhead),
      DynamicIntervalSchedule scheduling =>
        _dynamicIntervalPlans(schedule, scheduling),
      DailySchedule() || DatedSchedule() => _timedPlans(regimen, daysAhead),
      WeeklySchedule scheduling =>
        _weeklyPlans(schedule, scheduling, daysAhead),
      MonthlySchedule scheduling =>
        _monthlyPlans(schedule, scheduling, daysAhead),
      AsNeededSchedule _ => [],
    };
  }

  List<PlannedNotification> _intervalPlans(
    MedicationSchedule schedule,
    IntervalDaysSchedule scheduling,
    int days,
  ) {
    final now = clock.now();
    final lastTaken = _medicationIntakeProvider
        .getLastIntakeLocalDateForSchedule(schedule.id);
    final takenToday = lastTaken != null && !lastTaken.isBefore(Date.today());
    final dates = scheduling.getNextDates(schedule.startDate, days);

    final plans = <PlannedNotification>[];
    for (final date in dates) {
      if (date.isToday && takenToday) continue;

      for (final time in scheduling.notificationTimes) {
        final dateTime = date.toDateTimeAt(time);
        if (!dateTime.isAfter(now)) continue;
        plans.add(
          PlannedNotification(
            schedule,
            dateTime: dateTime,
            scheduledDate: date,
          ),
        );
      }
    }

    return plans;
  }

  List<PlannedNotification> _dynamicIntervalPlans(
    MedicationSchedule schedule,
    DynamicIntervalSchedule scheduling,
  ) {
    final now = clock.now();
    final lastTaken = _medicationIntakeProvider
        .getLastIntakeLocalDateForSchedule(schedule.id);
    final date = scheduling.intakeDate(schedule.startDate, lastTaken);

    final plans = <PlannedNotification>[];
    for (final time in scheduling.notificationTimes) {
      final dateTime = date.toDateTimeAt(time);
      if (!dateTime.isAfter(now)) continue;
      plans.add(PlannedNotification(schedule, dateTime: dateTime));
    }

    return plans;
  }

  List<PlannedNotification> _monthlyPlans(
    MedicationSchedule schedule,
    MonthlySchedule scheduling,
    int count,
  ) {
    final now = clock.now();
    final lastTaken = _medicationIntakeProvider
        .getLastIntakeLocalDateForSchedule(schedule.id);
    final takenToday = lastTaken != null && !lastTaken.isBefore(Date.today());
    final dates = scheduling.getNextDates(schedule.startDate, count);

    final plans = <PlannedNotification>[];
    for (final date in dates) {
      if (date.isToday && takenToday) continue;

      for (final time in scheduling.notificationTimes) {
        final dateTime = date.toDateTimeAt(time);
        if (!dateTime.isAfter(now)) continue;
        plans.add(
          PlannedNotification(
            schedule,
            dateTime: dateTime,
            scheduledDate: date,
          ),
        );
      }
    }

    return plans;
  }

  List<PlannedNotification> _timedPlans(Regimen regimen, int days) {
    final schedule = regimen.schedule;
    final today = Date.today();
    final now = clock.now();
    final takenTimesToday = {
      for (final intake in _medicationIntakeProvider
          .getIntakesForSchedulePlannedOn(schedule.id, today))
        intake.scheduledTime,
    };
    final first =
        schedule.startDate.isAfter(today) ? schedule.startDate : today;

    return [
      for (var i = 0; i < days; i++)
        if (first.add(Duration(days: i)) case final date) ...[
          for (final due in regimen.dosesOn(date))
            if (date.toDateTimeAt(due.time!) case final dateTime
                when dateTime.isAfter(now) &&
                    !(date == today && takenTimesToday.contains(due.time)))
              PlannedNotification(
                schedule,
                dateTime: dateTime,
                scheduledDate: date,
                scheduledTime: due.time,
                dose: due.dose,
              ),
          if (_phaseChange(regimen, date) case final change?
              when change.dateTime.isAfter(now))
            change,
        ],
    ];
  }

  PlannedNotification? _phaseChange(Regimen regimen, Date date) {
    final tomorrow = date.add(const Duration(days: 1));
    final before = regimen.phasesOn(date);
    final after = regimen.phasesOn(tomorrow);
    if (before.isEmpty) return null;
    final starting = after.whereNotIndexed(
        (index, phase) => index < before.length && before[index] == phase);
    if (starting.isEmpty) return null;
    final time = regimen.dosesOn(date).firstOrNull?.time ??
        regimen.schedule.scheduling.slotTimes.first;
    return PlannedNotification(
      regimen.schedule,
      dateTime: date.toDateTimeAt(time),
      scheduledDate: tomorrow,
      startsPhase: starting.first,
    );
  }

  List<PlannedNotification> _weeklyPlans(
    MedicationSchedule schedule,
    WeeklySchedule scheduling,
    int days,
  ) {
    final today = Date.today();
    final now = clock.now();
    final takenToday = _medicationIntakeProvider
        .getIntakesForScheduleTakenOn(schedule.id, today)
        .isNotEmpty;
    final dates = scheduling.getNextDates(schedule.startDate, days);

    final plans = <PlannedNotification>[];
    for (final date in dates) {
      if (date.isToday && takenToday) continue;

      for (final time in scheduling.notificationTimes) {
        final dateTime = date.toDateTimeAt(time);
        if (!dateTime.isAfter(now)) continue;
        plans.add(
          PlannedNotification(
            schedule,
            dateTime: dateTime,
            scheduledDate: date,
          ),
        );
      }
    }

    return plans;
  }
}
