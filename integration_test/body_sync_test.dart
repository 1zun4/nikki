import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:patrol/patrol.dart';

import '../test/services/linked_apps/fake_apps.dart';
import 'support/helpers.dart';

/// @agent claude-opus-5-6
Future<FakeApps> _startFake() async {
  final fake = await FakeApps.start();
  HttpOverrides.global = RoutedToFake(fake);
  addTearDown(() async {
    HttpOverrides.global = null;
    await fake.stop();
  });
  final now = DateTime.now();
  String day(int ago) =>
      '${DateTime(now.year, now.month, now.day - ago)}'.substring(0, 10);
  fake
    ..weighIns = [
      for (var ago = 0; ago < 20; ago++)
        weighIn(
          DateTime(now.year, now.month, now.day - ago - 1, 7, 5),
          70 + ago / 10,
          {'fatRate': 24.5, 'muscleRate': 50.1, 'boneMass': 2.8},
        ),
    ]
    ..eaten = [for (var ago = 1; ago < 4; ago++) eatenDay(day(ago), 1800)]
    ..moved = [
      {'date': day(1), 'steps': 8200, 'energy': 310},
    ]
    ..water = {day(1): 1500}
    ..products = {
      'oats': {
        'name': 'Rolled oats',
        'base_unit': 'g',
        'nutrients': {'energy.energy': 3.7},
      },
    }
    ..diary = {
      for (var ago = 1; ago < 4; ago++)
        day(ago): {
          'products': [
            eatenProduct('entry$ago', 'oats', 60, date: '${day(ago)} 08:10:00'),
          ],
        },
    };
  return fake;
}

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> openLinkedApps() async {
    await this(Symbols.settings_rounded).tap();
    await this(const ValueKey('settingsLinkedAppsTile')).scrollTo().tap();
  }

  Future<void> signIn(String app, String password) async {
    await this(ValueKey('${app}SignIn')).scrollTo().tap();
    await this(const ValueKey('appUserField')).enterText('robin@example.org');
    await this(const ValueKey('appPasswordField')).enterText(password);
    await this(const ValueKey('appSignInButton')).tap();
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('signs in to Mi Fit with a code and shows the weigh-ins',
      ($) async {
    final fake = await _startFake()
      ..codeWanted = '123456';
    await $.launchApp();
    await $.openLinkedApps();

    await $.signIn('mi_fit', 'wrong');
    await $(RegExp('did not accept')).waitUntilVisible();
    await $(const ValueKey('appPasswordField')).enterText(fake.password);
    await $(const ValueKey('appSignInButton')).tap();
    await $(const ValueKey('codeField')).enterText('000000');
    await $(const ValueKey('codeConfirm')).tap();
    await $(RegExp('wrong or has expired')).waitUntilVisible();
    await $(const ValueKey('codeField')).enterText('123456');
    await $(const ValueKey('codeConfirm')).tap();
    await $(RegExp('Last sync')).waitUntilVisible();

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(const ValueKey('navTabBody')).tap();
    await $('Trend weight').waitUntilVisible();
    expect($(RegExp(r'70\.0 kg')), findsWidgets);

    fake.weighIns.insert(0, weighIn(DateTime.now(), 66.6));
    await $.tester
        .fling(find.text('Trend weight').first, const Offset(0, 500), 1500);
    await $.pumpAndSettle();
    await $(RegExp(r'66\.6 kg')).waitUntilExists();

    fake
      ..rejectTokens()
      ..knowsXiaomiPass = false;
    await $.tester
        .fling(find.text('Trend weight').first, const Offset(0, 500), 1500);
    await $.pumpAndSettle();
    await $(const ValueKey('mi_fitNotice')).waitUntilVisible();
    expect($(RegExp(r'66\.6 kg')), findsWidgets);
  });

  patrolTest('syncs YAZIO, keeps the diary on nonsense, signs out with data',
      ($) async {
    final fake = await _startFake();
    await $.launchApp();
    await $.openLinkedApps();
    await $.signIn('yazio', fake.password);
    await $(RegExp('Last sync')).waitUntilVisible();

    final db = await AppDatabase.getInstance().database;
    expect(await db.query('nikki_meals'), hasLength(3));
    expect(await db.query('nikki_measurements', where: "kind = 'steps'"),
        hasLength(1));

    fake.breakWith('nutrients-daily', '<html>');
    await $(const ValueKey('yazioSync')).tap();
    await $(const ValueKey('yazioProblem')).waitUntilVisible();
    expect(await db.query('nikki_meals'), hasLength(3));

    await $(const ValueKey('yazioSignOut')).scrollTo().tap();
    await $(const ValueKey('signOutDeleteData')).tap();
    await $(const ValueKey('yazioSignIn')).waitUntilExists();
    expect(await db.query('nikki_meals'), isEmpty);
    expect(await db.query('nikki_measurements'), isEmpty);
  });
}
