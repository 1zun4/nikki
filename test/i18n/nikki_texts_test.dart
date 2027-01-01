import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/i18n/nikki_texts.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('nikki_texts'));
  tearDown(() => folder.deleteSync(recursive: true));

  File texts(String path, Map<String, String> content) =>
      File('${folder.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(content));

  test('renames only the whole word', () {
    final mona = texts('de.i18next.json', {
      'open': 'Öffne Mona, um zu beginnen',
      'monthly': 'Monatlich',
    });

    expect(nikkiTexts(mona), {
      'open': 'Öffne Nikki, um zu beginnen',
      'monthly': 'Monatlich',
    });
  });

  test('keeps the name where a row leads to Mona', () {
    final mona = texts('en.i18next.json', {
      'donateDescription': 'Support Mona on Ko-fi',
      'translateAppDescription': 'Help translate Mona on Weblate',
    });

    expect(nikkiTexts(mona).values, everyElement(contains('Mona')));
  });

  test('own texts win and may name Mona', () {
    final mona = texts('en.i18next.json', {'appVersion': 'Mona version'});
    texts('nikki/en.i18next.json', {'appVersion': 'Nikki, based on Mona'});

    expect(nikkiTexts(mona), {'appVersion': 'Nikki, based on Mona'});
  });

  test('every own text exists in English and German and is not blank', () {
    Map<String, dynamic> load(String path) =>
        jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    final en = load('lib/i18n/nikki/en.i18next.json');
    final de = load('lib/i18n/nikki/de.i18next.json');
    final monaEn = load('lib/i18n/en.i18next.json');

    expect(de.keys, containsAll(en.keys));
    expect(en.keys.toSet()..addAll(monaEn.keys), containsAll(de.keys));
    for (final MapEntry(:key, :value) in en.entries) {
      expect(monaEn[key], isNot(value), reason: key);
    }
    for (final map in [en, de]) {
      for (final MapEntry(:key, :value) in map.entries) {
        expect(value, isA<String>(), reason: key);
        expect((value as String).trim(), isNotEmpty, reason: key);
      }
    }
  });

  test('every text of Nikki and Mona is German in the German app', () {
    final en = nikkiTexts(File('lib/i18n/en.i18next.json'));
    final de = nikkiTexts(File('lib/i18n/de.i18next.json'));
    final names = RegExp(r'^(unit|bodyUnit|compound|labMarker)[A-Z]');

    expect(en.keys.where((key) => !de.containsKey(key)), isEmpty);
    expect(
      {
        for (final MapEntry(:key, :value) in en.entries)
          if (!names.hasMatch(key) && de[key] == value) key,
      },
      {
        'administrationRouteUnitMl_one',
        'administrationRouteUnitMl_other',
        'appTitle',
        'blockNumber',
        'bodyArm',
        'bodyBmi',
        'bodyBmi25',
        'bodyBmi25Legend',
        'bodyGoalStart',
        'bodyGoalTrend',
        'bodyNavyRange',
        'bodyTrendMode',
        'chartBloodTestLevelTooltip',
        'chartLevelTooltip',
        'code',
        'colorOrange',
        'colorPink',
        'deadSpaceStandard',
        'decapeptyl',
        'deliveryFormGram',
        'drawPair',
        'ester',
        'estradiol',
        'firstVial',
        'gel',
        'importPerson',
        'importUnusedCount',
        'intranasal',
        'labSearch',
        'microliters',
        'milliliters',
        'minoxidil',
        'month',
        'name',
        'nav_home',
        'needleTypeStandard',
        'ok',
        'oral',
        'pen',
        'photoOf',
        'pose',
        'reasonImport',
        'scheduleFrequencyTitration',
        'secondVial',
        'sixMonths',
        'snacks',
        'sublingual',
        'syringeTypeStandard',
        'tamoxifen',
        'themeContrastStandard',
        'threeMonths',
        'twoWeeks',
        'vial',
        'week',
      },
    );
  });
}
