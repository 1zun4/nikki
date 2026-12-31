import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

const _settingsFactsTile = ValueKey('settingsFactsTile');
const _factsSearch = ValueKey('factsSearch');
const _navTabLevels = ValueKey('navTabLevels');

const _antibiotics = 'Antibiotics';
const _iron = 'Iron';
const _vitaminD3 = 'Vitamin D3';
const _coffeeStudy = 'Study, 34 women with low iron stores';
const _estradiolLevels = 'Estradiol levels';
const _estimate = 'Estimate. Model by WHSAH, injection values made for Mona';
const _model = 'Community model, estrannaise.js';
const _monaModel = 'Community model, WHSAH (Mona)';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  patrolTest('finds a fact and shows its source', ($) async {
    await $.launchApp();
    await $(Symbols.settings_rounded).tap();
    await $(_settingsFactsTile).scrollTo().tap();
    await $(_antibiotics).waitUntilVisible();

    await $(_factsSearch).enterText('coffee');
    await $(_coffeeStudy).waitUntilVisible();
    expect($(_iron), findsOneWidget);
    expect($(_vitaminD3), findsNothing);
    await $(_coffeeStudy).tap();

    await $(find.textContaining('coffee decreased FIA by 54%'))
        .waitUntilVisible();
    expect($(find.textContaining('PubMed 37357807')), findsOneWidget);
    expect($(Symbols.open_in_new_rounded), findsOneWidget);
  });

  patrolTest('says that the estradiol curve is an estimate', ($) async {
    await $.launchApp();
    await _loadDemoData($);
    await $(_navTabLevels).tap();

    await $(_estimate).waitUntilVisible();
    await $(_estimate).tap();
    await $(_model).waitUntilVisible();
    expect($(_monaModel), findsOneWidget);
    await $(_model).tap();
    await $(find.textContaining('particularly patch models'))
        .waitUntilVisible();

    Navigator.of($.tester.element(find.text(_model))).pop();
    await $.pumpAndSettle();

    await $(_estradiolLevels).scrollTo(scrollDirection: AxisDirection.up).tap();
    await $(_estimate).tap();
    await $(_model).waitUntilVisible();
    expect($(_monaModel), findsOneWidget);
    expect($(find.textContaining('the blood tests you add')), findsOneWidget);
  });
}

/// @agent claude-opus-5-6
Future<void> _loadDemoData(PatrolIntegrationTester $) async {
  await $(Symbols.settings_rounded).tap();
  final version = $(find.textContaining('a modified version of Mona'));
  await version.scrollTo();
  await version.longPress();
  await $('Demo mode').tap();
  await $('Load demo data').tap();
  await $.tester.pageBack();
  await $.pumpAndSettle();
  await $.tester.pageBack();
  await $.pumpAndSettle();
}
