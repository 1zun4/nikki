import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/ui/views/home/settings/data/export_for_mona_page.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:patrol/patrol.dart';

import '../test/services/import/mona_backups.dart';
import 'support/helpers.dart';

const _confirm = ValueKey('exportForMonaConfirm');
const _nothingNew = 'Everything in this file is already in Nikki.';

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> importBackup() async {
    await openImport(download(asFile(monaBackup(27))));
    await this(importConfirm).tap();
    await this('8 entries imported').waitUntilVisible();
    await waitUntilGone(this(importConfirm));
  }

  Future<void> openSaveForMona() async {
    await this('Save for Mona').scrollTo().tap();
    await this(_confirm).waitUntilVisible();
  }

  PatrolFinder onPage(Object matching) => this(ExportForMonaPage).$(matching);

  Future<void> expectCount(String title, int count) =>
      onPage(ListTile).containing(title).containing('$count').scrollTo();

  Future<File> saveForMona() async {
    await this('Export Data').tap(settlePolicy: SettlePolicy.noSettle);
    await platform.android
        .waitUntilVisible(AndroidSelector(textStartsWith: 'mona_backup_'));
    await platform.android.pressBack();
    await this(_confirm).waitUntilVisible();
    final folder = Directory(
        join((await getTemporaryDirectory()).path, 'backup_for_mona'));
    return folder.listSync().whereType<File>().single;
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('saves a file for Mona that holds the whole diary', ($) async {
    await $.launchApp();
    await $.importBackup();

    await $.openSaveForMona();
    await $.expectCount('Schedules', 2);
    await $.expectCount('Intakes', 3);
    await $.expectCount('Supplies', 2);
    await $.expectCount('Blood Tests', 1);
    await $.onPage("Mona's backups hold none").scrollTo();
    final file = await $.saveForMona();

    final content = file.readAsStringSync();
    final backup = jsonDecode(content) as Map<String, dynamic>;
    expect((backup['metadata'] as Map)['database_version'], 27);
    expect(content.toLowerCase(), isNot(contains('nikki')));
    for (final table in (monaBackup(27)['data'] as Map).keys) {
      expect(
        {for (final row in rowsOf(backup, table as String)) row['id']},
        {for (final row in rowsOf(monaBackup(27), table)) row['id']},
      );
    }

    final name = download(file.readAsBytesSync());
    await $.goBack();
    await $.openImport(name);
    await $('Mona 1.28.0').waitUntilVisible();
    await $(_nothingNew).waitUntilVisible();
  });

  patrolTest('names the other people, who stay', ($) async {
    await $.launchApp();
    await $.importBackup();
    await $(const ValueKey('settingsHouseholdTile'))
        .$(Text)
        .first
        .scrollTo(scrollDirection: AxisDirection.up)
        .tap();
    await $(const ValueKey('addPerson')).tap();
    await $(const ValueKey('personName')).enterText('Sam');
    await $(const ValueKey('savePerson')).scrollTo().tap();
    await $.waitUntilGone($(const ValueKey('savePerson')));
    await $.goBack();

    await $.openSaveForMona();
    await $('In the file, only from this diary: You').waitUntilVisible();
    await $.expectCount('Schedules', 2);
    await $.onPage('Sam').scrollTo();
    await $.goBack();
    await $.goBack();

    await $.showDiaryOf('Sam');
    await $(Symbols.settings_rounded).tap();
    await $.openSaveForMona();
    await $('In the file, only from this diary: Sam').waitUntilVisible();
    await $.expectCount('Schedules', 0);
    await $.onPage('You').scrollTo();
  });
}
