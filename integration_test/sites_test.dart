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
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

const _upperLeft = 'Upper left abdomen';
const _upperRight = 'Upper right abdomen';

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  Future<void> openSites() async {
    await this(Symbols.settings_rounded).tap();
    await tapKey('settingsInjectionSitesTile');
  }

  PatrolFinder chip(String site, String details) =>
      this(FilterChip).containing(site).containing(details);
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('a group on a schedule rotates and every site keeps its history',
      ($) async {
    await $.launchApp();
    await $.tester
        .element(find.byIcon(Symbols.settings_rounded))
        .read<MedicationScheduleProvider>()
        .add(
          MedicationSchedule(
            id: 1,
            name: 'Morning B12',
            dose: Decimal.one,
            scheduling: const AsNeededSchedule(),
            startDate: Date.today(),
            molecule: const Molecule(name: 'vitamin b12', massUnit: 'mg'),
            administrationRoute: AdministrationRoute.injection,
            dosingBasis: DosingBasis.mass,
          ),
        );

    await $.openSites();
    await $.tapKey('twelveSites');
    await $.tapKey('addTwelveSites');
    await $.tapKey('newSiteGroup');
    await $(const ValueKey('siteGroupName')).enterText('Belly');
    await $(_upperLeft).scrollTo().tap();
    await $(_upperRight).scrollTo().tap();
    await $(const ValueKey('siteGroupSave')).tap();
    await $('$_upperLeft, $_upperRight').scrollTo();
    await $.goBack();
    await $.goBack();

    await $.openSchedules();
    await $(ListTile).containing('Morning B12').tap();
    await $(const ValueKey('editSchedule')).tap();
    await $.tapKey('siteRotationTile');
    await $(RadioListTile<int?>).containing('Belly').tap();
    await $(const ValueKey('editScheduleSave')).tap();
    await $(ListTile).containing('Belly').waitUntilVisible();
    await $.goBack();
    await $.goBack();
    await $.goBack();

    Future<void> inject(String suggested, {required String other}) async {
      await $(IntakeTile).containing('Morning B12').last.scrollTo().tap();
      await $.chip(suggested, 'Suggested • Never used').scrollTo();
      await $
          .chip(other, other == _upperLeft ? 'today' : 'Never used')
          .scrollTo();
      expect($('Left thigh'), findsNothing);
      await $(const ValueKey('takeIntakeSubmit')).tap();
      await $(Symbols.settings_rounded).waitUntilVisible();
      await $.pumpAndSettle();
    }

    await inject(_upperLeft, other: _upperRight);
    await inject(_upperRight, other: _upperLeft);

    await $.openSites();
    await $(ListTile).containing(_upperRight).first.scrollTo().tap();
    await $('Last used: today • 1 dose').waitUntilVisible();
    await $(find.textContaining('Morning B12')).waitUntilVisible();

    final db = await AppDatabase.getInstance().database;
    expect(
      [
        for (final row in await db.query('medication_intakes'))
          row['placements'],
      ],
      unorderedMatches([contains(_upperLeft), contains(_upperRight)]),
    );
  });
}
