import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

const _navTabBody = ValueKey('navTabBody');
const _bodyAddFab = ValueKey('bodyAddFab');
const _bodySettingsButton = ValueKey('bodySettingsButton');
const _bodyHistoryButton = ValueKey('bodyHistoryButton');
const _addWeightOption = ValueKey('addWeightOption');
const _addTapeOption = ValueKey('addTapeOption');
const _weightField = ValueKey('weightField');
const _fatPctField = ValueKey('fatPctField');
const _waterPctField = ValueKey('waterPctField');
const _saveWeightButton = ValueKey('saveWeightButton');
const _saveTapeButton = ValueKey('saveTapeButton');
const _bodyHeightField = ValueKey('bodyHeightField');
const _bodyGoalWeightField = ValueKey('bodyGoalWeightField');
const _saveBodySettingsButton = ValueKey('saveBodySettingsButton');
const _importFromApp = ValueKey('importFromAppTile');
const _importConfirm = ValueKey('importConfirm');

const _storage = '/storage/emulated/0';

/// @agent gemini-4-neon
void main() {
  patrolTest(
      'logs weight, scale values, height and goal, and shows trend, BMI and facts',
      ($) async {
    await $.launchApp();
    await $(_navTabBody).tap();

    await $(_bodySettingsButton).tap();
    await $(_bodyHeightField).enterText('172');
    await $(_bodyGoalWeightField).enterText('68');
    await $(_saveBodySettingsButton).tap();

    await $(_bodyAddFab).tap();
    await $(_addWeightOption).tap();
    await $(_weightField).enterText('74.5');
    await $(_fatPctField).scrollTo().enterText('24.0');
    await $(_waterPctField).scrollTo().enterText('54.0');
    await $(_saveWeightButton).tap();

    await $('Trend weight').waitUntilVisible();
    await $('25.2').scrollTo();
    await $('Body fat').scrollTo();

    await $('Trend weight').scrollTo().tap();
    await $(RegExp('0\\.5 kg or more')).scrollTo();
    await $.tester.pageBack();
    await $.pumpAndSettle();

    await $('Body fat').scrollTo().tap();
    await $(RegExp('trans women')).scrollTo();
  });

  patrolTest('logs tape with distinct waist landmarks, shows WHR and US Navy',
      ($) async {
    await $.launchApp();
    await $(_navTabBody).tap();

    await $(_bodySettingsButton).tap();
    await $(_bodyHeightField).enterText('168');
    await $(_saveBodySettingsButton).tap();

    await $(_bodyAddFab).tap();
    await $(_addTapeOption).tap();
    await $(const ValueKey('tapeField_waist_navel')).scrollTo().enterText('76');
    await $(const ValueKey('tapeField_waist_narrowest'))
        .scrollTo()
        .enterText('66');
    await $(const ValueKey('tapeField_waist_who')).scrollTo().enterText('72');
    await $(const ValueKey('tapeField_hip')).scrollTo().enterText('92');
    await $(const ValueKey('tapeField_neck')).scrollTo().enterText('32');
    await $(_saveTapeButton).tap();

    await $(const ValueKey('bodySectionToggle')).$('Tape').first.tap();
    await $('0.78').scrollTo();
    await $('Women\'s formula (NHRC 84-29)').scrollTo();
    await $('Men\'s formula (NHRC 84-11)').scrollTo();

    await $(const ValueKey('navyFormulaToggle')).$('Women\'s').first.tap();
    expect($('Men\'s formula (NHRC 84-11)'), findsNothing);
  });

  patrolTest('imports measurements CSV, shows progress, and skips duplicates',
      ($) async {
    final csvBuffer = StringBuffer(
      'date,weight_kg,fat_pct,water_pct\n',
    );
    final start = DateTime(2026, 1, 5);
    for (var w = 0; w < 20; w++) {
      final d = start.add(Duration(days: w * 7));
      final dateStr =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final weightVal = (84.0 - w * 0.4).toStringAsFixed(1);
      final fatVal = (28.0 - w * 0.2).toStringAsFixed(1);
      csvBuffer.writeln('$dateStr,$weightVal,$fatVal,53.0');
    }
    final fileName = _downloadCsv(csvBuffer.toString());

    await $.launchApp();
    await _openImport($, fileName);
    await $('Measurements CSV').waitUntilVisible();
    await $('Body values').waitUntilVisible();
    await $(_importConfirm).tap();
    await $('60 entries imported').waitUntilVisible();

    await $.tester.pageBack();
    await $.pumpAndSettle();

    await $(_navTabBody).tap();
    await $('Trend weight').waitUntilVisible();
    await $(const ValueKey('bodySectionToggle')).$('Progress').first.tap();
    await $('Phases of loss').waitUntilVisible();
    await $('Milestones').scrollTo();
    await $('Days with data per year').scrollTo();

    await $(_bodyHistoryButton).tap();
    await $('Measurement history').waitUntilVisible();
    await $.tester.pageBack();
    await $.pumpAndSettle();

    await $(Symbols.home_rounded).tap();
    await _openImport($, fileName);
    await $('Everything in this file is already in Nikki.').waitUntilVisible();
  });
}

/// @agent gemini-4-neon
String _downloadCsv(String content) {
  final name = 'measurements_${DateTime.now().millisecondsSinceEpoch}.csv';
  File('$_storage/Download/$name').writeAsBytesSync(utf8.encode(content));
  return name;
}

/// @agent gemini-4-neon
Future<void> _openImport(PatrolIntegrationTester $, String file) async {
  if (!$(_importFromApp).exists) {
    await $(Symbols.settings_rounded).tap();
  }
  await $(_importFromApp).scrollTo().tap(settlePolicy: SettlePolicy.noSettle);
  final android = $.platform.android;
  try {
    await android.tap(AndroidSelector(text: file),
        timeout: const Duration(seconds: 5));
  } on PatrolActionException {
    for (final selector in [
      AndroidSelector(contentDescription: 'Show roots'),
      AndroidSelector(text: 'Downloads'),
      AndroidSelector(text: file),
    ]) {
      await android.tap(selector);
    }
  }
  await $(_importConfirm).waitUntilVisible();
}
