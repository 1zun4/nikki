// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/stock.dart';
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
import 'package:mona/i18n/helpers/stock_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/util/ids.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// @agent claude-opus-5-6
int _notificationIdFor(PlannedNotification plan) {
  final PlannedNotification(:schedule, :dateTime, :startsPhase) = plan;
  final key = '${schedule.id}/${dateTime.millisecondsSinceEpoch}';
  return idFor('notification', startsPhase == null ? key : '$key/phase') &
      0x7fffffff;
}

/// @agent claude-opus-5-6
class PersonReminders {
  final NotificationPlanner planner;
  final PreferencesService preferences;
  final ScheduleStateProvider? states;
  final Draw? Function(MedicationSchedule schedule, Decimal dose)? drawOf;
  final String? name;

  const PersonReminders(
    this.planner,
    this.preferences, {
    this.states,
    this.drawOf,
    this.name,
  });

  List<List<PlannedNotification>> plansPerSchedule(int maxScheduled) =>
      _inOwnDay(
        () => planner.plansPerSchedule(maxScheduled: maxScheduled),
      );

  T _inOwnDay<T>(T Function() body) =>
      withDayStart(preferences.logicalDayStartMinutesRaw, body);

  String titled(String title) => name == null ? title : '$name: $title';
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class NotificationScheduler {
  static int get maxScheduled => isIOS ? 64 : 200;
  static const _plannedAnewAtStart = 60;
  static const _stockRemindersKey = 'stock_reminders';

  final PreferencesService preferencesService;
  final List<PersonReminders> Function() people;
  final List<StockNotice> Function()? stockNotices;

  Future<void>? _inFlight;
  String? _queuedLocale;
  bool _hasPlanned = false;

  NotificationScheduler(
    this.preferencesService,
    this.people, {
    this.stockNotices,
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
      if (stockNotices != null) {
        await _rememberStockReminders(await _shownStockReminders());
      }
      return;
    }

    final mode = await service.scheduleMode();
    final desired = {
      for (final it in await _stockReminders(service, mode, localeName))
        it.id: it,
    };
    final left = maxScheduled - desired.length;
    final ownerOf = <int, PersonReminders>{};
    final plansPerSchedule = <List<PlannedNotification>>[];
    for (final person in people()) {
      for (final plans in person.plansPerSchedule(left)) {
        if (plans.isEmpty) continue;
        ownerOf[plans.first.schedule.id] = person;
        plansPerSchedule.add(plans);
      }
    }
    final plans =
        NotificationPlanner.inRounds(plansPerSchedule, maxScheduled: left);
    final reminders = groupBy(plans, (plan) {
      final person = ownerOf[plan.schedule.id]!;
      return _canQuickTake(person, plan) ? (person, plan.dateTime) : plan;
    });
    for (final together in reminders.values) {
      final plan = together.first;
      final person = ownerOf[plan.schedule.id]!;
      final id = _notificationIdFor(plan);
      final canQuickTake = _canQuickTake(person, plan);
      final isAlone = together.length == 1;
      final title = person.titled(
        t.notificationMedicationReminderTitle(
          scheduleName: together.map((it) => it.schedule.name).join(', '),
        ),
      );
      final (body, doses) = person._inOwnDay(
        () => (
          isAlone
              ? _body(person, plan, localeName)
              : _bodyOfAll(person, together, localeName),
          [for (final it in together) _doseOf(it)],
        ),
      );
      final (scheduleId: _, :date, :time) = doses.first;
      final others = doses.skip(1).toList();
      final justTakenLabel = canQuickTake
          ? isAlone
              ? t.justTaken
              : t.allTaken
          : null;
      final skipLabel = plan.startsPhase == null
          ? isAlone
              ? t.skipDose
              : t.skipAll
          : null;
      final payload = service.encodePayload(
        scheduleId: plan.schedule.id,
        scheduledTime: plan.dateTime,
        scheduledDate: date,
        slotTime: time,
        together: others,
        showJustTakenAction: canQuickTake,
        justTakenLabel: justTakenLabel,
        skipLabel: skipLabel,
        isAnnouncement: plan.startsPhase != null,
        androidScheduleMode: mode,
      );
      desired[id] = _DesiredNotification(
        id: id,
        dateTime: plan.dateTime,
        scheduleId: plan.schedule.id,
        isAnnouncement: plan.startsPhase != null,
        title: title,
        body: body,
        scheduledDate: date!,
        slotTime: time,
        together: others,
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
        .sortedBy((it) => it.dateTime)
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
        scheduleId: item.scheduleId,
        stockId: item.stockId,
        title: item.title,
        body: item.body,
        scheduledTime: item.dateTime,
        scheduledDate: item.scheduledDate,
        slotTime: item.slotTime,
        together: item.together,
        showJustTakenAction: item.showJustTakenAction,
        justTakenLabel: item.justTakenLabel,
        skipLabel: item.skipLabel,
        isAnnouncement: item.isAnnouncement,
        androidScheduleMode: mode,
      );
    }
    _hasPlanned = true;
  }

  bool _canQuickTake(PersonReminders person, PlannedNotification plan) =>
      plan.startsPhase == null &&
      ((person.states?.stateOf(plan.schedule.id)?.reminderOnly ?? false) ||
          MedicationIntakeManager.routeAllowsQuickTake(
            plan.schedule.administrationRoute,
          ));

  RemindedDose _doseOf(PlannedNotification plan) => (
        scheduleId: plan.schedule.id,
        date: plan.scheduledDate ?? plan.dateTime.toDate,
        time: plan.schedule.scheduling.hasSlots
            ? (plan.scheduledTime ?? TimeOfDay.fromDateTime(plan.dateTime))
            : null,
      );

  Future<List<_DesiredNotification>> _stockReminders(
    NotificationService service,
    AndroidScheduleMode mode,
    String localeName,
  ) async {
    final notices = stockNotices?.call();
    if (notices == null) return const [];
    final people = {
      for (final it in this.people()) it.preferences.person: it,
    };
    final shown = await _shownStockReminders();
    final daysBefore = preferencesService.stockLimits.daysBefore;
    if (daysBefore == null) {
      await _rememberStockReminders(shown);
      return const [];
    }
    final now = clock.now();
    final past = <String, DateTime>{};
    final coming = <String, _DesiredNotification>{};
    for (final notice in notices) {
      for (final MapEntry(:key, value: date) in notice.reminders.entries) {
        final time = _reminderTime(date, daysBefore, shown[key], now);
        if (time == null) continue;
        if (!time.isAfter(now)) {
          past[key] = time;
          continue;
        }
        coming[key] = _DesiredNotification(
          id: idFor('notification', key) & 0x7fffffff,
          dateTime: time,
          stockId: notice.part.id,
          isAnnouncement: true,
          title: people[notice.part.owner]?.titled(notice.part.localizedName) ??
              notice.part.localizedName,
          body: key == notice.runOutKey
              ? notice.localizedRunOut(localeName)!
              : notice.part.localizedDue(localeName)!,
          scheduledDate: time.toDate,
          payload: service.encodePayload(
            scheduleId: null,
            stockId: notice.part.id,
            scheduledTime: time,
            scheduledDate: time.toDate,
            isAnnouncement: true,
            androidScheduleMode: mode,
          ),
        );
      }
    }
    final soonest = coming.entries
        .sortedBy((it) => it.value.dateTime)
        .take(maxScheduled ~/ 4);
    await _rememberStockReminders({
      ...past,
      for (final MapEntry(:key, value: it) in soonest) key: it.dateTime,
    });
    return [for (final it in soonest) it.value];
  }

  DateTime? _reminderTime(
    Date date,
    int daysBefore,
    DateTime? shown,
    DateTime now,
  ) {
    DateTime at(Date day) => DateTime(day.year, day.month, day.day, 10);
    final firstDay = date.subtract(Duration(days: daysBefore));
    if (shown != null &&
        firstDay.isBefore(shown.toDate.add(Duration(days: daysBefore)))) {
      return shown;
    }
    final planned = at(firstDay);
    if (planned.isAfter(now)) return planned;
    final next = DateTime(
        now.year, now.month, now.hour < 10 ? now.day : now.day + 1, 10);
    return next.isAfter(at(date)) ? null : next;
  }

  Future<Map<String, DateTime>> _shownStockReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final planned = jsonDecode(prefs.getString(_stockRemindersKey) ?? '{}')
        as Map<String, Object?>;
    final now = clock.now();
    return {
      for (final MapEntry(:key, value: raw) in planned.entries)
        if (DateTime.tryParse('$raw')?.toLocal() case final time?
            when !time.isAfter(now))
          key: time,
    };
  }

  Future<void> _rememberStockReminders(Map<String, DateTime> times) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _stockRemindersKey,
      jsonEncode({
        for (final MapEntry(:key, value: time) in times.entries)
          key: time.toUtc().toIso8601String(),
      }),
    );
  }

  bool _isPending(
    PendingNotificationRequest? pending,
    _DesiredNotification desired,
  ) =>
      pending != null &&
      pending.title == desired.title &&
      pending.body == desired.body &&
      pending.payload == desired.payload;

  String _body(
    PersonReminders person,
    PlannedNotification plan,
    String localeName,
  ) {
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
    return [base, ..._detailsOf(person, plan)].join(' • ');
  }

  String _bodyOfAll(
    PersonReminders person,
    List<PlannedNotification> plans,
    String localeName,
  ) =>
      [
        t.notificationMedicationReminderBodyTime(
          time: DateFormat.Hm(localeName).format(plans.first.dateTime),
        ),
        for (final plan in plans)
          if (_detailsOf(person, plan) case final details
              when details.isNotEmpty)
            '${plan.schedule.name}: ${details.join(', ')}',
      ].join(' • ');

  List<String> _detailsOf(PersonReminders person, PlannedNotification plan) {
    final schedule = plan.schedule;
    final mealTiming = person.states?.mealTimingOf(schedule.id);
    return [
      if (schedule.scheduling is DatedSchedule && plan.dose != Decimal.zero)
        schedule.molecule.localizedAmount(plan.dose!, schedule.dosingBasis),
      if (person.drawOf?.call(schedule, plan.dose ?? schedule.dose)
          case final draw?)
        draw.localizedHint,
      if (mealTiming != null) mealTiming.localizedName,
    ];
  }
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class _DesiredNotification {
  final int id;
  final DateTime dateTime;
  final int? scheduleId;
  final int? stockId;
  final bool isAnnouncement;
  final String title;
  final String body;
  final Date scheduledDate;
  final TimeOfDay? slotTime;
  final List<RemindedDose> together;
  final bool showJustTakenAction;
  final String? justTakenLabel;
  final String? skipLabel;
  final String payload;

  const _DesiredNotification({
    required this.id,
    required this.dateTime,
    this.scheduleId,
    this.stockId,
    required this.isAnnouncement,
    required this.title,
    required this.body,
    required this.scheduledDate,
    this.slotTime,
    this.together = const [],
    this.showJustTakenAction = false,
    this.justTakenLabel,
    this.skipLabel,
    required this.payload,
  });
}
