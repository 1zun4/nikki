import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/ui/views/supplies/supply_item_card.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

const _blendSave = ValueKey('blendSave');
const _compoundSearch = ValueKey('compoundSearch');
const _partAmount = ValueKey('extraIngredientAmount');
const _partAdd = ValueKey('confirmExtraIngredient');

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> type(String key, String text) =>
      this(ValueKey(key)).scrollTo().enterText(text);

  Future<void> addPart(String name, String amount) async {
    await this('Add another ingredient').scrollTo().tap();
    await this(_compoundSearch).enterText(name);
    await this(ListTile).containing(name).first.tap();
    await this(_partAmount).enterText(amount);
    await this(_partAdd).tap();
    await waitUntilGone(this(_partAdd));
  }

  Future<void> addBlend() async {
    await this(Symbols.settings_rounded).tap();
    await this(const ValueKey('settingsCompoundsTile')).scrollTo().tap();
    await this('New blend').tap();
    await type('blendName', 'Repair Mix');
    await addPart('BPC-157', '10');
    await addPart('KPV', '5');
    await this(_blendSave).tap();
    await waitUntilGone(this(_blendSave));
    await this('Repair Mix').scrollTo();
    await goBack();
    await goBack();
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('an own blend fills a new vial', ($) async {
    await $.launchApp();
    await $.addBlend();

    await $.openSupplies();
    await $(Symbols.add_rounded).tap();
    await $.type('newItemName', 'Blue cap');
    await $('Vial').scrollTo().tap();
    await $.pickCompound('Repair Mix');
    await $('10\u00A0mg').scrollTo();
    await $.type('vialVolume', '3');
    await $('5\u00A0mg/\u2060mL').scrollTo();
    await $(const ValueKey('newVialAdd')).tap();
    await $.waitUntilGone($(const ValueKey('newVialAdd')));
    await $(SupplyCard).containing('Blue cap').waitUntilVisible();
  });

  patrolTest('the calculator turns a blend into a supply', ($) async {
    await $.launchApp();
    await $.addBlend();

    await $.openSupplies();
    await $(Symbols.calculate_rounded).tap();
    await $('Still missing: Amount in total, Liquid in total, Dose').scrollTo();
    await $(const ValueKey('moleculeField'))
        .scrollTo(scrollDirection: AxisDirection.up)
        .tap();
    await $(_compoundSearch).enterText('Repair Mix');
    await $(ListTile).containing('Repair Mix').first.tap();
    await $.type('calculatorVolume', '3');
    await $(const ValueKey('calculatorDoseOf_null')).scrollTo().tap();
    await $('KPV').last.tap();
    await $.type('calculatorDose', '0.5');
    await $('30\u00A0units').scrollTo();
    await $('Full doses in this vial').scrollTo();

    await $('Save as a supply').scrollTo().tap();
    await $(const ValueKey('newVialAdd')).tap();
    await $.waitUntilGone($(const ValueKey('newVialAdd')));
    await $('Start over').scrollTo().tap();
    await $('Still missing: Amount in total, Liquid in total, Dose')
        .scrollTo(scrollDirection: AxisDirection.up);
    await $.goBack();
    await $(SupplyCard).containing('Repair Mix').waitUntilVisible();
  });
}
