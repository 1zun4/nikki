// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/planned_notification.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/distribution.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/helpers/schedule_state_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/ids.dart';

/// @agent claude-opus-5-6
int _notificationIdFor(PlannedNotification plan) {
  final PlannedNotification(:schedule, :dateTime, :startsPhase) = plan;
  final key = '${schedule.id}/${dateTime.millisecondsSinceEpoch}';
  return idFor('notification', startsPhase == null ? key : '$key/phase') &
      0x7fffffff;
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class NotificationScheduler {
  static int get maxScheduled => isIOS ? 64 : 200;
  static const _plannedAnewAtStart = 60;

  final NotificationPlanner planner;
  final PreferencesService preferencesService;
  final ScheduleStateProvider? scheduleStateProvider;
  final Draw? Function(MedicationSchedule schedule, Decimal dose)? drawOf;

  Future<void>? _inFlight;
  String? _queuedLocale;
  bool _hasPlanned = false;

  NotificationScheduler(
    this.planner,
    this.preferencesService, {
    this.scheduleStateProvider,
    this.drawOf,
  });

  Future<void> regenerateAll(String localeName) {
    _queuedLocale = localeName;
    _inFlight ??= _runQueue();
    return _inFlight!;
  }

  Future<void> _runQueue() async {
    try {
      while (_queuedLocale != null) {
        final locale = _queuedLocale!;
        _queuedLocale = null;
        await withClock(
          Clock.fixed(clock.now()),
          () => _regenerateOnce(locale),
        );
      }
    } finally {
      _inFlight = null;
    }
  }

  Future<void> _regenerateOnce(String localeName) async {
    final service = NotificationService();
    await service.triggerPastPendingNotifications();
    final pending = await service.pendingNotifications();

    if (!preferencesService.notificationsEnabled) {
      if (pending.isNotEmpty) {
        await service.cancelAllPendingNotifications();
      }
      return;
    }

    final mode = await service.scheduleMode();
    final plans = planner.planNotifications(maxScheduled: maxScheduled);
    final desired = <int, _DesiredNotification>{};
    for (final plan in plans) {
      final id = _notificationIdFor(plan);
      final canQuickTake = plan.startsPhase == null &&
          ((scheduleStateProvider?.stateOf(plan.schedule.id)?.reminderOnly ??
                  false) ||
              MedicationIntakeManager.routeAllowsQuickTake(
                plan.schedule.administrationRoute,
              ));
      final title = t.notificationMedicationReminderTitle(
        scheduleName: plan.schedule.name,
      );
      final body = _body(plan, localeName);
      final scheduledDate = plan.scheduledDate ?? plan.dateTime.toDate;
      final slotTime = plan.schedule.scheduling.hasSlots
          ? (plan.scheduledTime ?? TimeOfDay.fromDateTime(plan.dateTime))
          : null;
      final justTakenLabel = canQuickTake ? t.justTaken : null;
      final skipLabel = plan.startsPhase == null ? t.skipDose : null;
      final payload = service.encodePayload(
        scheduleId: plan.schedule.id,
        scheduledTime: plan.dateTime,
        scheduledDate: scheduledDate,
        slotTime: slotTime,
        showJustTakenAction: canQuickTake,
        justTakenLabel: justTakenLabel,
        skipLabel: skipLabel,
        isAnnouncement: plan.startsPhase != null,
        androidScheduleMode: mode,
      );
      desired[id] = _DesiredNotification(
        id: id,
        plan: plan,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        slotTime: slotTime,
        showJustTakenAction: canQuickTake,
        justTakenLabel: justTakenLabel,
        skipLabel: skipLabel,
        payload: payload,
      );
    }

    final pendingById = {
      for (final request in pending) request.id: request,
    };

    for (final request in pending) {
      if (!desired.containsKey(request.id)) await service.cancel(request.id);
    }

    final soonest = desired.values
        .sortedBy((it) => it.plan.dateTime)
        .take(_hasPlanned ? 0 : _plannedAnewAtStart)
        .toSet();
    final toSchedule = [
      for (final entry in desired.values)
        if (soonest.contains(entry) ||
            !_isPending(pendingById[entry.id], entry))
          entry,
    ];
    for (final item in toSchedule) {
      await service.scheduleNotification(
        id: item.id,
        scheduleId: item.plan.schedule.id,
        title: item.title,
        body: item.body,
        scheduledTime: item.plan.dateTime,
        scheduledDate: item.scheduledDate,
        slotTime: item.slotTime,
        showJustTakenAction: item.showJustTakenAction,
        justTakenLabel: item.justTakenLabel,
        skipLabel: item.skipLabel,
        isAnnouncement: item.plan.startsPhase != null,
        androidScheduleMode: mode,
      );
    }
    _hasPlanned = true;
  }

  bool _isPending(
    PendingNotificationRequest? pending,
    _DesiredNotification desired,
  ) =>
      pending != null &&
      pending.title == desired.title &&
      pending.body == desired.body &&
      pending.payload == desired.payload;

  String _body(PlannedNotification plan, String localeName) {
    final schedule = plan.schedule;
    if (plan.startsPhase case final phase?) {
      return t.phaseStarts(
        date: DateFormat.MMMMEEEEd(localeName)
            .format(plan.scheduledDate!.toDateTime()),
        phase: phase.localizedFor(schedule),
      );
    }
    final base = switch (schedule.scheduling) {
      DailySchedule() ||
      DatedSchedule() =>
        t.notificationMedicationReminderBodyTime(
          time: DateFormat.Hm(localeName).format(plan.dateTime),
        ),
      WeeklySchedule() => t.notificationMedicationReminderBodyWeekday(
          weekday: DateFormat.EEEE(localeName).format(plan.dateTime),
        ),
      IntervalDaysSchedule() ||
      DynamicIntervalSchedule() ||
      MonthlySchedule() ||
      AsNeededSchedule() =>
        t.notificationMedicationReminderBodyDate(
          date: DateFormat.MMMMd(localeName).format(plan.dateTime),
        ),
    };
    final mealTiming = scheduleStateProvider?.mealTimingOf(schedule.id);
    return [
      base,
      if (schedule.scheduling is DatedSchedule && plan.dose != Decimal.zero)
        schedule.molecule.localizedAmount(plan.dose!, schedule.dosingBasis),
      if (drawOf?.call(schedule, plan.dose ?? schedule.dose) case final draw?)
        t.drawAmount(draw: draw.localized()),
      if (mealTiming != null) mealTiming.localizedName,
    ].join(' • ');
  }
}

/// @agent gemini-4-neon
class _DesiredNotification {
  final int id;
  final PlannedNotification plan;
  final String title;
  final String body;
  final Date scheduledDate;
  final TimeOfDay? slotTime;
  final bool showJustTakenAction;
  final String? justTakenLabel;
  final String? skipLabel;
  final String payload;

  const _DesiredNotification({
    required this.id,
    required this.plan,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.slotTime,
    required this.showJustTakenAction,
    required this.justTakenLabel,
    required this.skipLabel,
    required this.payload,
  });
}
