import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/body/body_settings_page.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/forecast_page.dart';
import 'package:mona/ui/views/body/forecast_plan_page.dart';
import 'package:mona/ui/views/body/titled_card.dart';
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
  String? fontFamily;

  final now = testNow;
  Date dateOf(int ahead) =>
      Date(year: now.year, month: now.month, day: now.day + ahead);

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  Future<void> fill(
    WidgetTester tester, {
    bool hasData = true,
    double? heightCm = 170,
    double? goalKg,
    double? goalStartKg,
    int lastEntry = 1,
    bool hasMacros = false,
    ForecastPlan? plan,
    WeightUnit unit = WeightUnit.kg,
  }) =>
      tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        final db = await AppDatabase.getInstance().database;
        await db.delete('nikki_measurements');
        prefs = await PreferencesService.init();
        final batch = db.batch();
        for (var ago = 1; hasData && ago <= 28; ago++) {
          for (final (kind, value, name) in [
            (MeasurementKind.weight, 70 + ago * 0.05, 'kg'),
            (MeasurementKind.fatPct, 30.0, '%'),
            (MeasurementKind.energy, 1900.0, 'kcal'),
            if (hasMacros) ...[
              (MeasurementKind.carbs, 200.0, 'g'),
              (MeasurementKind.protein, 90.0, 'g'),
              (MeasurementKind.fat, 70.0, 'g'),
            ],
          ]) {
            batch.insert(
                'nikki_measurements',
                Measurement(
                  time: DateTime(now.year, now.month,
                      now.day - ago - lastEntry + 1, 0, 30),
                  kind: kind,
                  value: value,
                  unit: name,
                  source: 'manual',
                ).toMap());
          }
        }
        await batch.commit(noResult: true);
        await prefs.setHeightCm(heightCm);
        await prefs.setGoalWeightKg(goalKg, startKg: goalStartKg);
        await prefs.setForecastPlan(plan);
        await prefs.setHrtStartDate(null);
        await prefs.setWeightUnit(unit);
        final lists = await db.providers(prefs);
        measurements = lists.measurements;
        meals = lists.meals;
        intakes = lists.intakes;
        facts = FactProvider();
        while (facts.isLoading) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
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
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('de')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData.light(useMaterial3: true).copyWith(
          textTheme: ThemeData.light().textTheme.apply(fontFamily: fontFamily),
        ),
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

  Future<void> useGerman() async {
    await LocaleSettings.setLocale(AppLocale.de);
    addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
  }

  final plan = ForecastPlan(
    intakeKcal: 1700,
    activityKcal: 100,
    start: dateOf(7),
    end: PlanEnd.atGoal,
    transitionWeeks: 8,
    surplusKcal: 100,
    hormones: HormoneTherapy.transWomen,
  );

  Iterable<String> valuesIn(WidgetTester tester, String title) => tester
      .widgetList<ValueRow>(find.descendant(
        of: find.ancestor(
            of: find.text(title), matching: find.byType(TitledCard)),
        matching: find.byType(ValueRow),
      ))
      .map((row) => row.value);

  for (final width in [320.0, 412.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgetsAtNoon('pages fit $width dp in German at $scale',
          (tester) async {
        useSize(tester, Size(width, 900));
        await useGerman();
        Future<void> check(Widget page) async {
          await show(tester, page,
              textScale: scale, locale: const Locale('de'));
          for (var i = 0; i < 12; i++) {
            await tester.drag(
                find.byType(Scrollable).first, const Offset(0, -600),
                warnIfMissed: false);
            await tester.pump();
            expect(tester.takeException(), isNull);
          }
        }

        await fill(tester, goalKg: 66, plan: plan);
        await tester.runAsync(() => prefs.setHrtStartDate(dateOf(-100)));
        await check(const ForecastPage());
        await check(const ForecastPlanPage());
        for (final id in [
          'resting',
          'digestion',
          'activity',
          'tissue',
          'hormones',
          'range',
          'leftOut',
        ]) {
          await show(tester, const ForecastPage(),
              textScale: scale, locale: const Locale('de'));
          await tester.scrollUntilVisible(
              find.byKey(ValueKey('forecast_$id')), 300,
              scrollable: find.byType(Scrollable).first);
          await tester.ensureVisible(find.byKey(ValueKey('forecast_$id')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(ValueKey('forecast_$id')));
          await tester.pumpAndSettle();
          expect(find.text('So wird gerechnet'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: id);
        }
        await fill(tester, hasData: false, heightCm: null, plan: plan);
        await check(const ForecastPage());
        await fill(tester, goalKg: 50);
        await check(const ForecastPage());
      });
    }
  }

  group('in the font of the phone at 320 dp', () {
    setUpAll(() async {
      final fonts = '${Platform.environment['FLUTTER_ROOT']}'
          '/bin/cache/artifacts/material_fonts';
      final loader = FontLoader('Roboto');
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    });
    setUp(() => fontFamily = 'Roboto');
    tearDown(() => fontFamily = null);

    for (final locale in AppLocale.values
        .where((it) => it == AppLocale.en || it == AppLocale.de)) {
      testWidgetsAtNoon(
          'no word is cut or broken in ${locale.languageCode} at 2.0',
          (tester) async {
        useSize(tester, const Size(320, 7000));
        await LocaleSettings.setLocale(locale);
        addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
        Future<void> check(Widget page) async {
          await show(tester, page,
              textScale: 2, locale: Locale(locale.languageCode));
          final shared = {
            for (final part in [
              find.byType(FactTile),
              find.byKey(const ValueKey('saveForecastPlan')),
              find.byKey(const ValueKey('deleteForecastPlan')),
            ])
              for (final element in find
                  .descendant(of: part, matching: find.byType(RichText))
                  .evaluate())
                element.renderObject,
          };
          for (final text
              in tester.allRenderObjects.whereType<RenderParagraph>()) {
            if (shared.contains(text)) continue;
            final plain = text.text.toPlainText();
            expect(text.didExceedMaxLines, isFalse, reason: plain);
            for (final word in RegExp(r'[^\s-]+').allMatches(plain)) {
              final lines = text
                  .getBoxesForSelection(TextSelection(
                    baseOffset: word.start,
                    extentOffset: word.end,
                  ))
                  .map((box) => box.top.round())
                  .toSet();
              expect(lines.length, lessThan(2), reason: word[0]);
            }
          }
        }

        await fill(tester, goalKg: 66, plan: plan);
        await tester.runAsync(() => prefs.setHrtStartDate(dateOf(-100)));
        await check(const ForecastPage());
        await check(const ForecastPlanPage());
        await fill(tester, hasData: false, heightCm: null, plan: plan);
        await check(const ForecastPage());
        await fill(tester, goalKg: 50);
        await check(const ForecastPage());
      });
    }

    for (final width in [320.0, 360.0, 412.0]) {
      testWidgetsAtNoon('the dates below the chart keep apart at $width dp',
          (tester) async {
        useSize(tester, Size(width, 7000));
        await useGerman();
        await fill(tester);
        await show(tester, const ForecastPage(), locale: const Locale('de'));
        for (final range in BodyChartRange.values) {
          await tester.tap(find.text(range.label).first);
          await tester.pumpAndSettle();
          final dates = [
            for (final element in find
                .descendant(
                  of: find.byType(BodyLineChart),
                  matching: find.textContaining(RegExp(
                      r'^\d+\. [A-Zä-ü]+\.?$| 20\d\d$',
                      caseSensitive: false)),
                )
                .evaluate())
              tester.getRect(find.byWidget(element.widget)),
          ]..sort((a, b) => a.left.compareTo(b.left));
          expect(dates.length, greaterThan(1), reason: range.label);
          for (var i = 1; i < dates.length; i++) {
            expect(dates[i].left, greaterThan(dates[i - 1].right + 4),
                reason: range.label);
          }
          expect(
              dates.last.right,
              lessThanOrEqualTo(
                  tester.getRect(find.byType(BodyLineChart)).right));
        }
      });
    }
  });

  testWidgetsAtNoon(
      'without a plan the page shows a range of the present course',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester);
    await show(tester, const ForecastPage());
    expect(find.text('Calculate a change'), findsOneWidget);
    expect(find.textContaining('Your plan'), findsNothing);
    expect(find.textContaining(RegExp('goal', caseSensitive: false)),
        findsNothing);
    final values = [...valuesIn(tester, 'Present course: Weight')];
    expect(values, hasLength(5));
    expect(values, everyElement(matches(r'^\d+\.\d – \d+\.\d kg$')));
    expect(find.text(formatFullDate(dateOf(28), 'en')), findsOneWidget);

    await tester.tap(find.text('Fat mass').first);
    await tester.pumpAndSettle();
    final fat = valuesIn(tester, 'Present course: Fat mass');
    expect(fat, hasLength(5));
    expect(fat.first, matches(r'^(19|20)\.\d – (19|20)\.\d kg$'));
  });

  testWidgetsAtNoon('dates count from today when the last entry is older',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, lastEntry: 6);
    await show(tester, const ForecastPage());
    for (final ahead in [28, 84, 182, 365, 730]) {
      expect(find.text(formatFullDate(dateOf(ahead), 'en')), findsOneWidget);
    }
  });

  testWidgetsAtNoon(
      'the goal is a line for the weight only, stages say what is used',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, goalKg: 66, plan: plan);
    await tester.runAsync(() => prefs.setHrtStartDate(dateOf(-100)));
    await show(tester, const ForecastPage());
    int lines() => tester
        .widget<BodyLineChart>(find.byType(BodyLineChart))
        .referenceLines
        .length;
    expect(lines(), 1);
    expect(find.textContaining(RegExp(r'\nEnergy use .* kcal a day$')),
        findsOneWidget);
    expect(find.textContaining('\nFrom 1,700 kcal a day to upkeep'),
        findsOneWidget);
    await tester.tap(find.text('Fat mass').first);
    await tester.pumpAndSettle();
    expect(lines(), 0);
  });

  testWidgetsAtNoon('a goal behind the weight is already reached',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, goalKg: 72, goalStartKg: 80);
    await show(tester, const ForecastPage());
    expect(valuesIn(tester, 'Goal 72.0 kg'), ['Already reached']);
  });

  testWidgetsAtNoon('formulas use the chosen unit and the eaten food',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    Future<Iterable<String>> open(String id) async {
      await show(tester, const ForecastPage());
      await tester.tap(find.byKey(ValueKey('forecast_$id')));
      await tester.pumpAndSettle();
      return tester
          .widgetList<FactTile>(find.byType(FactTile))
          .map((tile) => tile.fact.id);
    }

    Future<double> perUnit() async {
      await open('activity');
      final text = tester
          .widget<Text>(find.textContaining('What is left of the expenditure'))
          .data!;
      return double.parse(RegExp(r'or ([\d.]+) kcal').firstMatch(text)![1]!);
    }

    await fill(tester);
    final perKg = await perUnit();
    expect(await open('digestion'), ['digestion_energy_mixed']);
    await fill(tester, unit: WeightUnit.lb, hasMacros: true);
    expect(await open('digestion'), ['digestion_energy_macros']);
    await fill(tester, unit: WeightUnit.lb);
    expect(await perUnit(), closeTo(perKg * 0.4536, 0.1));
  });

  testWidgetsAtNoon('pounds and the decimal comma reach every number',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await useGerman();
    await fill(tester, goalKg: 66, plan: plan, unit: WeightUnit.lb);
    await tester.runAsync(() => prefs.setHrtStartDate(dateOf(-100)));
    await show(tester, const ForecastPage(), locale: const Locale('de'));
    expect(find.textContaining('Ziel 145,5 lb'), findsNWidgets(2));
    expect(find.textContaining('kg'), findsNothing);
    expect(find.textContaining(RegExp(r'\d\.\d (lb|kcal)')), findsNothing);
    expect(valuesIn(tester, 'Dein Plan: Gewicht').first, '149,0 – 150,6 lb');
    for (final series
        in tester.widget<BodyLineChart>(find.byType(BodyLineChart)).series) {
      expect(series.unit, 'lb');
      expect(series.spots.first.y, closeTo(154.3, 0.1));
    }
  });

  testWidgetsAtNoon('the chart is read out with every line, tiles are buttons',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    final handle = tester.ensureSemantics();
    await fill(tester, goalKg: 66, plan: plan);
    await tester.runAsync(() => prefs.setHrtStartDate(dateOf(-100)));
    await show(tester, const ForecastPage());
    for (final line in [
      'Your plan',
      'Present course',
      'Range from',
      'Range to',
      'Goal 66.0 kg',
    ]) {
      expect(
          tester
              .widget<BodyLineChart>(find.byType(BodyLineChart))
              .semanticsLabel,
          contains(line));
    }
    expect(tester.getSemantics(find.byKey(const ValueKey('forecast_range'))),
        isSemantics(isButton: true, label: 'Range'));
    handle.dispose();
  });

  testWidgetsAtNoon('a goal below a BMI of 18.5 shows no forecast',
      (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, goalKg: 53.4, plan: plan);
    await show(tester, const ForecastPage());
    expect(find.text("Nikki doesn't calculate weights below a BMI of 18.5."),
        findsOneWidget);
    expect(find.byType(BodyLineChart), findsNothing);
    expect(find.byType(ValueRow), findsNothing);
    expect(find.byType(FactTile), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('forecastSettings')));
    await tester.pumpAndSettle();
    expect(find.byType(BodySettingsPage), findsOneWidget);
  });

  testWidgetsAtNoon('a plan that falls below it ends there and says so',
      (tester) async {
    useSize(tester, const Size(500, 6000));
    await fill(tester, plan: ForecastPlan(intakeKcal: 1000, start: dateOf(0)));
    await show(tester, const ForecastPage());
    expect(find.text("Nikki doesn't calculate weights below a BMI of 18.5."),
        findsOneWidget);
    expect(find.textContaining('The calculation ends on'), findsOneWidget);
    expect(valuesIn(tester, 'Your plan: Weight').length, lessThan(5));
  });

  testWidgetsAtNoon('without data it names what is missing', (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester, hasData: false, heightCm: null);
    await show(tester, const ForecastPage());
    expect(find.text('Still needed for a forecast'), findsOneWidget);
    expect(find.text('Your height'), findsOneWidget);
    expect(find.byType(BodyLineChart), findsNothing);

    await fill(tester, plan: plan);
    await show(tester, const ForecastPage());
    expect(find.text('The day your hormones started'), findsOneWidget);
    expect(find.byKey(const ValueKey('forecastHormoneStart')), findsOneWidget);
    expect(find.byKey(const ValueKey('forecastPlanTile')), findsOneWidget);
  });

  testWidgetsAtNoon(
      'a number without its source is not shown until it is there',
      (tester) async {
    useSize(tester, const Size(500, 3000));
    await fill(tester);
    Future<void> openRange() async {
      await show(tester, const ForecastPage());
      await tester.tap(find.byKey(const ValueKey('forecast_range')));
      await tester.pumpAndSettle();
    }

    final bmi = facts.factById('bmi_who_classes')!;
    facts = FactProvider(topics: const []);
    await openRange();
    expect(find.text('Source follows'), findsOneWidget);
    expect(find.textContaining('5 %'), findsNothing);

    facts = FactProvider(topics: [
      FactTopic(title: bmi.text, facts: [
        Fact(
          id: 'energy_need_uncertainty',
          text: bmi.text,
          sources: bmi.sources,
        ),
      ]),
    ]);
    await openRange();
    expect(find.text('Source follows'), findsNothing);
    expect(find.textContaining('More and less is 5 %'), findsOneWidget);
    expect(find.byType(FactTile), findsOneWidget);
  });

  group('plan', () {
    Finder field(String key) => find.byKey(ValueKey(key));

    testWidgetsAtNoon('is typed, saved, changed and deleted', (tester) async {
      useSize(tester, const Size(500, 2000));
      await fill(tester, goalKg: 66);
      await show(tester, const ForecastPlanPage());
      expect(find.text('Average so far: 1,900 kcal'), findsOneWidget);
      await tester.tap(field('saveForecastPlan'));
      await tester.pumpAndSettle();
      expect(find.byType(ForecastPlanPage), findsOneWidget);

      await tester.enterText(field('forecastIntakeField'), '1.700');
      await tester.enterText(field('forecastActivityField'), '150');
      expect(field('forecastWeeksField'), findsNothing);
      await tester.tap(find.text('At the goal').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('The goal is reached at the end'),
          findsOneWidget);
      await tester.enterText(field('forecastWeeksField'), '6');
      await tester.enterText(field('forecastSurplusField'), '80');
      await tester.tap(find.text('Trans men').first);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(field('saveForecastPlan'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      expect(
          prefs.forecastPlan!.toJson(),
          ForecastPlan(
            intakeKcal: 1700,
            activityKcal: 150,
            start: dateOf(0),
            end: PlanEnd.atGoal,
            transitionWeeks: 6,
            surplusKcal: 80,
            hormones: HormoneTherapy.transMen,
          ).toJson());

      await show(tester, const ForecastPlanPage());
      expect(find.text('1700'), findsOneWidget);
      await tester.tap(find.text('Open').first);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(field('saveForecastPlan'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      expect(prefs.forecastPlan!.transitionWeeks, 0);
      expect(prefs.forecastPlan!.surplusKcal, 0);

      await show(tester, const ForecastPlanPage());
      await tester.runAsync(() async {
        await tester.tap(field('deleteForecastPlan'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      expect(prefs.forecastPlan, isNull);
    });

    testWidgetsAtNoon('refuses what cannot be calculated', (tester) async {
      useSize(tester, const Size(500, 2000));
      await fill(tester,
          plan: ForecastPlan(
            intakeKcal: 1700,
            start: dateOf(0),
            end: PlanEnd.onDate,
            endDate: dateOf(0),
          ));
      await show(tester, const ForecastPlanPage());
      expect(find.text('Must be after the start'), findsOneWidget);
      expect(find.text('At the goal'), findsNothing);
      expect(find.text('0 = at once'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(field('saveForecastPlan'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(find.byType(ForecastPlanPage), findsOneWidget);
      await tester.enterText(field('forecastIntakeField'), '20001');
      await tester.pump();
      expect(find.text('Enter a number up to 20,000'), findsOneWidget);
      await tester.enterText(field('forecastIntakeField'), '0');
      await tester.pump();
      expect(find.text('Must be a positive number'), findsOneWidget);
      await tester.enterText(
          field('forecastWeeksField'), '99999999999999999999');
      await tester.pump();
      expect(find.text('Enter a number up to 104'), findsOneWidget);
    });
  });
}
