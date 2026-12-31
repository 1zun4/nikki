import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

/// @agent claude-opus-5-6
void main() {
  patrolTest('a plan is calculated, kept and explained', ($) async {
    final now = DateTime.now();
    String table(String columns, String Function(int ago) values) => [
          columns,
          for (var ago = 1; ago <= 40; ago++)
            '${'${DateTime(now.year, now.month, now.day - ago)}'.substring(0, 10)}'
                '${values(ago)}',
        ].join('\n');
    final archive = Archive();
    for (final (name, text) in [
      (
        'readings.csv',
        table('time,weight_kg,fat_pct,muscle,impedance',
            (ago) => 'T12:00:00Z,${(70 + ago * 0.05).toStringAsFixed(2)},30,,'),
      ),
      (
        'daily_summary.csv',
        table(
            'date,energy_kcal,energy_goal_kcal,carbs_g,protein_g,fat_g,steps,'
            'water_ml',
            (_) => ',1900,,200,90,70,6000,1500'),
      ),
    ]) {
      archive.addFile(ArchiveFile.bytes(name, utf8.encode(text)));
    }
    Future<void> back() async {
      await $.tester.pageBack();
      await $.pumpAndSettle();
    }

    await $.launchApp();
    await $.openImport(
        download(ZipEncoder().encodeBytes(archive), extension: 'zip'));
    await $(importConfirm).tap();
    await $(RegExp('entries imported')).waitUntilVisible();
    await back();

    await $(const ValueKey('navTabBody')).tap();
    await $(const ValueKey('forecastTile')).scrollTo().tap();
    await $('Your height, in Body settings').waitUntilVisible();
    expect($(BodyLineChart), findsNothing);
    await $(const ValueKey('forecastSettings')).tap();
    await $(const ValueKey('bodyHeightField')).enterText('170');
    await $(const ValueKey('bodyGoalWeightField')).enterText('66,5');
    await $(const ValueKey('saveBodySettingsButton')).tap();
    await $(BodyLineChart).waitUntilVisible();
    expect($('Your plan'), findsNothing);

    await $(const ValueKey('forecastPlanTile')).tap();
    await $(const ValueKey('forecastIntakeField')).enterText('1700');
    await $(const ValueKey('forecastEndToggle')).$('At the goal').first.tap();
    await $(const ValueKey('forecastWeeksField')).scrollTo().enterText('4');
    await $(const ValueKey('saveForecastPlan')).tap();
    await $(BodyLineChart).waitUntilVisible();
    await $(const ValueKey('forecastMassToggle')).$('Fat mass').first.tap();
    await $('Your plan: Fat mass').scrollTo();
    await $('Goal 66.5 kg').scrollTo();
    await $('Transition').scrollTo();
    await $('Upkeep').scrollTo();
    await $(const ValueKey('forecast_tissue')).scrollTo().tap();
    await $('How this is calculated').waitUntilVisible();
    await back();
    await back();

    await $(const ValueKey('forecastTile')).scrollTo().tap();
    await $('Change the plan').tap();
    await $('1700').waitUntilVisible();
    await $(const ValueKey('deleteForecastPlan')).tap();
    await $('Calculate a change').waitUntilVisible();
  });

  patrolTest('without entries it only says what is missing', ($) async {
    await $.launchApp();
    await $(const ValueKey('navTabBody')).tap();
    await $(RegExp('No body values yet')).waitUntilVisible();
    expect($(const ValueKey('forecastTile')), findsNothing);
  });
}
