import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/helpers.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<void> _allowNotifications(PatrolIntegrationTester $) async {
  final service = NotificationService();
  await service.initialize();
  if (!await service.hasPermission()) {
    final request = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()!
        .requestNotificationsPermission();
    await $.platform.mobile.grantPermissionWhenInUse();
    await request;
  }
  await service.cancelAllNotifications();
  final preferences = await SharedPreferences.getInstance();
  await preferences.setBool('notifications_enabled', true);
}

/// @agent claude-opus-5-6
Future<void> _closeShade(PatrolIntegrationTester $) async {
  await $.platform.mobile.pressHome();
  await $.platform.mobile.openApp();
}

/// @agent claude-opus-5-6
Future<void> _tapJustTaken(
  PatrolIntegrationTester $, [
  String button = 'Just taken',
]) async {
  final plugin = FlutterLocalNotificationsPlugin();
  for (var i = 0;
      i < 240 && (await plugin.getActiveNotifications()).isEmpty;
      i++) {
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  await $.platform.mobile.openNotifications();
  await $.platform.android.tap(
    AndroidSelector(text: button),
    timeout: const Duration(seconds: 30),
  );
}

/// @agent claude-opus-5-6
Future<List<Map<String, Object?>>> _waitForDoses(
  PatrolIntegrationTester $,
  int count,
) async {
  final db = await AppDatabase.getInstance().database;
  for (var i = 0; i < 60; i++) {
    final rows = await db.query('medication_intakes', orderBy: 'id');
    if (rows.length >= count) break;
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  return db.query('medication_intakes', orderBy: 'id');
}

/// @agent claude-opus-5-6
Future<MedicationSchedule> _scheduleAt(
  int id,
  String name,
  DateTime time,
) async {
  final schedule = MedicationSchedule(
    id: id,
    name: name,
    dose: Decimal.parse('0.05'),
    molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
    administrationRoute: AdministrationRoute.oral,
    dosingBasis: DosingBasis.mass,
    startDate: Date.today(),
    scheduling: DailySchedule(intakeTimes: [TimeOfDay.fromDateTime(time)]),
  );
  final db = await AppDatabase.getInstance().database;
  await db.insert('medication_schedules', schedule.toMap());
  return schedule;
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
void main() {
  patrolTest(
      'a tap on Just taken in planned reminders logs with the app open and in the background',
      ($) async {
    await _allowNotifications($);
    final due = DateTime.now().add(const Duration(seconds: 80));
    await _scheduleAt(7601, 'Morning D3', due);
    final dueLater = due.add(const Duration(minutes: 1));
    await _scheduleAt(7602, 'Evening D3', dueLater);
    await $.launchApp();

    await _tapJustTaken($);
    expect(await _waitForDoses($, 1), hasLength(1));
    await _closeShade($);
    await $('Taken').waitUntilVisible();

    await $.platform.mobile.pressHome();
    await _tapJustTaken($);
    await _closeShade($);
    final doses = await _waitForDoses($, 2);

    for (final (schedule, slot) in [(7601, due), (7602, dueLater)]) {
      final dose = doses.singleWhere((it) => it['scheduleId'] == schedule);
      expect(dose['takenDose'], '0.05');
      expect(dose['scheduledTime'], '${slot.hour}:${slot.minute}');
    }
    expect(await const SharedPreferencesNoteStore().readAll(), isEmpty);
  });

  patrolTest('two things due at once are one reminder and one tap', ($) async {
    await _allowNotifications($);
    final due = DateTime.now().add(const Duration(seconds: 80));
    await _scheduleAt(7651, 'Breakfast D3', due);
    await _scheduleAt(7652, 'Breakfast K2', due);
    await $.launchApp();

    await _tapJustTaken($, 'All taken');
    final doses = await _waitForDoses($, 2);
    expect({for (final dose in doses) dose['scheduleId']}, {7651, 7652});
    await _closeShade($);
    await $('Taken').waitUntilVisible();
    expect(
      await FlutterLocalNotificationsPlugin().getActiveNotifications(),
      isEmpty,
    );
  });

  patrolTest(
      'a tap on Just taken before the app has started leaves a note that is taken in at the start',
      ($) async {
    await _allowNotifications($);
    final due = DateTime.now().add(const Duration(seconds: 70));
    final schedule = await _scheduleAt(7701, 'Cold D3', due);
    await NotificationService().scheduleNotification(
      id: 9201,
      scheduleId: schedule.id,
      title: 'Time for Cold D3',
      body: 'Scheduled for now',
      scheduledTime: due,
      scheduledDate: Date.today(),
      slotTime: TimeOfDay.fromDateTime(due),
      showJustTakenAction: true,
      justTakenLabel: 'Just taken',
    );

    await _tapJustTaken($);
    const store = SharedPreferencesNoteStore();
    for (var i = 0; i < 60 && (await store.readAll()).isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    expect(await store.readAll(), hasLength(1));
    final db = await AppDatabase.getInstance().database;
    expect(await db.query('medication_intakes'), isEmpty);
    await _closeShade($);

    await $.launchApp();
    await $('Taken').waitUntilVisible();

    expect(await _waitForDoses($, 1), hasLength(1));
    expect(await store.readAll(), isEmpty);
  });
}
