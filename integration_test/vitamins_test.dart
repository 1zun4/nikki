import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

const _moleculeField = ValueKey('moleculeField');
const _compoundSearch = ValueKey('compoundSearch');
const _newScheduleName = ValueKey('newScheduleName');
const _newScheduleAmount = ValueKey('newScheduleAmount');
const _newScheduleNext = ValueKey('newScheduleNext');
const _newScheduleSave = ValueKey('newScheduleSave');
const _addNotificationTile = ValueKey('addNotificationTile');
const _doseUnitIu = ValueKey('doseUnit_iu');
const _mealWith = ValueKey('mealTiming_withMeal');
const _settingsCompoundsTile = ValueKey('settingsCompoundsTile');
const _addCompoundFab = ValueKey('addCompoundFab');
const _compoundName = ValueKey('compoundName');
const _compoundUnitPieces = ValueKey('compoundUnit_pieces');
const _addCompoundPart = ValueKey('addCompoundPart');
const _partSearch = ValueKey('partSearch');
const _partAmount = ValueKey('partAmount');
const _confirmAddPart = ValueKey('confirmAddPart');
const _compoundFormSave = ValueKey('compoundFormSave');

/// @agent gemini-4-neon
void main() {
  patrolTest(
      'creates vitamin D3 with a meal, shows its fact and source, logs via just taken and undoes',
      ($) async {
    await $.launchApp();
    await $.openSchedules();

    await $(Symbols.add_rounded).tap();
    await $(_newScheduleName).enterText('Morning D3');

    await $(_moleculeField).tap();
    await $(_compoundSearch).enterText('Vitamin D3');
    await $(ListTile).containing('Vitamin D3').tap();

    await $(DropdownButtonFormField<AdministrationRoute>).tap();
    await $('Oral').tap();

    await $(_doseUnitIu).tap();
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
    await $('Morning D3').waitUntilVisible();

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(Symbols.settings_rounded).waitUntilVisible();

    await $(find.textContaining('2000 IU')).waitUntilVisible();
    expect($(find.textContaining('With a meal')), findsOneWidget);

    await $(find.byTooltip('Just taken')).tap();
    await $('Undo').waitUntilVisible();
    expect($('Taken'), findsOneWidget);

    await $('Undo').tap();
    await $(find.textContaining('2000 IU')).waitUntilVisible();
    expect($('Taken'), findsNothing);
  });

  patrolTest('creates an A-Z tablet with parts, sees part facts and takes it',
      ($) async {
    await $.launchApp();
    await $(Symbols.settings_rounded).tap();
    await $(_settingsCompoundsTile).scrollTo().tap();

    await $(_addCompoundFab).tap();
    await $(_compoundName).enterText('Daily A-Z');
    await $(_compoundUnitPieces).tap();

    await $(_addCompoundPart).scrollTo().tap();
    await $(_partSearch).enterText('Iron');
    await $(ListTile).containing('Iron').tap();
    await $(_partAmount).enterText('14');
    await $(_confirmAddPart).tap();

    await $(_addCompoundPart).scrollTo().tap();
    await $(_partSearch).enterText('Biotin');
    await $(ListTile).containing('Biotin').tap();
    await $(_partAmount).enterText('50');
    await $(_confirmAddPart).tap();

    await $(_compoundFormSave).tap();
    await $(_addCompoundFab).waitUntilVisible();
    await $('Daily A-Z').waitUntilVisible();

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(const ValueKey('settingsSchedulesTile')).scrollTo().tap();

    await $(Symbols.add_rounded).tap();
    await $(_newScheduleName).enterText('A-Z Tablet');
    await $(_moleculeField).tap();
    await $(_compoundSearch).enterText('Daily A-Z');
    await $(ListTile).containing('Daily A-Z').tap();

    await $(DropdownButtonFormField<AdministrationRoute>).tap();
    await $('Oral').tap();
    await $(_newScheduleAmount).enterText('1');
    await $(_newScheduleNext).tap();

    await $(_addNotificationTile).tap();
    await $('OK').tap();
    await $('Iron and coffee').scrollTo();
    await $('Biotin and lab tests').scrollTo();
    await $(_newScheduleSave).tap();
    await $('Schedules').waitUntilVisible();
    await $('A-Z Tablet').waitUntilVisible();

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(Symbols.settings_rounded).waitUntilVisible();

    await $(find.byTooltip('Just taken')).tap();
    await $('Taken').waitUntilVisible();

    await $.openIntakes();
    await $(find.textContaining('1 pieces • Daily A-Z')).waitUntilVisible();
  });
}
