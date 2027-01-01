import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/supplies/supply_item_card.dart';
import 'package:path_provider/path_provider.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

/// @agent claude-opus-5-6
class _CertificatePicker extends FileSelectorPlatform {
  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/certificate.pdf');
    await file.writeAsString('%PDF-1.4 invented');
    return XFile(file.path);
  }
}

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  Future<void> type(String key, String text) =>
      this(ValueKey(key)).scrollTo().enterText(text);

  Future<void> leavePage() => this(find.byWidgetPredicate(
        (it) => it is BackButton || it is CloseButton,
      )).tap();

  Future<void> addDailySchedule() async {
    await openSchedules();
    await this(Symbols.add_rounded).tap();
    await type('newScheduleName', 'Daily shot');
    await pickCompound('Tirzepatide');
    await this(DropdownButtonFormField<AdministrationRoute>).tap();
    await this('Injection').last.tap();
    await type('newScheduleAmount', '1');
    await tapKey('newScheduleNext');
    await tapKey('addNotificationTile');
    await this('OK').last.tap();
    await tapKey('newScheduleSave');
    await this(ListTile).containing('Daily shot').waitUntilVisible();
    await leavePage();
    await leavePage();
  }

  Future<void> addPack() async {
    await openSupplies();
    await this(Symbols.add_rounded).tap();
    await type('newItemName', 'Tirzepatide 10');
    await tapKey('newItemVial');
    await pickCompound('Tirzepatide');
    await type('vialAmount', '10');
    await type('vialVolume', '2');
    await type('vialCount', '3');
    await this(const ValueKey('groupAsBatch')).scrollTo();
    await tapKey('newVialAdd');
    await this(SupplyCard).first.waitUntilVisible();
  }

  Future<List<String>> reminders() async => [
        for (final it in await NotificationService().pendingNotifications())
          '${it.title}: ${it.body}',
      ];
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('a pack of three vials runs low', ($) async {
    FileSelectorPlatform.instance = _CertificatePicker();
    await $.launchApp();
    await $.tester
        .element(find.byIcon(Symbols.settings_rounded))
        .read<PreferencesService>()
        .setNotificationsEnabled(true);
    await $.addDailySchedule();
    await $.addPack();

    await $('3 of 3 unopened').scrollTo().tap();
    await $('3 of 3').waitUntilVisible();
    await $.tapKey('batchPart_0');
    await $.tapKey('putInUse');
    await $.pumpAndSettle();
    await $.leavePage();
    await $('2 of 3').waitUntilVisible();

    await $.tapKey('batchPart_1');
    await $.tapKey('discardVial');
    await $.pumpAndSettle();
    await $.leavePage();
    await $('1 of 3').waitUntilVisible();
    await $.tapKey('batchPart_2');
    await $.tapKey('discardVial');
    await $.pumpAndSettle();
    await $.leavePage();
    await $('0 of 3').waitUntilVisible();

    await $.tapKey('batchPart_0');
    await $.tapKey('adjustVial');
    await $.type('adjustVialVolume', '0.4');
    await $.tapKey('adjustVialSave');
    await $('2 doses left').scrollTo();
    await $('Running low').scrollTo();

    await $.tapKey('chooseFile');
    await $('certificate.pdf').scrollTo();
    await $.leavePage();
    await $.leavePage();

    await $(const ValueKey('navTabHome')).tap();
    await $(find.textContaining('Running low')).waitUntilVisible();
    await $(find.textContaining('Not enough for the dose on'))
        .waitUntilVisible();

    var reminders = <String>[];
    for (var i = 0; i < 50 && reminders.isEmpty; i++) {
      await $.pump(const Duration(milliseconds: 200));
      reminders = [
        for (final it in await $.reminders())
          if (it.startsWith('Tirzepatide 10: Not enough for the dose on')) it,
      ];
    }
    expect(reminders, hasLength(1));
  });
}
