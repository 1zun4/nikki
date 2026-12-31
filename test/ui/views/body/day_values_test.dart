import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/body/day_values.dart';
import 'package:mona/ui/views/body/food_values_page.dart';
import 'package:mona/ui/views/body/new_day_values_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../diary.dart';

/// @agent claude-opus-5-6
void main() {
  late Database db;
  late PreferencesService prefs;
  late MeasurementProvider measurements;
  late MealProvider meals;
  late MedicationIntakeProvider intakes;
  late FactProvider facts;

  final now = DateTime.now();
  DateTime at(int ago) => DateTime(now.year, now.month, now.day - ago, 12);
  Date dateOf(int ago) =>
      Date(year: now.year, month: now.month, day: now.day - ago);

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  Future<void> fill(
          WidgetTester tester, Map<int, Map<MeasurementKind, double>> days) =>
      tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        db = await AppDatabase.getInstance().database;
        prefs = await PreferencesService.init();
        final batch = db.batch();
        for (final MapEntry(key: ago, value: values) in days.entries) {
          for (final MapEntry(key: kind, :value) in values.entries) {
            batch.insert(
                'nikki_measurements',
                Measurement(
                  time: at(ago),
                  kind: kind,
                  value: value,
                  unit: kind.dayTotalUnit,
                  source: 'health_connect',
                  key: '${'${at(ago)}'.substring(0, 10)}/${kind.dbName}',
                ).toMap());
          }
        }
        await batch.commit(noResult: true);
        final lists = await db.providers(prefs);
        measurements = lists.measurements;
        meals = lists.meals;
        intakes = lists.intakes;
        facts = FactProvider();
        while (facts.isLoading) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      });

  Future<void> show(WidgetTester tester, Widget page,
      {Size size = const Size(500, 3000),
      AppLocale locale = AppLocale.en,
      double scale = 1}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => LocaleSettings.setLocale(locale));
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: [
        ChangeNotifierProvider<PreferencesService>.value(value: prefs),
        ChangeNotifierProvider<MeasurementProvider>.value(value: measurements),
        ChangeNotifierProvider<MealProvider>.value(value: meals),
        ChangeNotifierProvider<MedicationIntakeProvider>.value(value: intakes),
        ChangeNotifierProvider<FactProvider>.value(value: facts),
        ChangeNotifierProvider(create: (_) => TodayProvider()),
        ChangeNotifierProvider(
            create: (_) =>
                LinkedAppProvider(onStored: () async {}, apps: const [])),
      ],
      child: MaterialApp(
        locale: Locale(locale.languageCode),
        supportedLocales: const [Locale('en'), Locale('de')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: page,
      ),
    ));
    await tester.pumpAndSettle();
  }

  Finder field(String name) => find.byKey(ValueKey('${name}Field'));

  String textOf(WidgetTester tester, String name) => tester
      .widget<EditableText>(
          find.descendant(of: field(name), matching: find.byType(EditableText)))
      .controller
      .text;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('saveDayValuesButton')));
    await settle(tester);
  }

  Future<Map<String, (num, String)>> rows(WidgetTester tester) async => {
        for (final row
            in (await tester.runAsync(() => db.query('nikki_measurements')))!)
          row['kind']! as String: (
            row['value']! as num,
            row['source']! as String
          ),
      };

  const section =
      Scaffold(body: SingleChildScrollView(child: BodyValuesSection()));

  Map<MeasurementKind, double> all(int ago) => {
        MeasurementKind.sleep: 400.0 + ago % 60,
        MeasurementKind.heartRate: 72,
        MeasurementKind.restingHeartRate: 58,
        MeasurementKind.hrv: 45,
        MeasurementKind.systolic: 118,
        MeasurementKind.diastolic: 76,
        MeasurementKind.steps: 8200,
        MeasurementKind.activeEnergy: 320,
        MeasurementKind.water: 1500,
        MeasurementKind.energy: 1800,
      };

  for (final (days, name) in [(0, 'no'), (1, 'one'), (4000, 'many')]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('$name days fit 320 dp in German at $scale', (tester) async {
        await fill(
            tester, {for (var ago = 1; ago <= days; ago++) ago: all(ago)});
        for (final page in <Widget>[
          section,
          DayPage(dateOf(1)),
          NewDayValuesPage(date: dateOf(1)),
        ]) {
          await show(tester, page,
              size: const Size(320, 700), locale: AppLocale.de, scale: scale);
          for (var i = 0; i < 14; i++) {
            expect(tester.takeException(), isNull,
                reason: '${page.runtimeType}');
            await tester.drag(
                find.byType(Scrollable).first, const Offset(0, -500),
                warnIfMissed: false);
            await tester.pump();
          }
        }
      });
    }
  }

  testWidgets('each value has a card with its latest day', (tester) async {
    await fill(tester, {1: all(20), 2: all(2)});
    await show(tester, section, size: const Size(500, 6000));
    for (final text in ['7 h 0 min', '72 bpm', '118/76 mmHg', '8,200']) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    await tester.tap(find.descendant(
      of: find.byKey(const ValueKey('sleepCard')),
      matching: find.text('Sleep'),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(DayPage), findsOneWidget);
  });

  testWidgets('the running day waits, and sleep is drawn in hours',
      (tester) async {
    await fill(tester, {
      0: {MeasurementKind.steps: 300, MeasurementKind.sleep: 360},
      1: {MeasurementKind.steps: 8200, MeasurementKind.sleep: 420},
    });
    await show(tester, section);
    expect(find.text('6 h 0 min'), findsOneWidget);
    List<double> drawn(String card) => [
          for (final spot in tester
              .widget<DatedChart>(find.descendant(
                  of: find.byKey(ValueKey(card)),
                  matching: find.byType(DatedChart)))
              .series
              .single
              .spots)
            spot.y,
        ];
    expect(drawn('stepsCard'), [8200]);
    expect(drawn('sleepCard'), [7, 6]);
  });

  testWidgets('a pressure without its other half says so', (tester) async {
    await fill(tester, {
      1: {MeasurementKind.diastolic: 76}
    });
    await show(tester, section);
    expect(find.text('–/76 mmHg'), findsOneWidget);
  });

  testWidgets('no value has a chart on two pages', (tester) async {
    await fill(tester, {1: all(1)});
    await show(tester, const FoodValuesPage());
    await tester.tap(find.byKey(const ValueKey('foodValueDropdown')));
    await tester.pumpAndSettle();
    expect(find.text(t.protein), findsWidgets);
    for (final kind in BodyValuesSection.charts.expand((kinds) => kinds)) {
      expect(find.text(kind.localizedName), findsNothing, reason: kind.dbName);
    }
  });

  testWidgets('a typed value replaces the fetched one, the others stay',
      (tester) async {
    await fill(tester, {
      1: {MeasurementKind.steps: 8200, MeasurementKind.sleep: 420}
    });
    await show(tester, NewDayValuesPage(date: dateOf(1)));
    expect(textOf(tester, 'steps'), '8200');
    expect(textOf(tester, 'sleepHours'), '7');
    expect(textOf(tester, 'sleepMinutes'), '0');
    await tester.enterText(field('steps'), '9100');
    await tester.enterText(field('systolic'), '118');
    await tester.enterText(field('fat'), '0');
    await tester.pump();
    await save(tester);
    expect(await rows(tester), {
      'steps': (9100, 'manual'),
      'sleep': (420, 'health_connect'),
      'systolic': (118, 'manual'),
      'fat': (0, 'manual'),
    });
  });

  testWidgets('a cleared field asks before it deletes from every source',
      (tester) async {
    await fill(tester, {
      1: {MeasurementKind.steps: 8200, MeasurementKind.sleep: 420}
    });
    await tester.runAsync(() => measurements.add(Measurement(
          time: at(1),
          kind: MeasurementKind.sleep,
          value: 400,
          unit: 'min',
          source: 'yazio',
        )));
    await show(tester, NewDayValuesPage(date: dateOf(1)));
    await tester.enterText(field('sleepHours'), '');
    await tester.enterText(field('sleepMinutes'), '');
    await tester.pump();
    await save(tester);
    expect(find.textContaining('Sleep: YAZIO, Health Connect'), findsOneWidget);
    expect(find.textContaining('Steps'), findsWidgets);
    await tester.tap(find.text(t.cancel));
    await tester.pumpAndSettle();
    expect(find.byType(NewDayValuesPage), findsOneWidget);
    expect(await rows(tester), hasLength(2));

    await save(tester);
    await tester.tap(find.byKey(const ValueKey('confirmDeleteConfirmButton')));
    await settle(tester);
    expect(await rows(tester), {'steps': (8200, 'health_connect')});
  });

  testWidgets('a value that comes from the meals cannot be cleared',
      (tester) async {
    await fill(tester, {
      1: {MeasurementKind.energy: 1500, MeasurementKind.steps: 8200}
    });
    await tester.runAsync(() async {
      await db.mealRepository.insert(Meal(
        day: '${at(1)}'.substring(0, 10),
        daytime: 'lunch',
        name: 'Soup',
        nutrients: const {'energy_kcal': 700},
        source: 'yazio',
        key: 'soup',
      ));
      await meals.fetchMeals();
    });
    await show(tester, NewDayValuesPage(date: dateOf(1)));
    expect(textOf(tester, 'energy'), '700');
    await tester.enterText(field('energy'), '');
    await tester.pump();
    expect(find.text(t.valueFromMeals), findsOneWidget);
    await save(tester);
    expect(await rows(tester), hasLength(2));
    await tester.enterText(field('energy'), '800');
    await tester.pump();
    await save(tester);
    expect((await rows(tester))['energy'], (800, 'manual'));
  });

  testWidgets('impossible values cannot be saved', (tester) async {
    await fill(tester, {});
    await show(tester, NewDayValuesPage(date: dateOf(1)));
    await tester.enterText(field('sleepHours'), '25');
    await tester.enterText(field('steps'), '0');
    await tester.pump();
    expect(find.text(t.valueTooHigh(highest: 24)), findsOneWidget);
    await save(tester);
    expect(await rows(tester), isEmpty);
    expect(find.byType(NewDayValuesPage), findsOneWidget);
  });
}
