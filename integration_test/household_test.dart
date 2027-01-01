import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:mona/ui/views/household/person_bar.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

const _intakes = ValueKey('intakesList');

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  Future<void> tapTile(String key) =>
      this(ValueKey(key)).$(Text).first.scrollTo().tap();

  Future<void> closes(String key) => waitUntilGone(this(ValueKey(key)));

  Future<void> leavePage() async {
    await this(find.byWidgetPredicate(
      (it) => it is BackButton || it is CloseButton,
    )).tap();
  }

  Future<void> addSchedule(
    String name,
    String dose, {
    bool isAsNeeded = true,
  }) async {
    await openSchedules();
    await this(Symbols.add_rounded).tap();
    await this(const ValueKey('newScheduleName')).scrollTo().enterText(name);
    await pickCompound('Tirzepatide');
    await this(DropdownButtonFormField<AdministrationRoute>).tap();
    await this('Injection').last.tap();
    await this(const ValueKey('newScheduleAmount')).scrollTo().enterText(dose);
    await tapKey('newScheduleNext');
    if (isAsNeeded) {
      await tapKey('schedulingTypePicker');
      await this('As needed').scrollTo().tap();
    } else {
      await tapKey('schedulingTypePicker');
      await tapKey('scheduleTypeInterval');
      await this(const ValueKey('newScheduleEvery')).scrollTo().enterText('7');
    }
    await tapKey('newScheduleSave');
    await this(ListTile).containing(name).waitUntilVisible();
    await leavePage();
    await leavePage();
  }

  Future<void> openHousehold() async {
    await this(Symbols.settings_rounded).tap();
    await tapTile('settingsHouseholdTile');
  }

  Future<void> addPerson(String name, {String? schedule}) async {
    await openHousehold();
    await tapKey('addPerson');
    await this(const ValueKey('personName')).enterText(name);
    if (schedule != null) {
      await this(CheckboxListTile).$(schedule).scrollTo().tap();
      await this('Goes along').waitUntilExists();
    }
    await tapKey('savePerson');
    await closes('savePerson');
    await leavePage();
    await leavePage();
  }

  Future<void> showHome() => this(const ValueKey('navTabHome')).tap();

  Future<void> openDose(String name) async {
    await showHome();
    await this(IntakeTile).containing(name).$(name).scrollTo().tap();
    await this(const ValueKey('takeIntakeSubmit')).waitUntilVisible();
  }

  Future<void> take() async {
    await tapKey('takeIntakeSubmit');
    await closes('takeIntakeSubmit');
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('a dose stays with the person its page was opened for', ($) async {
    await $.launchApp();
    await $.addSchedule('My shot', '2');
    await $.addSchedule('Their shot', '3');
    expect($(PersonBar), findsNothing);

    await $.addPerson('Alex', schedule: 'Their shot');
    await $(PersonBar).$('You').waitUntilVisible();
    await $.waitUntilGone($('Their shot'));

    await $.openDose('My shot');
    await $.showDiaryOf('Alex');
    await $.openDose('Their shot');
    await $.take();
    await $.openIntakes();
    await $(_intakes)
        .$(find.textContaining(RegExp(r'^3\smg')))
        .waitUntilVisible();
    expect($(_intakes).$(find.textContaining(RegExp(r'^2\smg'))), findsNothing);

    await $.showDiaryOf('You');
    await $.take();
    await $.openIntakes();
    await $(_intakes)
        .$(find.textContaining(RegExp(r'^2\smg')))
        .waitUntilVisible();
    expect($(_intakes).$(find.textContaining(RegExp(r'^3\smg'))), findsNothing);
  });

  patrolTest('everybody on Home, each dose in its own diary', ($) async {
    await $.launchApp();
    await $.addSchedule('My shot', '2', isAsNeeded: false);
    await $.addSchedule('Their shot', '3', isAsNeeded: false);
    await $.addPerson('Alex', schedule: 'Their shot');
    await $.showHome();
    await $.showDiaryOf('Everybody');
    await $(PersonBar).$('Everybody').waitUntilVisible();
    await $(IntakeTile).containing('My shot').$('You').waitUntilExists();

    await $(IntakeTile)
        .containing('Their shot')
        .$('Their shot')
        .scrollTo()
        .tap();
    await $(PersonBar).$('Alex').waitUntilVisible();
    await $.take();
    await $(PersonBar).$('Everybody').waitUntilVisible();

    await $.openIntakes();
    await $('This page: You. Home shows everybody.').waitUntilVisible();
    expect($(_intakes).$(find.textContaining(RegExp(r'^3\smg'))), findsNothing);
    await $.showDiaryOf('Alex');
    await $.openIntakes();
    await $(_intakes)
        .$(find.textContaining(RegExp(r'^3\smg')))
        .waitUntilVisible();
    await $.showDiaryOf('Everybody');
    await $.showHome();
    await $(IntakeTile).containing('My shot').waitUntilExists();
  });

  patrolTest('hand over, archive, bring back and delete', ($) async {
    await $.launchApp();
    await $.addSchedule('My shot', '2');
    await $.openDose('My shot');
    await $.take();
    await $.addPerson('Alex');

    await $.openSchedules();
    await $('My shot').tap();
    await $.tapTile('handOver');
    await $('Goes along').waitUntilExists();
    await $.tapKey('confirmHandOver');
    await $.closes('confirmHandOver');
    await $.closes('handOver');
    await $.leavePage();
    await $.leavePage();
    await $.showDiaryOf('Alex');
    await $.openIntakes();
    await $(_intakes)
        .$(find.textContaining(RegExp(r'^2\smg')))
        .waitUntilVisible();
    await $.showDiaryOf('You');

    await $.openHousehold();
    await $('Alex').tap();
    await $.tapTile('archivePerson');
    await $.closes('savePerson');
    await $.waitUntilGone($(PersonBar));
    await $('Alex').tap();
    await $.tapTile('restorePerson');
    await $.closes('savePerson');
    await $(PersonBar).waitUntilVisible();

    await $('Alex').tap();
    await $.tapKey('deletePerson');
    await $(find.textContaining('1 dose')).waitUntilVisible();
    await $(confirmDeleteButton).tap();
    await $.closes('savePerson');
    await $.waitUntilGone($(PersonBar));
    await $.waitUntilGone($('Alex'));
  });
}
