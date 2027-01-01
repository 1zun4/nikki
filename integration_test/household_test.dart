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

  Future<void> leavePage() async {
    await this(find.byWidgetPredicate(
      (it) => it is BackButton || it is CloseButton,
    )).tap();
  }

  Future<void> addSchedule(String name, String dose) async {
    await openSchedules();
    await this(Symbols.add_rounded).tap();
    await this(const ValueKey('newScheduleName')).scrollTo().enterText(name);
    await pickCompound('Tirzepatide');
    await this(DropdownButtonFormField<AdministrationRoute>).tap();
    await this('Injection').last.tap();
    await this(const ValueKey('newScheduleAmount')).scrollTo().enterText(dose);
    await tapKey('newScheduleNext');
    await tapKey('schedulingTypePicker');
    await this('As needed').scrollTo().tap();
    await tapKey('newScheduleSave');
    await this(ListTile).containing(name).waitUntilVisible();
    await leavePage();
    await leavePage();
  }

  Future<void> openHousehold() async {
    await this(Symbols.settings_rounded).tap();
    await tapKey('settingsHouseholdTile');
  }

  Future<void> addPerson(String name, {String? schedule}) async {
    await openHousehold();
    await tapKey('addPerson');
    await this(const ValueKey('personName')).enterText(name);
    if (schedule != null) {
      await this(CheckboxListTile).containing(schedule).scrollTo().tap();
    }
    await tapKey('savePerson');
    await waitUntilGone(this(const ValueKey('savePerson')));
    await leavePage();
    await leavePage();
  }

  Future<void> showDiaryOf(String name) async {
    await this(const ValueKey('personBar')).tap();
    await this(SimpleDialog).$(name).tap();
    await this(PersonBar).$(name).waitUntilVisible();
  }

  Future<void> showHome() => this(const ValueKey('navTabHome')).tap();

  Future<void> openDose(String name) async {
    await showHome();
    await this(IntakeTile).containing(name).$(name).scrollTo().tap();
    await this(const ValueKey('takeIntakeSubmit')).waitUntilVisible();
  }

  Future<void> take() async {
    await tapKey('takeIntakeSubmit');
    await waitUntilGone(this(const ValueKey('takeIntakeSubmit')));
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

  patrolTest('hand over, archive, bring back and delete', ($) async {
    await $.launchApp();
    await $.addSchedule('My shot', '2');
    await $.openDose('My shot');
    await $.take();
    await $.addPerson('Alex');

    await $.openSchedules();
    await $('My shot').tap();
    await $.tapKey('handOver');
    await $.tapKey('confirmHandOver');
    await $.waitUntilGone($(const ValueKey('confirmHandOver')));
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
    await $.tapKey('archivePerson');
    await $.waitUntilGone($(PersonBar));
    await $('Alex').tap();
    await $.tapKey('restorePerson');
    await $(PersonBar).waitUntilVisible();

    await $('Alex').tap();
    await $.tapKey('deletePerson');
    await $(find.textContaining('1 dose')).waitUntilVisible();
    await $(confirmDeleteButton).tap();
    await $.waitUntilGone($(PersonBar));
    await $.waitUntilGone($('Alex'));
  });
}
