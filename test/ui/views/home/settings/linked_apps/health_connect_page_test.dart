import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/linked_apps/health_connect.dart';
import 'package:mona/services/linked_apps/health_records.dart';
import 'package:mona/ui/views/home/settings/linked_apps/linked_apps_page.dart';
import 'package:provider/provider.dart';

import '../../../../../services/linked_apps/fake_phone.dart';

/// @agent claude-opus-5-6
void main() {
  late FakePhone phone;
  late LinkedAppProvider provider;
  final yesterday =
      '${DateTime.now().subtract(const Duration(days: 1))}'.substring(0, 10);

  setUpAll(() => initializeDateFormatting('de'));

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    phone = FakePhone()
      ..allowed = {}
      ..hasHistory = false
      ..put(yesterday, MeasurementKind.steps, 7200);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester,
      {AppLocale locale = AppLocale.en,
      Size size = const Size(320, 568),
      double scale = 2}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => LocaleSettings.setLocale(locale));
    await tester.runAsync(() => AppDatabase.getInstance().database);
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
    provider =
        LinkedAppProvider(onStored: () async {}, apps: [HealthConnect(phone)]);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => provider,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const LinkedAppsPage(),
      ),
    ));
    await settle(tester);
  }

  Future<void> show(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 80,
          scrollable: find.byType(Scrollable).first);
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await show(tester, key);
    await tester.tap(find.byKey(ValueKey(key)));
    await settle(tester);
  }

  CheckboxListTile tick(WidgetTester tester, String key) =>
      tester.widget<CheckboxListTile>(find.byKey(ValueKey(key)));

  for (final locale in AppLocale.values
      .where((it) => {'en', 'de'}.contains(it.languageCode))) {
    testWidgets(
        'large ${locale.languageCode} text on a small phone fits, '
        'from choosing to disconnecting', (tester) async {
      await open(tester, locale: locale);
      await tap(tester, 'health_connectChoose');
      for (final value in HealthValue.values) {
        await show(tester, 'health_${value.name}');
        expect(tick(tester, 'health_${value.name}').value, isFalse);
      }
      await tap(tester, 'health_steps');
      await tap(tester, 'health_history');
      await tap(tester, 'healthConnectAllow');
      expect(phone.asked.first, 'ask steps true');
      expect(provider.links.single.isSignedIn, isTrue);
      expect(provider.links.single.problem, isNull);
      final rows = await tester.runAsync(() async =>
          (await AppDatabase.getInstance().database)
              .query('nikki_measurements'));
      expect(rows!.single['value'], 7200);

      phone.allowed = {};
      await tap(tester, 'health_connectSync');
      await show(tester, 'health_connectProblem');
      await tap(tester, 'health_connectChoose');
      await show(tester, 'health_steps');
      expect(find.textContaining(t.healthNotAllowed, findRichText: true),
          findsOneWidget);
      await tester.pageBack();
      await settle(tester);

      await tap(tester, 'health_connectSignOut');
      await tester.tap(find.byKey(const ValueKey('signOutDeleteData')));
      await settle(tester);
      expect(phone.asked.last, 'giveBack');
      expect(provider.links.single.isSignedIn, isFalse);
      final left = await tester.runAsync(() async =>
          (await AppDatabase.getInstance().database)
              .query('nikki_measurements'));
      expect(left, isEmpty);
    });
  }

  testWidgets('nothing ticked asks nothing, nothing allowed connects nothing',
      (tester) async {
    await open(tester, size: const Size(500, 3000), scale: 1);
    await tap(tester, 'health_connectChoose');
    await tap(tester, 'healthConnectAllow');
    expect(phone.asked, isEmpty);

    phone.refused = {...HealthValue.values};
    await tap(tester, 'health_sleep');
    await tap(tester, 'healthConnectAllow');
    expect(phone.asked, ['ask sleep false']);
    expect(find.text(t.healthConnectNothingAllowed), findsOneWidget);
    expect(provider.links.single.isSignedIn, isFalse);
  });

  testWidgets('connecting again waits until the permissions are really gone',
      (tester) async {
    await open(tester, size: const Size(500, 3000), scale: 1);
    phone.revokesWhenClosed = true;
    await tap(tester, 'health_connectChoose');
    await tap(tester, 'health_steps');
    await tap(tester, 'healthConnectAllow');
    await tap(tester, 'health_connectSignOut');
    await tester.tap(find.byKey(const ValueKey('signOutKeepData')));
    await settle(tester);
    await tap(tester, 'health_connectChoose');
    await tap(tester, 'health_steps');
    await tap(tester, 'healthConnectAllow');
    expect(find.text(t.appNeedsRestart(app: 'Health Connect')), findsOneWidget);
    expect(provider.links.single.isSignedIn, isFalse);
  });

  for (final store in [HealthStore.outdated, HealthStore.missing]) {
    testWidgets('a phone where health connect is ${store.name} says so',
        (tester) async {
      phone.store = store;
      await open(tester, locale: AppLocale.de);
      await tap(tester, 'health_connectChoose');
      expect(find.byType(CheckboxListTile), findsNothing);
      final isOutdated = store == HealthStore.outdated;
      expect(
          find.text(
              isOutdated ? t.healthConnectOutdated : t.healthConnectMissing),
          findsOneWidget);
      expect(find.byKey(const ValueKey('healthConnectInstall')),
          isOutdated ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('healthConnectAllow')), findsNothing);
    });
  }

  testWidgets('without the feature the past is not offered', (tester) async {
    phone.offersHistory = false;
    await open(tester, size: const Size(500, 3000), scale: 1);
    await tap(tester, 'health_connectChoose');
    expect(find.byKey(const ValueKey('health_steps')), findsOneWidget);
    expect(find.byKey(const ValueKey('health_history')), findsNothing);
  });

  testWidgets('a choice made while a sync runs is read afterwards',
      (tester) async {
    await open(tester, size: const Size(500, 3000), scale: 1);
    phone
      ..put(yesterday, MeasurementKind.water, 1500)
      ..allowed = {...HealthValue.values};
    final app = provider.links.single.app as HealthConnect;
    await tester.runAsync(() async {
      final link = provider.links.single;
      var hasChosen = false;
      phone.onRead = () async {
        if (hasChosen) return;
        hasChosen = true;
        await provider.connect(
            link, app.tokensFor({HealthValue.steps, HealthValue.water}));
      };
      await provider.connect(link, app.tokensFor({HealthValue.steps}));
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(app.chosenIn(link.tokens), {HealthValue.steps, HealthValue.water});
      final rows = await (await AppDatabase.getInstance().database)
          .query('nikki_measurements');
      expect({for (final row in rows) row['kind']}, {'steps', 'water'});
    });
  });
}
