import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/linked_apps/health_records.dart';
import 'package:patrol/patrol.dart';

import 'support/helpers.dart';

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> openLinkedApps() async {
    await this(Symbols.settings_rounded).tap();
    await this(const ValueKey('settingsLinkedAppsTile')).scrollTo().tap();
  }

  Future<void> openValues() async {
    await tester.pageBack();
    await pumpAndSettle();
    await tester.pageBack();
    await pumpAndSettle();
    await this(const ValueKey('navTabBody')).tap();
    await this(const ValueKey('bodySectionToggle')).$('Values').first.tap();
  }

  Future<void> see(String text) =>
      this(text).scrollTo(scrollDirection: AxisDirection.down);
}

/// @agent claude-opus-5-6
void main() {
  patrolTest(
      'values of health connect are shown, and a typed one survives a sync',
      ($) async {
    try {
      await $.launchApp();
      await $.openLinkedApps();
      await $(const ValueKey('health_connectChoose')).scrollTo().tap();
      for (final value in HealthValue.values) {
        await $(ValueKey('health_${value.name}')).scrollTo().tap();
      }
      await $(const ValueKey('healthConnectAllow'))
          .scrollTo()
          .tap(settlePolicy: SettlePolicy.noSettle);
      final android = $.platform.android;
      try {
        await android.tap(AndroidSelector(text: 'Get started'),
            timeout: const Duration(seconds: 15));
      } on PatrolActionException {
        debugPrint('Health Connect asks without a welcome page');
      }
      await android.tap(AndroidSelector(text: 'Allow all'));
      await android.tap(AndroidSelector(text: 'Allow'));
      await $(const ValueKey('health_connectSignOut'))
          .waitUntilExists(timeout: const Duration(seconds: 30));
      await $(RegExp('^Last sync'))
          .waitUntilExists(timeout: const Duration(seconds: 60));
      expect($(const ValueKey('health_connectProblem')), findsNothing);

      await $.openValues();
      await $.see('7 h 0 min');
      await $.see('70 bpm');
      await $.see('58 bpm');
      await $.see('45 ms');
      await $.see('118/76 mmHg');
      await $.see('7,200');
      await $.see('1,250 ml');

      await $(const ValueKey('stepsCard')).$('Steps').first.tap();
      await $(const ValueKey('editDayValues')).tap();
      await $(const ValueKey('stepsField')).scrollTo().enterText('9100');
      await $(const ValueKey('saveDayValuesButton')).tap();
      await $('9,100').scrollTo();
      await $.tester.pageBack();
      await $.pumpAndSettle();

      await $.openLinkedApps();
      await $(const ValueKey('health_connectSync')).scrollTo().tap();
      await $(RegExp('^Last sync')).waitUntilVisible();
      await $.openValues();
      await $.see('9,100');
      expect($('7,200'), findsNothing);
    } catch (error) {
      final out = StringBuffer('$error\nDIAG flutter: ');
      for (final it in $.tester
          .widgetList<Text>(find.byType(Text, skipOffstage: false))) {
        out.write('[${it.data ?? it.textSpan?.toPlainText()}] ');
      }
      final rows = await (await AppDatabase.getInstance().database)
          .query('nikki_measurements');
      out.write('\nDIAG rows: ${[
        for (final row in rows)
          '${row['time']} ${row['kind']}=${row['value']} ${row['source']}'
      ]}');
      out.write('\nDIAG native: ');
      void walk(AndroidNativeView it) {
        if ((it.text ?? '').isNotEmpty ||
            (it.contentDescription ?? '').isNotEmpty) {
          out.write(
              '[${it.applicationPackage}|${it.className}|${it.text}|${it.contentDescription}|${it.isEnabled}] ');
        }
        it.children.forEach(walk);
      }

      (await $.platform.android.getNativeViews(null)).roots.forEach(walk);
      throw StateError('$out');
    }
  });
}
