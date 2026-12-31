import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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
import 'package:mona/ui/views/supplies/supply_item_card.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
Future<void> _tapJustTaken(PatrolIntegrationTester $) async {
  final plugin = FlutterLocalNotificationsPlugin();
  for (var i = 0;
      i < 240 && (await plugin.getActiveNotifications()).isEmpty;
      i++) {
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  await $.platform.mobile.openNotifications();
  await $.platform.android.tap(
    AndroidSelector(text: 'Just taken'),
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
      'creates vitamin D3 with a meal, shows its fact and source, logs via trailing button and undoes',
      ($) async {
    await $.launchApp();
    await $.openSchedules();

    await $(Symbols.add_rounded).tap();
    await $(_moleculeField).tap();
    await $(_compoundSearch).enterText('Colecalciferol');
    await $(ListTile).containing('Vitamin D3').tap();
    await $(const ValueKey('editSchedule')).tap();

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
    await $.pumpAndSettle();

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
    await $.pumpAndSettle();

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(const ValueKey('settingsSchedulesTile')).scrollTo().tap();

    await $(Symbols.add_rounded).tap();
    await $.pickCompound('Daily A-Z');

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
    await $.pumpAndSettle();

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

  patrolTest('500 µg in every form is 0.5 mg in the database', ($) async {
    final db = await AppDatabase.getInstance().database;
    Future<void> expectStored(String table, String column, String value) async {
      Object? stored;
      for (var i = 0; i < 40 && stored != value; i++) {
        await $.pump(const Duration(milliseconds: 250));
        stored = (await db.query(table)).firstOrNull?[column];
      }
      expect(stored, value);
      await $.pumpAndSettle();
    }

    await $.launchApp();
    await $.openSchedules();
    await $(Symbols.add_rounded).tap();
    await $.pickCompound('Vitamin B12');
    await $(_newScheduleAmount).enterText('500');
    await $(_newScheduleNext).tap();
    await $(_addNotificationTile).tap();
    await $('OK').tap();
    await $(_newScheduleSave).tap();
    await expectStored('medication_schedules', 'dose', '0.5');

    await $(ListTile).containing('Vitamin B12').tap();
    for (final (typed, mg) in [('250', '0.25'), ('500', '0.5')]) {
      await $(const ValueKey('editSchedule')).tap();
      await $(TextField).at(1).enterText(typed);
      await $(const ValueKey('editScheduleSave')).tap();
      await expectStored('medication_schedules', 'dose', mg);
    }
    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $.tester.pageBack();
    await $.pumpAndSettle();

    await $(find.textContaining('500 µg')).tap();
    await $(TextField).first.enterText('500');
    await $(const ValueKey('takeIntakeSubmit')).tap();
    await expectStored('medication_intakes', 'takenDose', '0.5');

    await $.openIntakes();
    for (final (typed, mg) in [('250', '0.25'), ('500', '0.5')]) {
      await $(find.textContaining('µg • Vitamin B12')).tap();
      await $(FormTextField).first.enterText(typed);
      await $(const ValueKey('editIntakeSave')).tap();
      await expectStored('medication_intakes', 'takenDose', mg);
    }

    await $.openSupplies();
    await $(Symbols.add_rounded).tap();
    await $(const ValueKey('newItemName')).enterText('B12 Box');
    await $(const ValueKey('newItemNext')).tap();
    await $.pickCompound('Vitamin B12');
    await $(const ValueKey('newMedicationItemTotalAmount')).enterText('10');
    await $(const ValueKey('newMedicationItemConcentration'))
        .scrollTo()
        .enterText('500');
    await $(const ValueKey('newMedicationItemAdd')).tap();
    await expectStored('supply_items', 'dosePerUnit', '0.5');

    for (final (typed, mg) in [('250', '0.25'), ('500', '0.5')]) {
      await $(SupplyItemCard).tap();
      await $(TextField).last.scrollTo().enterText(typed);
      await $(const ValueKey('editItemSave')).tap();
      await expectStored('supply_items', 'dosePerUnit', mg);
    }
  });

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
