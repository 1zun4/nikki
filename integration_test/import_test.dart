import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/ui/views/supplies/supply_item_card.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/services/import/mona_backups.dart';
import 'support/helpers.dart';

const _importFromApp = ValueKey('importFromAppTile');
const _importConfirm = ValueKey('importConfirm');
const _backUp = ValueKey('backUpTile');
const _restore = ValueKey('restoreTile');
const _dailyBackup = ValueKey('dailyBackupSwitch');
const _chooseFolder = ValueKey('chooseBackupFolder');
const _navTabLevels = ValueKey('navTabLevels');
const _deleteConsumable = ValueKey('editConsumableItemDelete');

const _nothingNew = 'Everything in this file is already in Nikki.';
const _failed = 'The daily backup failed';

const _storage = '/storage/emulated/0';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  patrolTest('imports a backup of Mona, and the second time nothing',
      ($) async {
    final file = _download(asFile(monaBackup(27)));
    await $.launchApp();

    await _openImport($, file);
    await $('Mona 1.27.0').waitUntilVisible();
    await $(_importConfirm).tap();
    await $('8 entries imported').waitUntilVisible();

    await _closeSettings($);
    await $('Injection').waitUntilVisible();
    expect($('Evening pill'), findsWidgets);
    await $.openIntakes();
    await $('Jan 1, 2026').waitUntilVisible();
    expect($('Jan 6, 2026'), findsOneWidget);
    await $.openSupplies();
    await $('Vial 40 mg/ml').waitUntilVisible();
    expect($(SupplyItemCard).containing('Syringes'), findsOneWidget);
    await $(_navTabLevels).tap();
    await $(find.textContaining('120', findRichText: true)).waitUntilVisible();

    await _goHome($);
    await _openImport($, file);
    await $(_nothingNew).waitUntilVisible();
    await $(_importConfirm).tap();
    expect($(_nothingNew), findsOneWidget);
  });

  patrolTest('replaces an entry only when it is ticked', ($) async {
    await $.launchApp();
    await _import($, asFile(monaBackup(27)));
    final newer = monaBackup(27);
    rowOf(newer, 'medication_schedules', injections)['name'] = 'Shot';
    rowOf(newer, 'medication_schedules', pills)['name'] = 'Capsule';

    await _openImport($, _download(asFile(newer)));
    await $('Name: Injection → Shot').scrollTo().tap();
    await $(_importConfirm).tap();
    await $('1 entry imported').waitUntilVisible();

    await _closeSettings($);
    await $('Shot').waitUntilVisible();
    expect($('Evening pill'), findsWidgets);
    expect($('Capsule'), findsNothing);
  });

  patrolTest('goes back to the backup it writes every day', ($) async {
    final folder = _newFolder();
    await $.launchApp();
    await _import($, asFile(monaBackup(27)));
    await _switchOnDailyBackup($, folder);

    await _closeSettings($);
    await $.openSupplies();
    await $(SupplyItemCard).containing('Syringes').tap();
    await $(_deleteConsumable).tap();
    await $(confirmDeleteButton).tap();
    await $('Vial 40 mg/ml').waitUntilVisible();
    expect($(SupplyItemCard).containing('Syringes'), findsNothing);

    await _goHome($);
    await _openSettings($);
    await $(_restore).scrollTo().tap(settlePolicy: SettlePolicy.noSettle);
    await $.platform.android
        .tap(AndroidSelector(textStartsWith: 'nikki_daily_'));
    await $('Replace your diary?').waitUntilVisible();
    await $(confirmDeleteButton).tap();
    await $('Backup restored').waitUntilVisible();

    await _closeSettings($);
    await $.openSupplies();
    await $(SupplyItemCard).containing('Syringes').waitUntilVisible();
  });

  patrolTest('says on Home when the daily backup failed', ($) async {
    await $.launchApp();
    await _import($, asFile(monaBackup(27)));
    await _switchOnDailyBackup($, _newFolder());
    await _closeSettings($);
    expect($(_failed), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daily_backup_folder',
        '${prefs.getString('daily_backup_folder')}%2FDeleted');
    await prefs.setString('daily_backup_last',
        '${DateTime.now().subtract(const Duration(days: 2))}');
    await $.platform.mobile.pressHome();
    await $.platform.mobile.openApp();

    await $(_failed).waitUntilVisible();
    await $(_failed).tap();
    await $(RegExp('can read your whole diary')).waitUntilVisible();
  });

  patrolTest('shares a backup', ($) async {
    await $.launchApp();
    await _openSettings($);

    await $(_backUp).scrollTo().tap(settlePolicy: SettlePolicy.noSettle);

    await $.platform.android
        .waitUntilVisible(AndroidSelector(textStartsWith: 'nikki_backup_'));
    await $.platform.android.pressBack();
  });
}

/// @agent claude-opus-5-6
String _download(List<int> content) {
  final name = 'mona_${DateTime.now().millisecondsSinceEpoch}.json';
  File('$_storage/Download/$name').writeAsBytesSync(content);
  return name;
}

/// @agent claude-opus-5-6
String _newFolder() {
  final name = 'Nikki ${DateTime.now().millisecondsSinceEpoch}';
  Directory('$_storage/Documents/$name').createSync(recursive: true);
  return name;
}

/// @agent claude-opus-5-6
Future<void> _openSettings(PatrolIntegrationTester $) =>
    $(Symbols.settings_rounded).tap();

/// @agent claude-opus-5-6
Future<void> _closeSettings(PatrolIntegrationTester $) async {
  await $.tester.pageBack();
  await $.pumpAndSettle();
}

/// @agent claude-opus-5-6
Future<void> _goHome(PatrolIntegrationTester $) =>
    $(Symbols.home_rounded).tap();

/// @agent claude-opus-5-6
Future<void> _pick(
  PatrolIntegrationTester $,
  String text, {
  required List<AndroidSelector> way,
}) async {
  final android = $.platform.android;
  try {
    await android.tap(AndroidSelector(text: text),
        timeout: const Duration(seconds: 5));
  } on PatrolActionException {
    for (final selector in [...way, AndroidSelector(text: text)]) {
      await android.tap(selector);
    }
  }
}

/// @agent claude-opus-5-6
Future<void> _openImport(PatrolIntegrationTester $, String file) async {
  if (!$(_importFromApp).exists) await _openSettings($);
  await $(_importFromApp).scrollTo().tap(settlePolicy: SettlePolicy.noSettle);
  await _pick($, file, way: [
    AndroidSelector(contentDescription: 'Show roots'),
    AndroidSelector(text: 'Downloads'),
  ]);
  await $(_importConfirm).waitUntilVisible();
}

/// @agent claude-opus-5-6
Future<void> _import(PatrolIntegrationTester $, List<int> content) async {
  await _openImport($, _download(content));
  await $(_importConfirm).tap();
  await $(RegExp('entries imported')).waitUntilVisible();
}

/// @agent claude-opus-5-6
Future<void> _switchOnDailyBackup(
    PatrolIntegrationTester $, String folder) async {
  await $(_dailyBackup).scrollTo().tap();
  await $(_chooseFolder).tap(settlePolicy: SettlePolicy.noSettle);
  await _pick($, folder, way: [AndroidSelector(text: 'Documents')]);
  await $.platform.android.tap(AndroidSelector(text: 'USE THIS FOLDER'));
  await $.platform.android.tap(AndroidSelector(text: 'ALLOW'));
  await $(RegExp('^In “$folder”, last on')).waitUntilVisible();
}
