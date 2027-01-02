import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/body/body_page.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/body/days_page.dart';
import 'package:mona/ui/views/body/energy_page.dart';
import 'package:mona/ui/views/body/food.dart';
import 'package:mona/ui/views/body/food_day_card.dart';
import 'package:mona/ui/views/body/food_values_page.dart';
import 'package:mona/ui/views/body/foods_page.dart';
import 'package:mona/ui/views/body/summary_page.dart';
import 'package:mona/ui/views/body/weeks_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../diary.dart';
import '../../../util/test_clock.dart';

/// @agent claude-opus-5-6
void main() {
  late PreferencesService prefs;
  late MeasurementProvider measurements;
  late MealProvider meals;
  late MedicationIntakeProvider intakes;
  late FactProvider facts;

  final now = testNow;
  DateTime at(int ago, [int hour = 0]) =>
      DateTime(now.year, now.month, now.day - ago, hour);
  Date dateOf(int ago) =>
      Date(year: now.year, month: now.month, day: now.day - ago);

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  Future<void> fill(
    WidgetTester tester, {
    int days = 0,
    bool hasGoal = true,
    bool hasBodyFat = true,
    bool hasMacros = true,
    bool isShort = false,
    bool hasTotals = true,
    bool hasSoupEnergy = true,
    int weighedDays = 1000,
  }) async {
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      final db = await AppDatabase.getInstance().database;
      prefs = await PreferencesService.init();
      final batch = db.batch();
      void total(int ago, MeasurementKind kind, double value) => batch.insert(
          'nikki_measurements',
          Measurement(
            time: at(ago, kind.isBody ? 7 : 0),
            kind: kind,
            value: value,
            unit: switch (kind) {
              MeasurementKind.weight => 'kg',
              MeasurementKind.fatPct => '%',
              MeasurementKind.hip => 'cm',
              _ => kind.dayTotalUnit,
            },
            source: kind.isBody ? 'scale' : 'yazio',
          ).toMap());
      for (var ago = 0; ago < days; ago++) {
        if (ago <= weighedDays) {
          total(ago, MeasurementKind.weight, 70 + ago * 0.05);
        }
        if (hasBodyFat) total(ago, MeasurementKind.fatPct, 30);
        if (ago == 10) total(ago, MeasurementKind.hip, 98);
        if (ago % 9 == 4) continue;
        if (hasTotals) {
          total(ago, MeasurementKind.energy, 1800);
          if (hasGoal) total(ago, MeasurementKind.energyGoal, 1900);
          if (hasMacros) total(ago, MeasurementKind.carbs, 200);
          total(ago, MeasurementKind.protein, 90);
          total(ago, MeasurementKind.fat, 70);
          total(ago, MeasurementKind.water, 1500);
          total(ago, MeasurementKind.steps, 12345);
          total(ago, MeasurementKind.activeEnergy, 410);
        }
        for (final (daytime, name, producer, kcal, fiber) in [
          ('breakfast', 'Rolled oats', 'Example Mill', 400.0, 8.0),
          (
            'lunch',
            isShort
                ? 'Pasta'
                : 'Vollkornnudelauflauf mit Spinat und Kirschtomaten',
            'Donaudampfschifffahrtskantine',
            800.0,
            6.0
          ),
          ('dinner', 'Lentil soup', null, 500.0, null),
          ('snack', 'Apple', null, 100.0, 2.4),
        ]) {
          batch.insert(
              'nikki_meals',
              Meal(
                day: '${at(ago)}'.substring(0, 10),
                time: at(ago, 12),
                daytime: daytime,
                name: name,
                producer: producer,
                food: name,
                amount: daytime == 'dinner' ? 1.5 : 120,
                unit: daytime == 'dinner' ? 'portion' : 'g',
                nutrients: {
                  if (hasSoupEnergy || daytime != 'dinner') 'energy_kcal': kcal,
                  if (fiber != null) 'fiber_g': fiber,
                  'salt_g': 1.25,
                },
                source: 'yazio',
                key: '$ago/$daytime',
              ).toMap());
        }
      }
      await batch.commit(noResult: true);
      if (days > 0) {
        await db.intakeRepository.insert(MedicationIntake(
          takenDateTime: at(1, 20).toUtc(),
          takenTimeZone: 'Europe/Paris',
          takenDose: Decimal.fromInt(2),
          molecule: KnownMolecules.estradiol,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        ));
      }
      final lists = await db.providers(prefs);
      measurements = lists.measurements;
      meals = lists.meals;
      intakes = lists.intakes;
      facts = FactProvider();
      while (facts.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
  }

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    bool dark = false,
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) async {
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
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('de')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData.light(useMaterial3: true),
        darkTheme: ThemeData.dark(useMaterial3: true),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, inner) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: withMaterialUiTheme(
            scheme: Theme.of(context).colorScheme,
            child: inner!,
          ),
        ),
        home: page,
      ),
    ));
    await tester.pumpAndSettle();
  }

  void useSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  String summaryText(WidgetTester tester) => tester
      .widget<SelectableText>(find.byKey(const ValueKey('summaryText')))
      .data!;

  const section = Scaffold(
    body: SingleChildScrollView(child: BodyFoodSection()),
  );

  for (final (days, name) in [(0, 'empty'), (100, 'full')]) {
    for (final width in [320.0, 412.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgetsAtNoon('$name pages fit $width dp in German at $scale',
            (tester) async {
          useSize(tester, Size(width, 900));
          await LocaleSettings.setLocale(AppLocale.de);
          addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
          await fill(tester, days: days);
          for (final page in <Widget>[
            const Scaffold(body: BodyPage()),
            section,
            DayPage(dateOf(1)),
            const DaysPage(),
            const FoodsPage(),
            const WeeksPage(),
            const FoodValuesPage(),
            const EnergyPage(),
            const SummaryPage(),
            if (days > 0)
              FoodPage(eatenFoods(foodDays(const [], meals.meals)).first),
          ]) {
            await show(tester, page,
                dark: true, textScale: scale, locale: const Locale('de'));
            final scrollable = find.byType(Scrollable);
            for (var i = 0; i < 12; i++) {
              if (scrollable.evaluate().isNotEmpty) {
                await tester.drag(scrollable.first, const Offset(0, -700),
                    warnIfMissed: false);
              }
              await tester.pump();
              final problem = tester.takeException();
              expect(problem, isNull,
                  reason:
                      '${page.runtimeType} ${problem is FlutterError ? problem.toStringDeep() : ''}');
            }
            for (final type in [IconButton, FilterChip, ListTile]) {
              for (final it in find.byType(type).evaluate()) {
                expect(it.size!.height, greaterThanOrEqualTo(48));
              }
            }
          }
        });
      }
    }
  }

  testWidgetsAtNoon('the section shows the day, averages, shares and foods',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, days: 100, isShort: true);
    await show(tester, section);

    expect(find.text('Today so far'), findsOneWidget);
    expect(find.text('Average of 27 logged days'), findsOneWidget);
    expect(find.text('Goal 1,900 kcal'), findsOneWidget);
    expect(find.text('27 of 27 days'), findsOneWidget);
    expect(find.text('Longest run up to the goal'), findsOneWidget);
    expect(find.text('Run up to now'), findsOneWidget);
    expect(
        find.textContaining(RegExp(r'^\d+ entered days$')), findsNWidgets(2));
    expect(find.text('44 %'), findsWidgets);
    expect(find.text('Pasta'), findsOneWidget);
    expect(find.textContaining('kcal a day'), findsOneWidget);
    expect(find.textContaining('12,345'), findsWidgets);

    await tester.tap(find
        .descendant(
          of: find.byKey(const ValueKey('weekdayToggle')),
          matching: find.text('Steps'),
        )
        .first);
    await tester.pumpAndSettle();
    expect(find.text('12,345'), findsNWidgets(9));
  });

  testWidgetsAtNoon('without a goal nothing speaks of one', (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, days: 60, hasGoal: false);
    for (final page in <Widget>[
      section,
      DayPage(dateOf(1)),
      const WeeksPage(),
      const SummaryPage(),
    ]) {
      await show(tester, page);
      expect(find.textContaining(RegExp('goal', caseSensitive: false)),
          findsNothing);
    }
  });

  testWidgetsAtNoon('the day shows everything and steps to its neighbours',
      (tester) async {
    useSize(tester, const Size(500, 4000));
    await fill(tester, days: 20, isShort: true);
    await show(tester, DayPage(dateOf(1)));
    expect(find.text('1,800 kcal'), findsOneWidget);
    expect(find.text('Pasta'), findsOneWidget);
    expect(find.text('1.5 portions'), findsOneWidget);
    expect(find.text('120 g · Example Mill'), findsOneWidget);
    expect(find.text('16.4 g'), findsOneWidget);
    expect(
        find.text('Without 1 entry that has no value for it'), findsOneWidget);
    expect(find.text('Trend weight'), findsOneWidget);
    expect(find.textContaining('Estradiol'), findsOneWidget);
    expect(find.byType(FactTile), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('laterDay')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Estradiol'), findsNothing);
    expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('laterDay')))
            .onPressed,
        isNull);

    await show(tester, DayPage(dateOf(4)));
    expect(find.text('Weight'), findsOneWidget);
    expect(find.textContaining('kcal'), findsNothing);
  });

  testWidgetsAtNoon('a day without shares has no fact about them',
      (tester) async {
    useSize(tester, const Size(500, 4000));
    await fill(tester, days: 3, hasMacros: false);
    await show(tester, DayPage(dateOf(1)));
    expect(find.text('1,800 kcal'), findsOneWidget);
    expect(find.byType(FactTile), findsNothing);
  });

  testWidgetsAtNoon('filters narrow the days down', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 20);
    await show(tester, const DaysPage());
    expect(find.text('20 days'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(DayFilter.food)));
    await tester.pumpAndSettle();
    expect(find.text('18 days'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(DayFilter.tape)));
    await tester.pumpAndSettle();
    expect(find.text('1 day'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(DayFilter.doses)));
    await tester.pumpAndSettle();
    expect(find.text('No day has all of this.'), findsOneWidget);
  });

  testWidgetsAtNoon('search finds a food and its days', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 20);
    await show(tester, const FoodsPage());
    await tester.enterText(
        find.byKey(const ValueKey('foodSearchField')), 'mill OATS');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    await tester.tap(find.text('Rolled oats'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('400 kcal on average each time'), findsOneWidget);
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    expect(find.byType(DayPage), findsOneWidget);
  });

  testWidgetsAtNoon(
      'energy leads to formula and source, or says what is missing',
      (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 60);
    await show(tester, const EnergyPage());
    expect(find.textContaining('Counted from weigh-ins on 28 days.'),
        findsOneWidget);
    for (final (id, count) in [
      ('expenditure', 2),
      ('intake', 0),
      ('balance', 2),
      ('resting', 1),
    ]) {
      await tester.tap(find.byKey(ValueKey('energy_$id')));
      await tester.pumpAndSettle();
      expect(find.text('How this is calculated'), findsOneWidget);
      expect(find.byType(FactTile), findsNWidgets(count), reason: id);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    expect(find.text('Still needed for an estimate'), findsNothing);
  });

  testWidgetsAtNoon('the balance is what its formula gives', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 60);
    await show(tester, const EnergyPage());
    await tester.tap(find.byKey(const ValueKey('energy_balance')));
    await tester.pumpAndSettle();
    final line = tester
        .widget<Text>(find.textContaining('÷ 4.184'))
        .data!
        .replaceAll(',', '');
    final numbers = [
      for (final it in RegExp(r'-?\d+(\.\d+)?').allMatches(line))
        double.parse(it[0]!),
    ];
    final [fat, fatKJ, lean, leanKJ, kJPerKcal, days, kcal] = numbers;
    expect((fat * fatKJ + lean * leanKJ) / kJPerKcal / days, closeTo(kcal, 3));
    expect(line, contains('39500 kJ'));
    expect(find.textContaining('starting at 71.40 kg'), findsOneWidget);
    expect(
        find.textContaining('30.0 % of 71.40 kg = 21.42 kg'), findsOneWidget);
  });

  testWidgetsAtNoon('the estimate says what it is and is not', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 60);
    await show(tester, const EnergyPage());
    expect(find.textContaining('not measured'), findsOneWidget);
    expect(find.textContaining('how much you should eat'), findsOneWidget);
    expect(find.textContaining('Food that is not logged'), findsOneWidget);
    expect(find.textContaining('Counted from weigh-ins on 28 days'),
        findsOneWidget);
  });

  testWidgetsAtNoon('too short a span of weigh-ins is told', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 60, weighedDays: 12);
    await show(tester, const EnergyPage());
    expect(find.textContaining('So far on 12, 11 days apart'), findsOneWidget);
  });

  testWidgetsAtNoon('shares name their source and the entries they leave out',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, days: 60, hasSoupEnergy: false);
    await show(tester, section);
    expect(find.byType(FactTile), findsOneWidget);
    expect(find.text('Without 52 entries that have no value for it'),
        findsNWidgets(2));
  });

  testWidgetsAtNoon('without shares the section names no source',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, days: 60, hasMacros: false);
    await show(tester, section);
    expect(find.byType(FactTile), findsNothing);
  });

  testWidgetsAtNoon('toggles keep their size and show what is selected',
      (tester) async {
    useSize(tester, const Size(320, 900));
    await LocaleSettings.setLocale(AppLocale.de);
    addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
    await fill(tester, days: 30);
    for (final scale in [1.0, 2.0]) {
      await show(tester, const Scaffold(body: BodyPage()),
          textScale: scale, locale: const Locale('de'));
      final toggle = find.byKey(const ValueKey('bodySectionToggle'));
      final food = find.descendant(of: toggle, matching: find.text('Essen'));
      final scrollable =
          tester.widget<Scrollable>(find.byType(Scrollable).first);
      if (scale == 1) {
        expect(scrollable.axisDirection, AxisDirection.down);
      } else {
        expect(tester.getRect(toggle).height, greaterThanOrEqualTo(48));
        expect(tester.getRect(food.first).height,
            closeTo(tester.getSize(food.first).height, 0.1));
      }
      await tester.ensureVisible(food.first);
      await tester.pumpAndSettle();
      await tester.tap(food.first);
      await tester.pumpAndSettle();
      expect(find.byType(BodyFoodSection), findsOneWidget);
      final rect = tester.getRect(food.first);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320));
      final weekdays = find.byKey(const ValueKey('weekdayToggle'));
      if (scale > 1) {
        expect(tester.getRect(weekdays).height, greaterThanOrEqualTo(48));
      }
    }
  });

  testWidgetsAtNoon('every tab is on the screen once it is chosen',
      (tester) async {
    useSize(tester, const Size(320, 900));
    await fill(tester, days: 30);
    for (final (locale, language) in [
      (AppLocale.en, 'en'),
      (AppLocale.de, 'de'),
    ]) {
      await LocaleSettings.setLocale(locale);
      addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
      await show(tester, const Scaffold(body: BodyPage()),
          textScale: 2, locale: Locale(language));
      for (final name in [
        t.dayValues,
        t.bodyFood,
        t.bodyProgress,
        t.bodyTape,
        t.bodyOverview,
      ]) {
        final tab = find
            .descendant(
              of: find.byKey(const ValueKey('bodySectionToggle')),
              matching: find.text(name),
            )
            .first;
        await tester.ensureVisible(tab);
        await tester.pumpAndSettle();
        await tester.tap(tab);
        await tester.pumpAndSettle();
        final rect = tester.getRect(tab);
        final seen = rect.intersect(const Rect.fromLTRB(8, 0, 312, 900));
        expect(seen.width, greaterThanOrEqualTo(math.min(rect.width, 296)),
            reason: name);
        if (name == t.bodyProgress) {
          expect(rect.center.dx, closeTo(160, 30), reason: name);
        }
      }
    }
  });

  testWidgetsAtNoon('toggles are 48 dp high', (tester) async {
    useSize(tester, const Size(900, 900));
    await fill(tester, days: 30);
    await show(tester, const Scaffold(body: BodyPage()));
    expect(
        tester.getRect(find.byKey(const ValueKey('bodySectionToggle'))).height,
        48);
  });

  testWidgetsAtNoon('the axes of a chart stay apart in large text',
      (tester) async {
    useSize(tester, const Size(320, 1200));
    await fill(tester, days: 60);
    await show(tester, const FoodValuesPage(), textScale: 2);
    final labels = tester.widgetList<Text>(find.descendant(
        of: find.byType(LineChart), matching: find.byType(Text)));
    expect(labels, isNotEmpty);
    expect(labels.every((it) => it.textScaler!.scale(10) <= 13), isTrue);
    expect(labels.where((it) => it.data!.contains(' ')).length,
        lessThanOrEqualTo(3));
  });

  testWidgetsAtNoon('a day without a total tells which entries it leaves out',
      (tester) async {
    useSize(tester, const Size(500, 4000));
    await fill(tester, days: 3, hasTotals: false, hasSoupEnergy: false);
    await show(tester, DayPage(dateOf(1)));
    expect(
        find.descendant(
          of: find.byType(FoodDayCard),
          matching: find.text('Without 1 entry that has no value for it'),
        ),
        findsOneWidget);
  });

  testWidgetsAtNoon('the average of a food counts only times with a value',
      (tester) async {
    await fill(tester);
    Meal soup(String key, Map<String, double> nutrients) => Meal(
          day: '2026-03-0$key',
          daytime: 'lunch',
          name: 'Soup',
          nutrients: nutrients,
          source: 'yazio',
          key: key,
        );
    final days = foodDays(const [], [
      soup('1', {'energy_kcal': 300}),
      soup('2', {'energy_kcal': 500}),
      soup('3', {}),
    ]);
    await show(tester, FoodPage(eatenFoods(days).single));
    expect(
        find.textContaining('400 kcal on average each time'), findsOneWidget);
  });

  testWidgetsAtNoon('a week shows its weight', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 30);
    await show(tester, const WeeksPage());
    expect(find.textContaining(RegExp(r'7\d\.\d kg')), findsWidgets);
  });

  testWidgetsAtNoon('no body fat, no estimate', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 60, hasBodyFat: false);
    await show(tester, const EnergyPage());
    expect(find.text('Still needed for an estimate'), findsOneWidget);
    expect(find.textContaining('Body fat, at least once'), findsOneWidget);
    expect(find.byKey(const ValueKey('energy_expenditure')), findsNothing);
    expect(find.byKey(const ValueKey('energy_intake')), findsOneWidget);
  });

  testWidgetsAtNoon('the summary holds only what is known', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 60);
    await show(tester, const SummaryPage());
    final text = summaryText(tester);
    expect(text, contains('Average of 27 logged days'));
    expect(text, contains('Breakfast 22 %, Lunch 44 %'));
    expect(text, contains('Expenditure: '));
    expect(text, contains('Body fat'));
    expect(text, isNot(contains('null')));
    expect(text, isNot(contains('Estradiol')));
  });

  testWidgetsAtNoon('the summary leaves out what is missing', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, days: 60, hasBodyFat: false);
    await show(tester, const SummaryPage());
    final text = summaryText(tester);
    expect(text, contains('Average of 27 logged days'));
    expect(text, isNot(contains('Expenditure')));
    expect(text, isNot(contains('Body fat')));
  });

  testWidgetsAtNoon('a value can be followed over time', (tester) async {
    useSize(tester, const Size(500, 1200));
    await fill(tester, days: 60);
    await show(tester, const FoodValuesPage());
    await tester.tap(find.byKey(const ValueKey('foodValueDropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fiber').last);
    await tester.pumpAndSettle();
    expect(find.text('No values in this time.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('foodValueDropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salt').last);
    await tester.pumpAndSettle();
    expect(find.text('No values in this time.'), findsNothing);
  });

  testWidgetsAtNoon('a line ends where more than a week is missing',
      (tester) async {
    useSize(tester, const Size(500, 600));
    await fill(tester);
    await show(
      tester,
      Scaffold(
        body: DatedChart(
          origin: dateOf(60),
          locale: 'en',
          series: [
            BodyChartSeries(
              label: 'Energy',
              color: Colors.blue,
              spots: [
                for (final day in [0, 7, 15, 30, 31])
                  FlSpot(day.toDouble(), 1800),
              ],
            ),
          ],
        ),
      ),
    );
    final data = tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(data.clipData.any, isFalse);
    final bar = data.lineBarsData.single;
    expect([
      for (final spot in bar.spots) spot.isNull() ? null : spot.x,
    ], [
      0,
      7,
      null,
      15,
      null,
      30,
      31
    ]);
    expect([
      for (final spot in bar.spots)
        if (spot.isNotNull() && bar.dotData.checkToShowDot(spot, bar)) spot.x,
    ], [
      15
    ]);
  });

  testWidgetsAtNoon('cards that open something are buttons', (tester) async {
    final semantics = tester.ensureSemantics();
    useSize(tester, const Size(500, 6000));
    await fill(tester, days: 60);
    await show(tester, section);
    expect(
      tester.getSemantics(find.text('Today so far')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('Average of 27 logged days')),
      isSemantics(isButton: false, hasTapAction: false),
    );
    await show(tester, const Scaffold(body: BodyPage()));
    for (final text in ['Trend weight', 'Body fat']) {
      expect(
        tester.getSemantics(find.text(text).first),
        isSemantics(isButton: true, hasTapAction: true),
        reason: text,
      );
    }
    semantics.dispose();
  });

  testWidgetsAtNoon('steps and water say which days they count',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, days: 60);
    await tester.runAsync(() async {
      final db = await AppDatabase.getInstance().database;
      await db.insert(
          'nikki_measurements',
          Measurement(
            time: at(4),
            kind: MeasurementKind.steps,
            value: 12345,
            unit: '',
            source: 'yazio',
          ).toMap());
      measurements = (await db.providers(prefs)).measurements;
    });
    await show(tester, section);
    expect(find.text('Average of 27 logged days'), findsOneWidget);
    expect(find.text('Steps, average of 28 days with a value'), findsOneWidget);
    expect(find.text('Water, average of 27 days with a value'), findsOneWidget);
    expect(find.text('No more than the calorie goal'), findsOneWidget);
    expect(
        find.textContaining(RegExp(r'Steps 12,345 on \d days?')), findsWidgets);
    await show(tester, const SummaryPage());
    expect(summaryText(tester),
        contains('Steps, average of 28 days with a value: 12,345'));
  });

  testWidgetsAtNoon('the summary page names the sources of what it holds',
      (tester) async {
    useSize(tester, const Size(500, 4000));
    for (final (hasMacros, hasBodyFat, count) in [
      (true, true, 3),
      (true, false, 1),
      (false, true, 2),
    ]) {
      await fill(tester,
          days: 60, hasMacros: hasMacros, hasBodyFat: hasBodyFat);
      await show(tester, const SummaryPage());
      expect(find.byType(FactTile), findsNWidgets(count));
      await tester
          .runAsync(() async => (await AppDatabase.getInstance().database)
            ..delete('nikki_measurements')
            ..delete('nikki_meals')
            ..delete('medication_intakes'));
    }
  });
}
