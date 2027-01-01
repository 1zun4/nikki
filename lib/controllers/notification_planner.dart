// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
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

  List<List<PlannedNotification>> plansPerSchedule(
          {required int maxScheduled}) =>
      [
        for (final schedule in _medicationScheduleProvider.schedules)
          if (_regimenOf(schedule) case final regimen
              when schedule.scheduling.isNotifiable &&
                  regimen.status == RegimenStatus.active)
            _plansForSchedule(
                    regimen, maxScheduled + 1) // + 1 in case today is dropped
                .where(_isNeeded(regimen))
                .toList(),
      ];

  List<PlannedNotification> planNotifications({required int maxScheduled}) =>
      inRounds(plansPerSchedule(maxScheduled: maxScheduled),
          maxScheduled: maxScheduled);

  static List<PlannedNotification> inRounds(
    List<List<PlannedNotification>> plansPerSchedule, {
    required int maxScheduled,
  }) {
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

  DoseHistory _historyOf(Regimen regimen) => DoseHistory(
        regimen,
        _medicationIntakeProvider
            .getTakenIntakesDescForSchedule(regimen.schedule.id),
      );

  bool Function(PlannedNotification plan) _isNeeded(Regimen regimen) {
    final answered = _historyOf(regimen).answeredFrom(Date.today());
    final endDate = regimen.state.endDate;
    return (plan) {
      final date = plan.scheduledDate ?? plan.dateTime.toDate;
      if (endDate?.isBefore(date) ?? false) return false;
      return plan.startsPhase != null ||
          !answered.contains((date, plan.scheduledTime));
    };
  }

  List<PlannedNotification> _plansForSchedule(Regimen regimen, int daysAhead) {
    final schedule = regimen.schedule;
    return switch (schedule.scheduling) {
      IntervalDaysSchedule scheduling =>
        _intervalPlans(schedule, scheduling, daysAhead),
      DynamicIntervalSchedule scheduling =>
        _dynamicIntervalPlans(regimen, scheduling),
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
    final dates = scheduling.getNextDates(schedule.startDate, days);

    final plans = <PlannedNotification>[];
    for (final date in dates) {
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
    Regimen regimen,
    DynamicIntervalSchedule scheduling,
  ) {
    final schedule = regimen.schedule;
    final now = clock.now();
    final date = _historyOf(regimen).nextDynamicDate;
    if (date == null) return const [];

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
    final dates = scheduling.getNextDates(schedule.startDate, count);

    final plans = <PlannedNotification>[];
    for (final date in dates) {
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
    final first =
        schedule.startDate.isAfter(today) ? schedule.startDate : today;
    final next = regimen.nextDateFrom(today);
    final dates = {
      for (var i = 0; i < days; i++) first.add(Duration(days: i)),
      if (next != null && !next.isBefore(first.add(Duration(days: days))))
        for (var i = -1; i < days; i++) next.add(Duration(days: i)),
    };

    return [
      for (final date in dates) ...[
        for (final due in regimen.dosesOn(date))
          if (date.toDateTimeAt(due.time!) case final dateTime
              when dateTime.isAfter(now))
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
    final now = clock.now();
    final dates = scheduling.getNextDates(schedule.startDate, days);

    final plans = <PlannedNotification>[];
    for (final date in dates) {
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
