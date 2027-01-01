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

  Future<void> addSchedule(String name, String route, String dose) async {
    await openSchedules();
    await this(Symbols.add_rounded).tap();
    await type('newScheduleName', name);
    await pickCompound('Tirzepatide');
    await this(DropdownButtonFormField<AdministrationRoute>).tap();
    await this(route).last.tap();
    await type('newScheduleAmount', dose);
    await tapKey('newScheduleNext');
    await tapKey('schedulingTypePicker');
    await this('As needed').scrollTo().tap();
    await tapKey('newScheduleSave');
    await this(ListTile).containing(name).waitUntilVisible();
    await leavePage();
    await leavePage();
  }

  Future<void> addCounted(
    String tile,
    String name,
    String count, {
    String? amount,
    String? kind,
  }) async {
    await openSupplies();
    await this(Symbols.add_rounded).tap();
    await type('newItemName', name);
    await tapKey(tile);
    await pickCompound('Tirzepatide');
    if (kind != null) {
      await tapKey('penKind');
      await this(ValueKey('penKind_$kind')).last.tap();
    }
    await type('countedCount', count);
    if (amount != null) await type('countedAmount', amount);
    await tapKey('newCountedAdd');
    await this(SupplyCard).containing(name).waitUntilVisible();
  }

  Future<void> openSupply(String name) async {
    await openSupplies();
    await this(SupplyCard).containing(name).scrollTo().tap();
  }

  Future<void> openDose(String name) async {
    await this(const ValueKey('navTabHome')).tap();
    await this(IntakeTile).containing(name).scrollTo().tap();
  }

  Future<void> take() async {
    await tapKey('takeIntakeSubmit');
    await waitUntilGone(this(const ValueKey('takeIntakeSubmit')));
    await pumpAndSettle();
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('a pen by clicks is repaired and used', ($) async {
    await $.launchApp();
    await $.addSchedule('Weekly shot', 'Injection', '2.4');
    await $.addCounted('newItemPen', 'Click pen', '300', kind: 'clicks');

    await $.openDose('Weekly shot');
    await $(find.textContaining('It counts clicks only')).scrollTo().tap();
    await $.type('countedAmount', '15');
    await $('0.05\u00A0mg/\u200Bclick').scrollTo();
    await $.tapKey('countedStartSave');
    await $.waitUntilGone($(const ValueKey('countedStartSave')));
    await $('48 clicks').scrollTo();
    expect($(find.textContaining('It counts clicks only')), findsNothing);
    await $.leavePage();

    await $.openDose('Weekly shot');
    await $('48 clicks').scrollTo();
    await $.take();
    await $.openSupply('Click pen');
    await $('252 clicks').waitUntilVisible();
    await $('12.6\u00A0mg').waitUntilVisible();
  });

  patrolTest('a nasal spray gets more liquid', ($) async {
    await $.launchApp();
    await $.addSchedule('Daily spray', 'Nasal', '0.2');
    await $.addCounted('newItemNasalSpray', 'Spray', '100', amount: '0.1');

    await $.openDose('Daily spray');
    await $('2 sprays').scrollTo();
    await $.leavePage();
    await $.openSupply('Spray');
    await $.tapKey('addLiquid');
    await $.tapKey('enterSprayVolume');
    await $.type('countedSprayVolume', '0.1');
    await $.tapKey('countedStartSave');
    await $.tapKey('addLiquid');
    await $.type('liquid_added', '10');
    await $.tapKey('vialLiquidSave');
    await $('200 sprays').waitUntilVisible();
    await $('0.05\u00A0mg/\u200Bspray').waitUntilVisible();
    await $.leavePage();
    await $.openDose('Daily spray');
    await $('4 sprays').scrollTo();
  });
}
