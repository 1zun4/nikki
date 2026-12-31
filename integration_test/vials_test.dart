import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:mona/ui/views/supplies/supply_item_card.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  Future<void> type(String key, String text) =>
      this(ValueKey(key)).scrollTo().enterText(text);

  Future<void> leavePage() async {
    await this(find.byWidgetPredicate(
      (it) => it is BackButton || it is CloseButton,
    )).tap();
  }

  Future<void> addSchedule() async {
    await openSchedules();
    await this(Symbols.add_rounded).tap();
    await type('newScheduleName', 'Weekly shot');
    await pickCompound('Tirzepatide');
    await this(DropdownButtonFormField<AdministrationRoute>).tap();
    await this('Injection').last.tap();
    await type('newScheduleAmount', '2');
    await tapKey('newScheduleNext');
    await tapKey('schedulingTypePicker');
    await this('As needed').scrollTo().tap();
    await tapKey('newScheduleSave');
    await this(ListTile).containing('Weekly shot').waitUntilVisible();
    await leavePage();
    await leavePage();
  }

  Future<void> addVial(String name, String amount, {String? volume}) async {
    await openSupplies();
    await this(Symbols.add_rounded).tap();
    await type('newItemName', name);
    await tapKey('newItemVial');
    await pickCompound('Tirzepatide');
    if (volume == null) await this(const ValueKey('vialPowder')).first.tap();
    await type('vialAmount', amount);
    if (volume != null) {
      await type('vialVolume', volume);
      await tapKey('vialReserve');
    }
    await tapKey('newVialAdd');
    await this(SupplyCard).containing(name).waitUntilVisible();
  }

  Future<void> openVial(String name) async {
    await openSupplies();
    await this(SupplyCard).containing(name).scrollTo().tap();
  }

  Future<void> openDose() async {
    await this(const ValueKey('navTabHome')).tap();
    await this(IntakeTile).containing('Weekly shot').scrollTo().tap();
  }

  Future<void> take() async {
    await tapKey('takeIntakeSubmit');
    while (this(const ValueKey('takeIntakeSubmit')).exists) {
      await pump(const Duration(milliseconds: 200));
    }
    await pumpAndSettle();
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('a vial from powder to its last dose', ($) async {
    await $.launchApp();
    await $.addSchedule();

    await $.addVial('First', '10');
    await $.openVial('First');
    await $.type('mixingVolume_0', '2');
    await $('5\u00A0mg/\u2060mL').scrollTo();
    await $.tapKey('mixVial');

    await $.openDose();
    await $('40\u00A0units').scrollTo();
    await $.take();
    await $(IntakeTile)
        .containing('Weekly shot')
        .containing(find.textContaining('Draw 40\u00A0units (0.4\u00A0mL)'))
        .waitUntilVisible();

    await $.openVial('First');
    await $('1.6\u00A0mL').waitUntilVisible();
    await $.tapKey('addLiquid');
    await $.type('liquid_added', '0.4');
    await $('50\u00A0units (0.5\u00A0mL)').scrollTo();
    await $.tapKey('vialLiquidSave');
    await $('4\u00A0mg/\u2060mL').waitUntilVisible();
    await $('2\u00A0mg • 40\u00A0units (0.4\u00A0mL)').scrollTo();
    await $.leavePage();

    await $.openDose();
    await $('50\u00A0units').scrollTo();
    await $.leavePage();
    await $(find.textContaining('Draw 50\u00A0units (0.5\u00A0mL)'))
        .waitUntilVisible();

    await $.openVial('First');
    await $(find.textContaining('Liquid added: +0.4\u00A0mL')).scrollTo().tap();
    await $.tapKey('vialLiquidDelete');
    await $.tapKey('confirmStrengthChange');
    await $('5\u00A0mg/\u2060mL').scrollTo(scrollDirection: AxisDirection.up);
    await $.leavePage();

    await $.openDose();
    await $.type('takenAmount', '7');
    await $.take();

    await $.addVial('Second', '10', volume: '1');
    await $.openDose();
    await $.tapKey('takeRestFrom');
    await $(ListTile).containing('Second').last.tap();
    await $('30\u00A0units').scrollTo();
    await $('20\u00A0units (0.2\u00A0mL)').scrollTo();
    await $('10\u00A0units (0.1\u00A0mL)').scrollTo();
    await $.take();

    await $.openVial('Second');
    await $('0.9\u00A0mL').waitUntilVisible();
    await $.leavePage();
    await $.openIntakes();
    await $(const ValueKey('intakesList')).$(ListTile).first.tap();
    await $(find.textContaining('1. First')).scrollTo();
    await $.tapKey('editIntakeDelete');
    await $(confirmDeleteButton).tap();
    await $.pumpAndSettle();
    await $.openVial('Second');
    await $('1\u00A0mL').waitUntilVisible();
    await $.leavePage();
    await $.openVial('First');
    await $('0.2\u00A0mL').waitUntilVisible();
  });
}
