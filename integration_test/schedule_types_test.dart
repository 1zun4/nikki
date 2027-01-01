import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  Future<void> type(String key, String text) =>
      this(ValueKey(key)).scrollTo().enterText(text);

  Future<void> addTime([String key = 'addDoseTile']) async {
    await tapKey(key);
    await this('OK').last.tap();
  }

  Future<void> startSchedule(
    String name, {
    String? amount,
    String? type,
  }) async {
    await this(Symbols.add_rounded).tap();
    await this(const ValueKey('newScheduleName')).enterText(name);
    await pickCompound('Estradiol');
    await this(DropdownButtonFormField<AdministrationRoute>).tap();
    await this('Oral').tap();
    if (amount == null) {
      await tapKey('reminderOnlySwitch');
    } else {
      await this.type('newScheduleAmount', amount);
    }
    await tapKey('newScheduleNext');
    if (type != null) {
      await tapKey('schedulingTypePicker');
      await tapKey(type);
    }
  }

  Future<void> save(String name) async {
    await tapKey('newScheduleSave');
    await this(ListTile).containing(name).waitUntilVisible();
  }

  Future<void> goHome() async {
    await goBack();
    await goBack();
    await this(Symbols.settings_rounded).waitUntilVisible();
  }

  PatrolFinder tileOf(String name, String text) =>
      this(IntakeTile).containing(name).containing(find.textContaining(text));
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('each type shows its dose of today on Home', ($) async {
    await $.launchApp();
    await $.openSchedules();

    await $.startSchedule('Five on', amount: '2', type: 'scheduleTypeCycle');
    await $.type('cycleDaysOn', '5');
    await $.type('cycleDaysOff', '2');
    await $.addTime();
    await $(find.byIcon(AdministrationRoute.oral.icon)).last.scrollTo().tap();
    await $(const ValueKey('doseAmount')).enterText('0.5');
    await $(const ValueKey('doseDialogOk')).tap();
    await $.save('Five on');

    await $.startSchedule('Weekdays', amount: '3', type: 'scheduleTypeBlocks');
    await $.tapKey('addBlock');
    await $('Every day').scrollTo().tap();
    await $('Clear').tap();
    await $(FilterChip)
        .containing(DateFormat.E('en').format(Date.today().toDateTime()))
        .tap();
    await $.addTime();
    await $.tapKey('blockSave');
    await $.save('Weekdays');

    await $.startSchedule('Rising', amount: '4', type: 'scheduleTypeTitration');
    await $.tapKey('addStep');
    await $.addTime('addNotificationTile');
    await $.tapKey('stepSave');
    await $.tapKey('addStep');
    await $.type('stepWeek', '5');
    await $.type('stepAmount', '8');
    await $.tapKey('stepSave');
    await $.tapKey('breaksSwitch');
    await $.type('weeksOn', '12');
    await $.type('weeksOff', '4');
    await $.save('Rising');

    await $.startSchedule('Remind me');
    await $.addTime('addNotificationTile');
    await $.save('Remind me');

    await $.goHome();
    await $.tileOf('Five on', '0.5 mg').waitUntilVisible();
    await $(find.byTooltip('Enter Five on as taken')).tap();
    await $('Undo').waitUntilVisible();
    await $.tileOf('Weekdays', '3 mg').scrollTo();
    await $.tileOf('Rising', '4 mg').scrollTo();
    await $(IntakeTile).containing('Remind me').scrollTo();
    expect($.tileOf('Remind me', 'mg'), findsNothing);

    final db = await AppDatabase.getInstance().database;
    final doses = await db.query('medication_intakes');
    expect(doses.single['takenDose'], '0.5');
    expect(doses.single['scheduledTime'], isNotNull);
  });

  patrolTest('a paused schedule leaves Home and the reminders, then returns',
      ($) async {
    await $.launchApp();
    await $.tester
        .element(find.byIcon(Symbols.settings_rounded))
        .read<PreferencesService>()
        .setNotificationsEnabled(true);
    await $.openSchedules();
    await $.startSchedule('Five on', amount: '2', type: 'scheduleTypeCycle');
    await $.type('cycleDaysOn', '3');
    await $.type('cycleDaysOff', '1');
    await $.addTime();
    await $.save('Five on');

    Future<void> waitForReminders({required bool any}) async {
      for (var i = 0; i < 40; i++) {
        final pending = await NotificationService().pendingNotifications();
        if (pending.isNotEmpty == any) return;
        await $.pump(const Duration(milliseconds: 250));
      }
      fail('reminders: expected any = $any');
    }

    await waitForReminders(any: true);

    await $(ListTile).containing('Five on').tap();
    await $.tapKey('regimen_pause');
    await $(const ValueKey('changeReason')).enterText('Travel');
    await $(const ValueKey('confirmChange')).tap();
    await $(find.textContaining('Paused since'))
        .scrollTo(scrollDirection: AxisDirection.up);
    await $('Travel').scrollTo();
    await waitForReminders(any: false);
    await $.goBack();
    await $(find.textContaining('Paused since')).waitUntilVisible();
    await $.goHome();
    expect($(IntakeTile), findsNothing);

    await $.openSchedules();
    await $(ListTile).containing('Five on').tap();
    await $.tapKey('regimen_resume');
    await $(const ValueKey('confirmChange')).tap();
    await $.goBack();
    await $.goHome();
    await $.tileOf('Five on', '2 mg').waitUntilVisible();
    await waitForReminders(any: true);
  });

  patrolTest('a realigned schedule goes back with one tap', ($) async {
    final db = await AppDatabase.getInstance().database;
    final row = MedicationSchedule(
      id: 7801,
      name: 'Five on',
      dose: Decimal.fromInt(2),
      molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
      startDate: Date.today().subtract(const Duration(days: 3)),
      scheduling: CycleSchedule(
        daysOn: 5,
        daysOff: 2,
        doses: const [TimedDose(time: TimeOfDay(hour: 8, minute: 0))],
      ),
    ).toMap();
    await db.insert('medication_schedules', row);
    await $.launchApp();
    await $.openSchedules();
    await $(ListTile).containing('Five on').tap();
    await $.tapKey('regimen_realign');
    await $(const ValueKey('confirmChange')).tap();
    await $(find.textContaining('Counts from')).waitUntilVisible();
    await $('Undo').tap();

    Object? stored;
    for (var i = 0; i < 40 && stored != row['startDate']; i++) {
      await $.pump(const Duration(milliseconds: 250));
      stored = (await db.query('medication_schedules')).single['startDate'];
    }
    expect(stored, row['startDate']);
    expect(await db.query('nikki_schedule_changes'), isEmpty);
  });
}
