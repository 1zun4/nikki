import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/ui/views/body/days_page.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

const _navTabBody = ValueKey('navTabBody');
const _sections = ValueKey('bodySectionToggle');

/// @agent claude-opus-5-6
void main() {
  patrolTest('a zip of both exporters fills days, energy and the summary',
      ($) async {
    final archive = Archive();
    for (final (name, text) in [
      ('readings.csv', _readings()),
      ('daily_summary.csv', _totals()),
      ('nutrition_log.csv', _log()),
    ]) {
      archive.addFile(ArchiveFile.bytes(name, utf8.encode(text)));
    }
    await $.launchApp();
    await _import($, ZipEncoder().encodeBytes(archive), extension: 'zip');

    await $(_navTabBody).tap();
    await $('Trend weight').waitUntilVisible();
    await $(_sections).$('Food').first.tap();
    await $('Average of 30 logged days').scrollTo();
    await $('30 of 30 days').scrollTo();

    await $(const ValueKey('latestFoodDay'))
        .scrollTo(scrollDirection: AxisDirection.up)
        .tap();
    await $('Lentil soup').scrollTo();
    await $('1.5 portions').scrollTo();
    await $(const ValueKey('earlierDay'))
        .scrollTo(scrollDirection: AxisDirection.up)
        .tap();
    await $('Vegetable pasta').scrollTo();
    expect($('Lentil soup'), findsNothing);
    await _back($);

    await $(const ValueKey('energyTile')).scrollTo().tap();
    await $(const ValueKey('energy_expenditure')).tap();
    await $('How this is calculated').waitUntilVisible();
    await _back($);
    expect($('Still needed for an estimate'), findsNothing);
    await _back($);

    await $('Share of each meal').scrollTo();
    await $('Most energy from').scrollTo();

    await $(const ValueKey('allDays')).scrollTo().tap();
    await $('60 days').waitUntilVisible();
    await $(const ValueKey(DayFilter.tape)).scrollTo().tap();
    await $('No day has all of this.').waitUntilVisible();
    await _back($);

    await $(const ValueKey('shareSummary')).scrollTo().tap();
    await $(const ValueKey('shareSummaryText'))
        .scrollTo()
        .tap(settlePolicy: SettlePolicy.noSettle);
    await $.platform.android.waitUntilVisible(AndroidSelector(
      className: 'android.widget.TextView',
      textContains: 'Average of 30 logged days',
    ));
    await $.platform.android.pressBack();
  });

  patrolTest('food alone opens its section, is found and says what is missing',
      ($) async {
    await $.launchApp();
    await _import($, utf8.encode(_log()), extension: 'csv');

    await $(_navTabBody).tap();
    await $(const ValueKey('latestFoodDay')).waitUntilVisible();
    expect($(RegExp('goal', caseSensitive: false)), findsNothing);

    await $(const ValueKey('energyTile')).scrollTo().tap();
    await $('Still needed for an estimate').scrollTo();
    expect($(const ValueKey('energy_expenditure')), findsNothing);
    await _back($);

    await $(const ValueKey('searchFoods')).scrollTo().tap();
    await $(const ValueKey('foodSearchField')).enterText('mill OATS');
    expect($('Lentil soup'), findsNothing);
    await $('Rolled oats').tap();
    await $(RegExp('500 kcal on average each time')).waitUntilVisible();
  });
}

/// @agent claude-opus-5-6
Future<void> _import(PatrolIntegrationTester $, List<int> content,
    {required String extension}) async {
  await $.openImport(download(content, extension: extension));
  await $(importConfirm).tap();
  await $(RegExp('entries imported')).waitUntilVisible();
  await _back($);
}

/// @agent claude-opus-5-6
Future<void> _back(PatrolIntegrationTester $) async {
  await $.tester.pageBack();
  await $.pumpAndSettle();
}

/// @agent claude-opus-5-6
String _csv(String columns, String Function(int ago, String day) line) {
  final now = DateTime.now();
  return [
    columns,
    for (var ago = 1; ago <= 60; ago++)
      line(ago,
          '${DateTime(now.year, now.month, now.day - ago)}'.substring(0, 10)),
  ].join('\n');
}

/// @agent claude-opus-5-6
String _readings() => _csv(
    'time,weight_kg,fat_pct,muscle,impedance',
    (ago, day) => '${day}T12:00:00Z,${(70 + ago * 0.05).toStringAsFixed(2)},'
        '30,,');

/// @agent claude-opus-5-6
String _totals() => _csv(
    'date,energy_kcal,energy_goal_kcal,carbs_g,protein_g,fat_g,steps,water_ml',
    (_, day) => '$day,1800,1900,200,90,70,6000,1500');

/// @agent claude-opus-5-6
String _log() => _csv(
    'date,logged_at,meal,entry_id,source_id,product,producer,type,amount,'
    'serving,serving_quantity,energy_kcal',
    (ago, day) => '$day,$day 08:00:00,breakfast,b$ago,oats,Rolled oats,'
        'Example Mill,product,120,gram,120,500\n'
        '$day,$day 19:00:00,dinner,d$ago,'
        '${ago.isOdd ? 'soup,Lentil soup' : 'pasta,Vegetable pasta'},,'
        'recipe_portion,1.5,portion,1.5,1300');
