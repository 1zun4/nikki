import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/controllers/compound_curves.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_form_page.dart';
import 'package:mona/ui/views/levels/amount_chart.dart';
import 'package:mona/ui/views/levels/compound_curve_page/compound_curve_page.dart';
import 'package:mona/ui/views/levels/compound_curve_page/missing_half_lives_page.dart';
import 'package:mona/ui/views/levels/half_life_calculator_page.dart';
import 'package:mona/ui/views/levels/half_life_page.dart';
import 'package:mona/ui/views/levels/levels_page/levels_page.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_range_selector.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../schedule_table.dart';
import 'legible_texts.dart';

const _tirzepatide = Molecule(name: 'Tirzepatide', massUnit: 'mg');
const _semaglutide = Molecule(name: 'Semaglutide', massUnit: 'mg');
const _bpc = Molecule(name: 'BPC-157', massUnit: 'mg');
const _eight = TimeOfDay(hour: 8, minute: 0);

CurveKey _keyOf(Molecule molecule) => (
      compound: molecule.normalizedName,
      unit: 'mg',
      route: AdministrationRoute.injection,
      injectionType: null,
      ester: null,
    );

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 6, 12, 12);

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider schedules;
  late MedicationIntakeProvider intakes;
  late SupplyItemProvider supplies;
  late BloodTestProvider bloodTests;
  late ScheduleStateProvider states;
  late List<FactTopic> topics;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final fonts = '$flutter/bin/cache/artifacts/material_fonts';
    await (FontLoader('Roboto')
          ..addFont(File('$fonts/Roboto-Regular.ttf')
              .readAsBytes()
              .then(ByteData.sublistView)))
        .load();
    topics = [
      for (final name in [
        'tirzepatide',
        'semaglutide',
        'somatropin',
        'testosterone',
      ])
        FactTopicMapper.fromJson(
            File('assets/facts/$name.json').readAsStringSync()),
    ];
  });

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Paris'});
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    (
      :schedules,
      :intakes,
      :supplies,
      :bloodTests,
      measurements: _,
      meals: _,
    ) = await db.providers(preferences);
    states = ScheduleStateProvider(db: db);
    await states.fetchStates();
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Widget wrap(
    Widget child, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Locale locale = const Locale('en'),
  }) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: schedules),
          ChangeNotifierProvider.value(value: intakes),
          ChangeNotifierProvider.value(value: supplies),
          ChangeNotifierProvider.value(value: bloodTests),
          ChangeNotifierProvider.value(value: states),
          ChangeNotifierProvider(create: (_) => FactProvider(topics: topics)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            fontFamily: 'Roboto',
            colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.pink, brightness: brightness),
          ),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: withMaterialUiTheme(
              scheme: Theme.of(context).colorScheme,
              child: inner!,
            ),
          ),
          home: Scaffold(body: child),
        ),
      );

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  void sized(WidgetTester tester, [Size size = const Size(412, 2600)]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Finder key(String name) => find.byKey(ValueKey(name));

  Future<void> tapKey(WidgetTester tester, String name) async {
    await tester.ensureVisible(key(name).last);
    await tester.pumpAndSettle();
    await tester.tap(key(name).last);
    await flush(tester);
  }

  Future<void> run(Future<void> Function() body) =>
      withClock(Clock.fixed(now), body);

  MedicationIntake intake(
    int id,
    DateTime taken,
    String dose, {
    Molecule molecule = _semaglutide,
    Ester? ester,
    int? scheduleId,
    AdministrationRoute route = AdministrationRoute.injection,
  }) =>
      MedicationIntake(
        id: id,
        takenDateTime: taken.toUtc(),
        takenTimeZone: 'Europe/Paris',
        takenDose: mg(dose),
        molecule: molecule,
        ester: ester,
        administrationRoute: route,
        dosingBasis: DosingBasis.mass,
        scheduleId: scheduleId,
      );

  Future<void> fill(WidgetTester tester) => tester.runAsync(() async {
        await intakes.addAll([
          intake(1, DateTime(2026, 5, 29, 12), '1'),
          intake(2, DateTime(2026, 6, 5, 12), '1'),
          intake(3, DateTime(2026, 6, 6, 12), '5', molecule: _tirzepatide),
          intake(4, DateTime(2026, 6, 11, 12), '0.25', molecule: _bpc),
          intake(5, DateTime(2026, 6, 8, 8), '5',
              molecule: KnownMolecules.estradiol, ester: Ester.enanthate),
        ]);
        await schedules.add(MedicationSchedule(
          id: 1,
          name: 'Semaglutide',
          dose: mg('1'),
          scheduling: const WeeklySchedule(daysOfWeek: [5]),
          startDate: Date(year: 2026, month: 5, day: 29),
          molecule: _semaglutide,
          administrationRoute: AdministrationRoute.injection,
          dosingBasis: DosingBasis.mass,
        ));
      });

  LineChartData chartOf(WidgetTester tester) => tester
      .widget<LineChart>(find.descendant(
          of: key('compoundCurve'), matching: find.byType(LineChart)))
      .data;

  testWidgets('Levels shows what is left of each compound', (tester) async {
    sized(tester);
    await run(() async {
      await fill(tester);
      await tester.pumpWidget(wrap(const LevelsPage()));
      await flush(tester);

      expect(find.text('0.805\u00A0mg'), findsOneWidget);
      expect(find.text('2.27 to 2.58\u00A0mg'), findsOneWidget);
      expect(
          find.text('Estimate. Half-life 5 to 6\u00A0days, from a source\n'
              'Highest 24\u00A0hours after a dose, from a source'),
          findsOneWidget);
      expect(find.text('Estradiol levels'), findsOneWidget);
      expect(key('curve_estradiol'), findsNothing);
      expect(key('curve_bpc-157'), findsNothing);
      expect(find.text('1 compound without a half-life'), findsOneWidget);
    });
  });

  testWidgets('one compound by two routes and in two units', (tester) async {
    sized(tester);
    const somatropin = Molecule(name: 'My hormone', massUnit: 'mg');
    const inUnits = Molecule(name: 'My hormone', massUnit: 'IU');
    await run(() async {
      await tester.runAsync(() async {
        await intakes.addAll([
          intake(1, DateTime(2026, 6, 5, 12), '1'),
          intake(2, DateTime(2026, 6, 5, 12), '14',
              route: AdministrationRoute.oral),
          intake(3, DateTime(2026, 6, 11, 12), '2', molecule: somatropin),
          intake(4, DateTime(2026, 6, 11, 12), '6', molecule: inUnits),
        ]);
        await preferences.setHalfLife(somatropin, mg('24'));
      });
      await tester.pumpWidget(wrap(const LevelsPage()));
      await flush(tester);

      expect(tester.takeException(), isNull);
      for (final title in [
        'Semaglutide (Injection)',
        'Semaglutide (Oral)',
        'My hormone (mg)',
        'My hormone (IU)',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('0.537\u00A0mg'), findsOneWidget);
      expect(find.text('7\u00A0mg'), findsOneWidget);
      expect(find.text('1\u00A0mg'), findsOneWidget);
      expect(find.text('3\u00A0IU'), findsOneWidget);
    });
  });

  testWidgets('a half-life typed for a compound of the catalogue stays',
      (tester) async {
    sized(tester);
    await run(() async {
      await fill(tester);
      await tester.pumpWidget(wrap(const LevelsPage()));
      await flush(tester);
      await tapKey(tester, 'missingHalfLives');
      await tapKey(tester, 'missing_bpc-157');
      await tester.enterText(key('halfLife'), '0,5');
      await tester.pumpAndSettle();
      await tapKey(tester, 'saveHalfLife');
      expect(find.text('Every compound has a half-life'), findsOneWidget);
      await tester.pageBack();
      await flush(tester);

      expect(find.text('0.0625\u00A0mg'), findsOneWidget);
      expect(find.text('Estimate. Half-life 12\u00A0hours, typed by you'),
          findsOneWidget);
      final reopened =
          (await tester.runAsync(() => PreferencesService.init()))!;
      expect(reopened.compoundFor(_bpc)!.halfLifeHours, Decimal.fromInt(12));
    });
  });

  testWidgets('a typed half-life replaces the sourced one until it is deleted',
      (tester) async {
    sized(tester);
    await run(() async {
      await fill(tester);
      await tester
          .pumpWidget(wrap(CompoundCurvePage(curveKey: _keyOf(_tirzepatide))));
      await flush(tester);
      expect(find.text('2.27 to 2.58\u00A0mg'), findsWidgets);

      await tapKey(tester, 'typeHalfLife');
      expect(key('deleteHalfLife'), findsNothing);
      await tester.enterText(key('halfLife'), '3');
      await tapKey(tester, 'saveHalfLife');
      expect(find.text('1.37\u00A0mg'), findsOneWidget);
      await tapKey(tester, 'curveSource');
      expect(find.text('You typed this half-life. Nikki has not checked it.'),
          findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await flush(tester);

      await tapKey(tester, 'typeHalfLife');
      await tapKey(tester, 'deleteHalfLife');
      expect(find.text('2.27 to 2.58\u00A0mg'), findsWidgets);
      await tapKey(tester, 'curveSource');
      expect(find.textContaining('In people with overweight or obesity'),
          findsOneWidget);
    });
  });

  testWidgets('planned doses are a dashed line from now on', (tester) async {
    sized(tester);
    await run(() async {
      await fill(tester);
      await tester
          .pumpWidget(wrap(CompoundCurvePage(curveKey: _keyOf(_semaglutide))));
      await flush(tester);

      final [taken, planned] = chartOf(tester).lineBarsData;
      expect(find.textContaining('The band lies between'), findsNothing);
      expect(find.textContaining('without a time count from noon'),
          findsOneWidget);
      final nowX = chartOf(tester).extraLinesData.verticalLines.single.x;
      expect(taken.dashArray, isNull);
      expect(planned.dashArray, isNotNull);
      expect(taken.spots.last.x, closeTo(nowX, 1e-9));
      expect(planned.spots.first.x, closeTo(nowX, 1e-9));
      expect(taken.spots.last.y, closeTo(0.8054908294, 1e-9));
      expect(planned.spots.first.y, closeTo(0.8054908294, 1e-9));
      expect(
          find.text('  With planned doses', findRichText: true), findsNothing);
      expect(find.textContaining('With planned doses', findRichText: true),
          findsNothing);
      expect(find.textContaining('Without further doses', findRichText: true),
          findsOneWidget);

      await tester.tap(find.text(t.month).last);
      await flush(tester);
      final dashed = chartOf(tester).lineBarsData.last;
      final highest =
          dashed.spots.map((it) => it.y).reduce((a, b) => a > b ? a : b);
      expect(highest, closeTo(1.1548757222, 1e-9));
      expect(find.textContaining('With planned doses', findRichText: true),
          findsOneWidget);
    });
  });

  testWidgets('a deleted dose is gone from the curve at once', (tester) async {
    sized(tester);
    await run(() async {
      await fill(tester);
      await tester
          .pumpWidget(wrap(CompoundCurvePage(curveKey: _keyOf(_semaglutide))));
      await flush(tester);
      expect(find.text('0.805\u00A0mg'), findsOneWidget);
      expect(find.text('81% of the last dose (1\u00A0mg)'), findsOneWidget);

      await tester.runAsync(() => intakes.deleteIntakeFromId(1));
      await flush(tester);
      expect(find.text('0.537\u00A0mg'), findsOneWidget);

      await tester.runAsync(() => intakes.deleteIntakeFromId(2));
      await flush(tester);
      expect(find.text('There are no doses of this compound anymore.'),
          findsOneWidget);
    });
  });

  testWidgets('a dose logged for later is no end of the doses', (tester) async {
    sized(tester);
    await run(() async {
      await tester.runAsync(() => intakes.addAll([
            intake(1, DateTime(2026, 6, 5, 12), '162.5'),
            intake(2, DateTime(2026, 6, 14, 12), '1'),
          ]));
      await tester
          .pumpWidget(wrap(CompoundCurvePage(curveKey: _keyOf(_semaglutide))));
      await flush(tester);

      expect(find.text('54% of the last dose (162.5\u00A0mg)'), findsOneWidget);
      expect(find.textContaining('With planned doses', findRichText: true),
          findsOneWidget);
    });
  });

  testWidgets('each ester of testosterone has a curve and a source of its own',
      (tester) async {
    sized(tester);
    await run(() async {
      await tester.runAsync(() => intakes.addAll([
            for (final (id, ester) in [
              (1, Ester.cypionate),
              (2, Ester.undecylate),
              (3, Ester.enanthate),
            ])
              MedicationIntake(
                id: id,
                takenDateTime: DateTime(2026, 6, 4, 12).toUtc(),
                takenTimeZone: 'Europe/Paris',
                takenDose: mg('100'),
                molecule: KnownMolecules.testosterone,
                administrationRoute: AdministrationRoute.injection,
                dosingBasis: DosingBasis.mass,
                ester: ester,
                injectionType: InjectionType.intramuscular,
              ),
          ]));
      await tester.pumpWidget(wrap(const LevelsPage()));
      await flush(tester);
      expect(find.text('Testosterone undecanoate'), findsOneWidget);
      expect(find.textContaining('Testosterone enanthate'), findsNothing);
      expect(key('missingHalfLives'), findsOneWidget);

      await tester.tap(find.text('Testosterone cypionate'));
      await flush(tester);
      expect(find.text('56% of the last dose (100\u00A0mg)'), findsOneWidget);
      await tapKey(tester, 'curveSource');
      expect(
          find.textContaining('a half-life of about 8 days'), findsOneWidget);
      expect(find.textContaining('33.9 days'), findsNothing);
    });
  });

  testWidgets('a half-life is typed for one ester, and a dose says its kind',
      (tester) async {
    sized(tester);
    await run(() async {
      await tester.runAsync(() => intakes.addAll([
            for (final (id, ester, type) in [
              (1, Ester.cypionate, InjectionType.intramuscular),
              (2, Ester.cypionate, null),
              (3, Ester.enanthate, InjectionType.intramuscular),
            ])
              MedicationIntake(
                id: id,
                takenDateTime: DateTime(2026, 6, 4, 12).toUtc(),
                takenTimeZone: 'Europe/Paris',
                takenDose: mg('100'),
                molecule: KnownMolecules.testosterone,
                administrationRoute: AdministrationRoute.injection,
                dosingBasis: DosingBasis.mass,
                ester: ester,
                injectionType: type,
              ),
          ]));
      await tester.pumpWidget(wrap(const LevelsPage()));
      await flush(tester);
      await tapKey(tester, 'missingHalfLives');
      expect(
        find.descendant(
          of: key('missing_testosterone_cypionate'),
          matching: find.textContaining("don't say how they were injected"),
        ),
        findsOneWidget,
      );

      await tapKey(tester, 'missing_testosterone_enanthate');
      expect(find.textContaining('counts only for Testosterone enanthate'),
          findsOneWidget);
      await tester.enterText(key('halfLife'), '4.5');
      await tester.pump();
      await tapKey(tester, 'saveHalfLife');
      expect(key('missing_testosterone_enanthate'), findsNothing);
      expect(key('missing_testosterone_cypionate'), findsOneWidget);
      await tester.pageBack();
      await flush(tester);
      expect(find.text('Testosterone enanthate'), findsOneWidget);

      await tester.tap(find.text('Testosterone cypionate (Intramuscular)'));
      await flush(tester);
      await tapKey(tester, 'curveSource');
      expect(
          find.textContaining('a half-life of about 8 days'), findsOneWidget);
    });
  });

  testWidgets('swallowed semaglutide says how little is absorbed',
      (tester) async {
    sized(tester);
    await run(() async {
      await tester.runAsync(() => intakes.add(intake(
          1, DateTime(2026, 6, 5, 12), '14',
          route: AdministrationRoute.oral)));
      await tester.pumpWidget(wrap(const CompoundCurvePage(curveKey: (
        compound: 'semaglutide',
        unit: 'mg',
        route: AdministrationRoute.oral,
        injectionType: null,
        ester: null,
      ))));
      await flush(tester);
      expect(
          find.textContaining('a dose rises until the moment a source names'),
          findsOneWidget);
      expect(find.textContaining('Patches are not counted'), findsOneWidget);

      await tapKey(tester, 'curveSource');
      expect(
          find.textContaining('a dose rises until the moment a source names'),
          findsNWidgets(2));
      expect(find.textContaining('oral dose of 25'), findsNothing);
      expect(
          find.textContaining('The half-life is about 1 week'), findsOneWidget);
      expect(find.textContaining('After a Wegovy tablet, semaglutide reaches'),
          findsOneWidget);
      expect(find.textContaining('of newer tablets 1% to 2%'), findsOneWidget);
    });
  });

  testWidgets('a route without a source is missing by its name',
      (tester) async {
    sized(tester);
    await run(() async {
      await tester.runAsync(() => intakes.addAll([
            intake(1, DateTime(2026, 6, 5, 12), '5', molecule: _tirzepatide),
            intake(2, DateTime(2026, 6, 6, 12), '5',
                molecule: _tirzepatide, route: AdministrationRoute.oral),
            intake(3, DateTime(2026, 6, 6, 12), '1',
                molecule: _bpc, route: AdministrationRoute.oral),
          ]));
      await tester.pumpWidget(wrap(const MissingHalfLivesPage()));
      await flush(tester);

      expect(find.text('Tirzepatide (Oral)'), findsOneWidget);
      expect(find.text('BPC-157'), findsOneWidget);
    });
  });

  testWidgets('a range is drawn as a band between both half-lives',
      (tester) async {
    sized(tester);
    await run(() async {
      await fill(tester);
      await tester
          .pumpWidget(wrap(CompoundCurvePage(curveKey: _keyOf(_tirzepatide))));
      await flush(tester);

      final chart = chartOf(tester);
      final [low, high, _, _] = chart.lineBarsData;
      expect(find.textContaining('The band lies between'), findsOneWidget);
      expect(low.spots.last.y, closeTo(2.2714462224, 1e-9));
      expect(high.spots.last.y, closeTo(2.5844087276, 1e-9));
      expect([
        for (final band in chart.betweenBarsData) (band.fromIndex, band.toIndex)
      ], [
        (0, 1),
        (2, 3)
      ]);
    });
  });

  testWidgets('a curve is drawn in the unit of its numbers', (tester) async {
    sized(tester);
    await run(() async {
      await fill(tester);
      await tester.runAsync(() async {
        await preferences.setHalfLife(_bpc, mg('24'));
        await preferences.setCompoundDisplayUnit(_bpc, DoseUnit.ug);
      });
      await tester.pumpWidget(wrap(CompoundCurvePage(curveKey: _keyOf(_bpc))));
      await flush(tester);

      expect(find.text('Left (µg)'), findsOneWidget);
      expect(find.text('125\u00A0µg'), findsOneWidget);
      expect(
          chartOf(tester).lineBarsData.first.spots.last.y, closeTo(125, 1e-9));
    });
  });

  testWidgets('sources that disagree stand beside the estimate',
      (tester) async {
    const somatropin = Molecule(name: 'Somatropin', massUnit: 'IU');
    sized(tester);
    await run(() async {
      await tester.runAsync(() => intakes.addAll([
            intake(1, DateTime(2026, 6, 12, 8), '2', molecule: somatropin),
            intake(2, DateTime(2026, 6, 5, 12), '5', molecule: _tirzepatide),
          ]));
      for (final page in [
        const LevelsPage(),
        const CompoundCurvePage(curveKey: (
          compound: 'somatropin',
          unit: 'IU',
          route: AdministrationRoute.injection,
          injectionType: null,
          ester: null,
        )),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(wrap(page));
        await flush(tester);
        expect(
            find.text('Estimate. Half-life 2.5 to 2.8\u00A0hours, from a '
                'source\nHighest 4\u00A0hours after a dose, from a source'
                '\nOther sources: 4.28 to 10\u00A0hours'),
            findsOneWidget);
        expect(find.textContaining('Other sources'), findsOneWidget);
      }
    });
  });

  testWidgets('one piece left is no plural', (tester) async {
    const capsule = Molecule(name: 'My capsule', massUnit: 'pieces');
    sized(tester);
    await run(() async {
      await tester.runAsync(() async {
        await preferences.setHalfLife(capsule, mg('24'));
        await intakes
            .add(intake(1, DateTime(2026, 6, 11, 12), '2', molecule: capsule));
      });
      await tester.pumpWidget(wrap(const LevelsPage()));
      await flush(tester);

      expect(find.text('1\u00A0piece'), findsOneWidget);
    });
  });

  testWidgets('typing a half-life says that it counts for everybody',
      (tester) async {
    sized(tester);
    await run(() async {
      for (final page in [
        const HalfLifePage(molecule: _bpc),
        const CompoundFormPage(),
      ]) {
        await tester.pumpWidget(wrap(page));
        await flush(tester);
        expect(
            find.textContaining(
                'A half-life counts for everybody in this app.'),
            findsOneWidget);
      }
    });
  });

  testWidgets('dragging moves the days', (tester) async {
    sized(tester);
    await run(() async {
      await fill(tester);
      await tester
          .pumpWidget(wrap(CompoundCurvePage(curveKey: _keyOf(_semaglutide))));
      await flush(tester);
      final before = chartOf(tester).extraLinesData.verticalLines.single.x;
      await tester.drag(key('compoundCurve'), const Offset(100, 0));
      await flush(tester);

      expect(chartOf(tester).extraLinesData.verticalLines.single.x,
          greaterThan(before + 1));
    });
  });

  testWidgets('the calculator works out share, level and time', (tester) async {
    sized(tester);
    await run(() async {
      await tester.pumpWidget(wrap(const HalfLifeCalculatorPage()));
      expect(find.byType(AmountChart), findsNothing);
      await tester.enterText(key('calculatorHalfLife'), '7');
      await tester.enterText(key('calculatorInterval'), '1');
      await tapKey(tester, 'calculatorInterval_weeks');

      expect(find.text('50%'), findsOneWidget);
      expect(find.text('35\u00A0days'), findsOneWidget);
      expect(find.text('2 × one dose'), findsOneWidget);
      expect(find.text('1 × one dose'), findsOneWidget);
      expect(find.text('2 to 1'), findsOneWidget);
      expect(find.textContaining('After 5 half-lives 97%'), findsOneWidget);
      expect(find.byType(AmountChart), findsOneWidget);

      await tester.enterText(key('calculatorInterval'), '100');
      await tester.pumpAndSettle();
      expect(find.text('over 1,000 to 1'), findsOneWidget);

      await tester.enterText(key('calculatorInterval'), '0');
      await tester.pumpAndSettle();
      expect(find.byType(AmountChart), findsNothing);
      await tester.enterText(key('calculatorInterval'), '0.00000000000001');
      await tester.pumpAndSettle();
      expect(find.textContaining('too far apart'), findsOneWidget);
    });
  });

  testWidgets('three years of daily doses open, change range and drag',
      (tester) async {
    sized(tester, const Size(412, 915));
    await run(() async {
      await tester.runAsync(() => schedules.add(MedicationSchedule(
            id: 1,
            name: 'Daily',
            dose: mg('1'),
            scheduling: const DailySchedule(intakeTimes: [_eight]),
            startDate: Date(year: 2023, month: 6, day: 12),
            molecule: _semaglutide,
            administrationRoute: AdministrationRoute.injection,
            dosingBasis: DosingBasis.mass,
          )));
      await tester.runAsync(() => intakes.addAll([
            for (var day = 0; day < 1096; day++)
              intake(day + 1, DateTime(2023, 6, 12 + day, 8), '1',
                  scheduleId: 1),
          ]));
      final page = CompoundCurvePage(curveKey: _keyOf(_semaglutide));
      await tester.pumpWidget(wrap(page));
      await tester.pumpWidget(const SizedBox());
      final watch = Stopwatch()..start();
      await tester.pumpWidget(wrap(page));
      final opened = watch.elapsedMilliseconds;
      await tester.tap(find.text(t.year).last);
      watch.reset();
      await tester.pump();
      final changed = watch.elapsedMilliseconds;
      watch.reset();
      await tester.drag(key('compoundCurve'), const Offset(60, 0));
      await tester.pump();
      final dragged = watch.elapsedMilliseconds;
      await flush(tester);

      printOnFailure('opened $opened, year $changed, dragged $dragged ms');
      expect([opened, changed, dragged].max, lessThan(1000));
      expect(chartOf(tester).lineBarsData, hasLength(2));
    });
  });

  testWidgets("another person's doses and schedules stay out", (tester) async {
    sized(tester);
    addTearDown(() => preferences = preferences.select(yourself));
    await run(() async {
      await fill(tester);
      await tester.runAsync(() async {
        await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
        preferences = preferences.select(7);
        intakes = MedicationIntakeProvider(repository: db.intakeRepository);
        schedules = MedicationScheduleProvider(
          preferences: preferences,
          repository: db.scheduleRepository,
        );
        states = ScheduleStateProvider(db: db, person: 7);
        await intakes.fetchIntakes();
        await schedules.fetchSchedules();
        await states.fetchStates();
        await intakes.add(intake(20, DateTime(2026, 6, 5, 12), '2'));
      });
      await tester.pumpWidget(wrap(const LevelsPage()));
      await flush(tester);

      expect(key('curve_semaglutide'), findsOneWidget);
      expect(find.text('1.07\u00A0mg'), findsOneWidget);
      expect(key('curve_tirzepatide'), findsNothing);
      expect(key('missingHalfLives'), findsNothing);

      await tester
          .pumpWidget(wrap(CompoundCurvePage(curveKey: _keyOf(_semaglutide))));
      await flush(tester);
      await tester.tap(find.text(t.month).last);
      await flush(tester);
      expect(chartOf(tester).lineBarsData.last.spots.map((it) => it.y).max,
          closeTo(1.0739569687, 1e-9));
    });
  });

  for (final language in ['en', 'de']) {
    for (final width in [320.0, 360.0, 412.0]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('every page in $language at $width and $textScale',
            (tester) async {
          sized(tester, Size(width, 2600));
          LocaleSettings.setLocaleRawSync(language);
          await run(() async {
            await fill(tester);
            for (final (name, page) in [
              ('levels', const LevelsPage()),
              ('curve', CompoundCurvePage(curveKey: _keyOf(_tirzepatide))),
              ('missing', const MissingHalfLivesPage()),
              ('type', const HalfLifePage(molecule: _bpc)),
              ('calculator', const HalfLifeCalculatorPage()),
            ]) {
              final brightness =
                  width == 360 ? Brightness.dark : Brightness.light;
              final screen = GlobalKey();
              await tester.pumpWidget(const SizedBox());
              await tester.pumpWidget(RepaintBoundary(
                key: screen,
                child: wrap(page,
                    textScale: textScale,
                    brightness: brightness,
                    locale: Locale(language)),
              ));
              await flush(tester);
              if (name != 'levels') {
                tester
                    .state<NavigatorState>(find.byType(Navigator))
                    .push(MaterialPageRoute<void>(builder: (_) => page));
                await flush(tester);
                expect(find.byType(BackButton), findsOneWidget);
              }
              if (name == 'calculator') {
                await tester.enterText(key('calculatorHalfLife'), '5');
                await tester.enterText(key('calculatorInterval'), '7');
                await tester.pumpAndSettle();
              }
              expect(tester.takeException(), isNull, reason: name);
              for (final index in name == 'curve' ? [0, 1, 2, 5] : [-1]) {
                if (index >= 0) {
                  await tester.tap(
                      find
                          .text([
                            t.week,
                            t.twoWeeks,
                            t.month,
                            t.threeMonths,
                            t.sixMonths,
                            t.year
                          ][index])
                          .last,
                      warnIfMissed: false);
                  await tester.pumpAndSettle();
                  expect(
                      tester
                          .widget<ChartRangeSelector>(
                              find.byType(ChartRangeSelector))
                          .index,
                      index);
                }
                expect(tester.takeException(), isNull, reason: name);
                if (Platform.environment['PICTURES'] case final folder?) {
                  await tester.runAsync(() async {
                    final image = await (screen.currentContext!
                            .findRenderObject()! as RenderRepaintBoundary)
                        .toImage();
                    final png =
                        await image.toByteData(format: ImageByteFormat.png);
                    File('$folder/$name${index}_${language}_${width.toInt()}_'
                            '${textScale.toInt()}.png')
                        .writeAsBytesSync(png!.buffer.asUint8List());
                  });
                }
                expectLabelsApart(tester, '$name $index');
                expect(brokenWords(tester), isEmpty, reason: '$name $index');
                expect(cutTexts(tester), isEmpty, reason: '$name $index');
              }
            }
          });
        });
      }
    }
  }
}
