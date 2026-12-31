import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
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
import 'package:sqflite/sqflite.dart';

import 'support/helpers.dart';

const _moleculeField = ValueKey('moleculeField');
const _compoundSearch = ValueKey('compoundSearch');
const _newScheduleAmount = ValueKey('newScheduleAmount');
const _newScheduleNext = ValueKey('newScheduleNext');
const _newScheduleSave = ValueKey('newScheduleSave');
const _addNotificationTile = ValueKey('addNotificationTile');
const _mealWith = ValueKey('mealTiming_withMeal');
const _settingsCompoundsTile = ValueKey('settingsCompoundsTile');
const _addMultiNutrientTablet = ValueKey('addMultiNutrientTablet');
const _tabletName = ValueKey('tabletName');
const _tabletFormSave = ValueKey('tabletFormSave');

/// @agent gemini-4-neon
Future<void> _ensureNotificationPermission(PatrolIntegrationTester $) async {
  final service = NotificationService();
  if (!service.isInitialized) {
    await service.initialize();
  }
  final future = service.requestNotificationPermission();
  if (await $.platform.mobile.isPermissionDialogVisible(
    timeout: const Duration(seconds: 3),
  )) {
    await $.platform.mobile.grantPermissionWhenInUse();
  }
  await future;
}

/// @agent gemini-4-neon
Future<void> _tapNotificationJustTaken(PatrolIntegrationTester $) async {
  await $.platform.mobile.openNotifications();
  await $.platform.android.tap(
    AndroidSelector(text: 'Just taken'),
    timeout: const Duration(seconds: 10),
  );
  await $.platform.mobile.closeNotifications();
}

/// @agent gemini-4-neon
void main() {
  patrolTest(
      'creates vitamin D3 with a meal, shows its fact and source, logs via trailing button and undoes',
      ($) async {
    await $.launchApp();
    await $.openSchedules();

    await $(Symbols.add_rounded).tap();
    await $(_moleculeField).tap();
    await $(_compoundSearch).enterText('Colecalciferol');
    await $(ListTile).containing('Vitamin D3').tap();

    await $(_newScheduleAmount).enterText('2000');
    await $(_newScheduleNext).tap();

    await $(_addNotificationTile).tap();
    await $('OK').tap();

    await $(_mealWith).scrollTo().tap();

    await $('Vitamin D3 and fat (peak)').scrollTo().tap();
    await $('Study, 50 healthy older adults').scrollTo().tap();
    await $(find.textContaining('PubMed 25441954')).scrollTo();

    await $(_newScheduleSave).tap();
    await $('Schedules').waitUntilVisible();
    await $('Vitamin D3').waitUntilVisible();

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(Symbols.settings_rounded).waitUntilVisible();

    await $(find.textContaining('2000 IU')).waitUntilVisible();
    expect($(find.textContaining('With a meal')), findsOneWidget);

    await $(find.byTooltip('Enter Vitamin D3 as taken')).tap();
    await $('Undo').waitUntilVisible();
    expect($('Taken'), findsOneWidget);

    await $('Undo').tap();
    await $(find.textContaining('2000 IU')).waitUntilVisible();
    expect($('Taken'), findsNothing);
  });

  patrolTest(
      'creates an A-Z tablet via EU label list, sees multivitamin fact and logs 1 piece',
      ($) async {
    await $.launchApp();
    await $(Symbols.settings_rounded).tap();
    await $(_settingsCompoundsTile).scrollTo().tap();

    await $(_addMultiNutrientTablet).tap();
    await $(_tabletName).enterText('Daily A-Z');
    await $(const ValueKey('euRow_vitamin a')).enterText('800');
    await $(const ValueKey('euRow_vitamin d3')).enterText('20');
    await $(const ValueKey('euRow_biotin')).scrollTo().enterText('50');
    await $(const ValueKey('euRow_iron')).scrollTo().enterText('14');
    await $(_tabletFormSave).tap();

    await $(_addMultiNutrientTablet).waitUntilVisible();
    await $('Daily A-Z').waitUntilVisible();

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(const ValueKey('settingsSchedulesTile')).scrollTo().tap();

    await $(Symbols.add_rounded).tap();
    await $(_moleculeField).tap();
    await $(_compoundSearch).enterText('Daily A-Z');
    await $(ListTile).containing('Daily A-Z').tap();

    await $(DropdownButtonFormField<AdministrationRoute>).tap();
    await $('Oral').tap();
    await $(_newScheduleAmount).enterText('1');
    await $(_newScheduleNext).tap();

    await $(_addNotificationTile).tap();
    await $('OK').tap();
    await $('Multivitamin and meals').scrollTo();
    expect($('Iron and calcium'), findsNothing);
    await $(_newScheduleSave).tap();
    await $('Schedules').waitUntilVisible();
    await $('Daily A-Z').waitUntilVisible();

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(Symbols.settings_rounded).waitUntilVisible();

    await $(find.byTooltip('Enter Daily A-Z as taken')).tap();
    await $('Taken').waitUntilVisible();

    await $.openIntakes();
    await $(find.textContaining('1 piece • Daily A-Z')).waitUntilVisible();
  });

  patrolTest(
      'tapping Just taken on a real Android reminder works with app open and in background',
      ($) async {
    final db = await AppDatabase.getInstance().database;
    final today = Date.today();
    const openTime = TimeOfDay(hour: 8, minute: 0);
    const bgTime = TimeOfDay(hour: 14, minute: 0);
    final openSchedule = MedicationSchedule(
      id: 7601,
      name: 'Morning D3',
      dose: Decimal.parse('0.05'),
      molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
      startDate: today,
      scheduling: DailySchedule(intakeTimes: const [openTime]),
    );
    final bgSchedule = MedicationSchedule(
      id: 7602,
      name: 'Afternoon B12',
      dose: Decimal.parse('0.5'),
      molecule: const Molecule(name: 'vitamin b12', massUnit: 'mg'),
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
      startDate: today,
      scheduling: DailySchedule(intakeTimes: const [bgTime]),
    );
    await db.insert(
      'medication_schedules',
      openSchedule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.insert(
      'medication_schedules',
      bgSchedule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await $.launchApp();
    await _ensureNotificationPermission($);
    await $('Morning D3').waitUntilVisible();

    final service = NotificationService();
    await service.cancelAllNotifications();
    await service.showNotification(
      id: 9101,
      title: 'Time for Morning D3',
      body: 'Scheduled for 08:00',
      payload: service.encodePayload(
        scheduleId: openSchedule.id,
        scheduledTime: today.toDateTimeAt(openTime),
        scheduledDate: today,
        slotTime: openTime,
        showJustTakenAction: true,
        justTakenLabel: 'Just taken',
      ),
      showJustTakenAction: true,
      justTakenLabel: 'Just taken',
    );

    await _tapNotificationJustTaken($);
    await $('Taken').waitUntilVisible(timeout: const Duration(seconds: 15));

    await service.cancelAllNotifications();
    await service.showNotification(
      id: 9102,
      title: 'Time for Afternoon B12',
      body: 'Scheduled for 14:00',
      payload: service.encodePayload(
        scheduleId: bgSchedule.id,
        scheduledTime: today.toDateTimeAt(bgTime),
        scheduledDate: today,
        slotTime: bgTime,
        showJustTakenAction: true,
        justTakenLabel: 'Just taken',
      ),
      showJustTakenAction: true,
      justTakenLabel: 'Just taken',
    );

    await $.platform.mobile.pressHome();
    await _tapNotificationJustTaken($);
    await $.platform.mobile.openApp(appId: 'net.ccbluex.nikki');
    await $.pumpAndSettle();

    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (DateTime.now().isBefore(deadline)) {
      final rows = await db.query(
        'medication_intakes',
        where: 'scheduleId = ?',
        whereArgs: [bgSchedule.id],
      );
      if (rows.isNotEmpty) break;
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await $.pump();
    }
    final bgRows = await db.query(
      'medication_intakes',
      where: 'scheduleId = ?',
      whereArgs: [bgSchedule.id],
    );
    expect(bgRows, hasLength(1));
  });

  patrolTest(
      'tapping Just taken on a real Android reminder before cold launch drains on startup',
      ($) async {
    final db = await AppDatabase.getInstance().database;
    final today = Date.today();
    const slotTime = TimeOfDay(hour: 9, minute: 0);
    final schedule = MedicationSchedule(
      id: 7701,
      name: 'Cold D3',
      dose: Decimal.parse('0.05'),
      molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
      startDate: today,
      scheduling: DailySchedule(intakeTimes: const [slotTime]),
    );
    await db.insert(
      'medication_schedules',
      schedule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _ensureNotificationPermission($);
    final service = NotificationService();
    await service.cancelAllNotifications();
    await service.showNotification(
      id: 9201,
      title: 'Time for Cold D3',
      body: 'Scheduled for 09:00',
      payload: service.encodePayload(
        scheduleId: schedule.id,
        scheduledTime: today.toDateTimeAt(slotTime),
        scheduledDate: today,
        slotTime: slotTime,
        showJustTakenAction: true,
        justTakenLabel: 'Just taken',
      ),
      showJustTakenAction: true,
      justTakenLabel: 'Just taken',
    );

    await $.platform.mobile.pressHome();
    await _tapNotificationJustTaken($);

    const store = SharedPreferencesNoteStore();
    final noteDeadline = DateTime.now().add(const Duration(seconds: 10));
    var notes = <String, String>{};
    while (DateTime.now().isBefore(noteDeadline)) {
      notes = await store.readAll();
      if (notes.isNotEmpty) break;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    expect(notes, hasLength(1));
    expect(await db.query('medication_intakes'), isEmpty);

    await $.platform.mobile.openApp(appId: 'net.ccbluex.nikki');
    await $.launchApp();
    await $('Taken').waitUntilVisible(timeout: const Duration(seconds: 15));

    final rows = await db.query(
      'medication_intakes',
      where: 'scheduleId = ?',
      whereArgs: [schedule.id],
    );
    expect(rows, hasLength(1));
  });
}
