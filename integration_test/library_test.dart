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
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

const _openLibrary = Symbols.local_library_rounded;
const _librarySearch = ValueKey('librarySearch');

const _semaglutide = 'Semaglutide';
const _topics = 'By topic';
const _inDiary = 'In your diary';
const _weeklyPen = 'Weekly pen';
const _unitsLesson = 'What is an IU?';
const _noFacts = 'Nikki has no facts on Adipotide';

final _list = find.descendant(
  of: find.byType(CustomScrollView),
  matching: find.byType(Scrollable),
);

/// @agent claude-opus-5-6
void main() {
  patrolTest('finds a compound by another name and opens a source', ($) async {
    await $.launchApp();
    await $(_openLibrary).tap();
    await $(_topics).waitUntilVisible();

    await $(_librarySearch).enterText('wegovy');
    await $.waitUntilGone($(_topics));
    await $(_semaglutide).tap();

    await $(Symbols.arrow_downward_rounded).tap();
    final label = $(find.textContaining('Medicine label')).hitTestable().first;
    await label.waitUntilVisible();
    await label.tap();
    await $(find.textContaining('Quote compared with')).waitUntilExists();
  });

  patrolTest('finds a compound by its topic and says when it has no facts',
      ($) async {
    await $.launchApp();
    await $(_openLibrary).tap();
    await $('Weight and blood sugar').scrollTo(view: _list).tap();
    await $('Adipotide').scrollTo().tap();
    await $(find.textContaining(_noFacts)).waitUntilVisible();
  });

  patrolTest('leads from the compound to its schedule and back', ($) async {
    await $.launchApp();
    await $.tester
        .element(find.byIcon(_openLibrary))
        .read<MedicationScheduleProvider>()
        .add(MedicationSchedule(
          id: 1,
          name: _weeklyPen,
          dose: Decimal.one,
          scheduling: const IntervalDaysSchedule(intervalDays: 7),
          startDate: Date.today(),
          molecule: const Molecule(name: 'Semaglutide', massUnit: 'mg'),
          administrationRoute: AdministrationRoute.injection,
          dosingBasis: DosingBasis.mass,
        ));
    await $(_openLibrary).tap();
    await $(_inDiary).waitUntilVisible();
    await $(_semaglutide).tap();

    await $(_weeklyPen).tap();
    await $('About $_semaglutide').scrollTo().tap();
    await $(_inDiary).waitUntilVisible();
  });

  patrolTest('reads a lesson, opens its place and marks it as done', ($) async {
    await $.launchApp();
    await $(_openLibrary).tap();
    await $('Course').scrollTo(view: _list).tap();
    await $(_unitsLesson).scrollTo().tap();

    await $('Try the mixing calculator').scrollTo().tap();
    await $('Mixing calculator').waitUntilVisible();
    await $.goBack();

    await $('Mark as done').scrollTo().tap();
    await $('Mark as not done').waitUntilVisible();
    await $.goBack();
    await $('4 facts • Done').waitUntilVisible();
    await $('Continue').scrollTo(scrollDirection: AxisDirection.up);
    expect($('Who was studied?'), findsWidgets);
    await $.goBack();
    await $('Continue: Who was studied?').waitUntilVisible();

    await $('Course').tap();
    await $(_unitsLesson).scrollTo().tap();
    await $('Mark as not done').scrollTo().tap();
    await $('Mark as done').waitUntilVisible();
  });
}
