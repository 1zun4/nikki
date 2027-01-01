import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageByteFormat, SemanticsAction, SemanticsActionEvent;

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
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/time_window.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/body/food_values_page.dart';
import 'package:mona/ui/views/body/new_day_values_page.dart';
import 'package:mona/ui/views/body/weight_chart_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/levels/blood_test_chart_page/blood_tests_chart_page.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/views/levels/graph_calculator.dart';
import 'package:mona/ui/views/levels/lab_values/lab_chart.dart';
import 'package:mona/ui/views/levels/lab_values/lab_marker_page.dart';
import 'package:mona/ui/views/levels/level_calibration.dart';
import 'package:mona/ui/views/levels/levels_page/levels_page.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_page.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_range_selector.dart';
import 'package:mona/ui/views/levels/overview_page/diary_tracks.dart';
import 'package:mona/ui/views/levels/overview_page/overview_page.dart';
import 'package:mona/ui/views/levels/overview_page/overview_rows_page.dart';
import 'package:mona/ui/views/levels/overview_page/time_plot.dart';
import 'package:mona/ui/views/levels/overview_page/track.dart';
import 'package:mona/ui/views/levels/overview_page/track_tile.dart';
import 'package:mona/ui/views/symptoms/symptom_page.dart';
import 'package:mona/ui/widgets/dose_tile.dart';
import 'package:mona/ui/widgets/estradiol_tile.dart';
import 'package:mona/ui/widgets/taken_tile.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';
import '../overview_diary.dart';
import 'legible_texts.dart';

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 12, 12, 12);

  late Database db;
  late PreferencesService preferences;
  late List<SingleChildWidget> providers;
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
    final icons = Platform.environment['ICON_FONT'];
    if (icons != null) {
      await (FontLoader(
              'packages/material_symbols_icons/MaterialSymbolsRounded')
            ..addFont(File(icons).readAsBytes().then(ByteData.sublistView)))
          .load();
    }
    topics = [
      for (final name in ['semaglutide', 'biotin', 'testosterone'])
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
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Future<void> load() async {
    final lists = await db.providers(preferences);
    final states = ScheduleStateProvider(db: db);
    await states.fetchStates();
    final symptoms = SymptomProvider(db: db);
    await symptoms.fetchSymptoms();
    providers = [
      ChangeNotifierProvider<PreferencesService>.value(value: preferences),
      ChangeNotifierProvider<MedicationScheduleProvider>.value(
          value: lists.schedules),
      ChangeNotifierProvider<MedicationIntakeProvider>.value(
          value: lists.intakes),
      ChangeNotifierProvider<SupplyItemProvider>.value(value: lists.supplies),
      ChangeNotifierProvider<BloodTestProvider>.value(value: lists.bloodTests),
      ChangeNotifierProvider<MeasurementProvider>.value(
          value: lists.measurements),
      ChangeNotifierProvider<MealProvider>.value(value: lists.meals),
      ChangeNotifierProvider<ScheduleStateProvider>.value(value: states),
      ChangeNotifierProvider<SymptomProvider>.value(value: symptoms),
      ChangeNotifierProvider(create: (_) => FactProvider(topics: topics)),
      ChangeNotifierProvider(create: (_) => TodayProvider()),
    ];
  }

  Widget wrap(
    Widget child, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Locale locale = const Locale('en'),
  }) =>
      MultiProvider(
        key: UniqueKey(),
        providers: providers,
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
          home: child,
        ),
      );

  void sized(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> show(WidgetTester tester, Widget child,
      {Size size = const Size(412, 900)}) async {
    sized(tester, size);
    await tester.pumpWidget(wrap(child));
    await tester.pumpAndSettle();
  }

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.idle();
    }
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, {int days = 120}) =>
      tester.runAsync(() async {
        await fillDiary(db, now, days: days);
        await load();
      });

  Future<List<Track>> tracksOf(WidgetTester tester) async {
    await show(tester, const _Tracks());
    return tester.state<_TracksState>(find.byType(_Tracks)).tracks;
  }

  Future<List<String>> rowsOf(WidgetTester tester) async {
    await show(tester, const OverviewPage(), size: const Size(412, 4000));
    return [
      for (final tile in tester.widgetList<TrackTile>(find.byType(TrackTile)))
        tile.track.key,
    ];
  }

  TimeWindow windowOf(WidgetTester tester) =>
      tester.widget<TimeAxis>(find.byType(TimeAxis)).window.value;

  T keyed<T extends Track>(List<Track> tracks, String key) =>
      tracks.firstWhere((track) => track.key == key) as T;

  Finder plot(String key) => find.byKey(ValueKey('plot_$key'));

  Offset spotOf(WidgetTester tester, String key, Date day) {
    final box = tester.getRect(plot(key));
    final shown = windowOf(tester);
    return Offset(
      box.left + (dayX(day) + 0.5 - shown.from) / shown.days * box.width,
      box.center.dy,
    );
  }

  Date dayOf(WidgetTester tester) =>
      tester.widget<DayPage>(find.byType(DayPage)).date;

  final today = Date(year: 2026, month: 12, day: 12);
  Date ago(int days) => today.subtract(Duration(days: days));

  void testDiary(
    String name,
    Future<void> Function(WidgetTester tester) body,
  ) =>
      testWidgets(name, (tester) async {
        await withClock(Clock.fixed(now), () => body(tester));
        await flush(tester);
      });

  group('the first view', () {
    testDiary(
        'shows the curve, the doses, the weight and what was written most',
        (tester) async {
      await fill(tester);
      expect(await rowsOf(tester), [
        'estradiol',
        'doses:biotin',
        'doses:estradiol',
        'doses:semaglutide',
        'weight',
        'systolic',
        'energy',
        'symptoms',
      ]);
      expect(windowOf(tester).days, 30);
      expect(dayAt(windowOf(tester).to), today.add(const Duration(days: 4)));
      expect(find.textContaining(t.sameTimeNote), findsOneWidget);
      expect(find.byType(CurveLabel), findsOneWidget);
    });

    testDiary('knows from the schedule how a dose was injected',
        (tester) async {
      await tester.runAsync(() async {
        await db.insert(
          'medication_schedules',
          MedicationSchedule(
            id: 5,
            name: 'Shot',
            dose: Decimal.fromInt(100),
            scheduling: const AsNeededSchedule(),
            startDate: ago(30),
            molecule: KnownMolecules.testosterone,
            administrationRoute: AdministrationRoute.injection,
            dosingBasis: DosingBasis.mass,
            ester: Ester.cypionate,
          ).toMap(),
        );
        await db.insert(
          'nikki_schedule_states',
          const ScheduleState(
            scheduleId: 5,
            injectionType: InjectionType.intramuscular,
          ).toMap(),
        );
        await db.insert(
          'medication_intakes',
          MedicationIntake(
            id: 6,
            takenDateTime: ago(3).toDateTime().toUtc(),
            takenTimeZone: 'Europe/Paris',
            takenDose: Decimal.fromInt(100),
            scheduleId: 5,
            molecule: KnownMolecules.testosterone,
            administrationRoute: AdministrationRoute.injection,
            dosingBasis: DosingBasis.mass,
            ester: Ester.cypionate,
          ).toMap(),
        );
        await load();
      });
      final track = (await tracksOf(tester)).singleWhere((it) =>
          it.key == 'curve:testosterone:mg:injection:cypionate:intramuscular');
      await show(tester, Builder(builder: track.page!));
      expect(find.text(t.halfLifeMissingHow), findsNothing);
      expect(find.byKey(const ValueKey('curveSource')), findsOneWidget);
    });

    testDiary('says what will stand here in an empty diary', (tester) async {
      await tester.runAsync(load);
      await show(tester, const OverviewPage());
      expect(find.text(t.overviewEmpty), findsOneWidget);
      expect(find.byKey(const ValueKey('overviewRows')), findsNothing);
      await show(tester, const Scaffold(body: LevelsPage()));
      expect(find.byKey(const ValueKey('openOverview')), findsNothing);
      expect(find.text(t.empty_levels), findsOneWidget);
    });

    testDiary('goes to the last values when nothing was written lately',
        (tester) async {
      await tester.runAsync(() async {
        await db.insert(
            'nikki_measurements', _weight(ago(400).toDateTime(), 71).toMap());
        await load();
      });
      expect(await rowsOf(tester), ['weight']);
      final shown = windowOf(tester);
      expect(shown.from, lessThan(dayX(ago(400))));
      expect(shown.to, greaterThan(dayX(ago(400)) + 1));
      await show(tester, const Scaffold(body: LevelsPage()));
      expect(find.text(t.empty_levels), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('openOverview')));
      await tester.pumpAndSettle();
      expect(find.byType(OverviewPage), findsOneWidget);
    });

    for (final (key, table, row) in <(String, String, Map<String, Object?>)>[
      ('weight', 'nikki_measurements', _weight(now, 70).toMap()),
      (
        'symptoms',
        'nikki_symptoms',
        Symptom(
                name: 'nausea',
                days: [Date(year: 2026, month: 12, day: 9)],
                enteredAt: now)
            .toMap()
      ),
      (
        'testosterone',
        'blood_tests',
        BloodTest(
          dateTime: now.toUtc(),
          timeZone: 'Europe/Paris',
          testosteroneLevels:
              UnitValue(Decimal.fromInt(20), TestosteroneUnit.ng_dL),
        ).toMap()
      ),
    ]) {
      testDiary('draws a diary that only has $key', (tester) async {
        await tester.runAsync(() async {
          await db.insert(table, row);
          await load();
        });
        expect(await rowsOf(tester), [key]);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the rows', () {
    testDiary('carry the colors of their schedules', (tester) async {
      await tester.runAsync(() async {
        await fillDiary(db, now);
        await db.update('nikki_schedule_states', {'color': 'orange'},
            where: 'id = ?', whereArgs: [semaglutideId]);
        if (await db.query('nikki_schedule_states',
                where: 'id = ?', whereArgs: [semaglutideId])
            case []) {
          await db.insert('nikki_schedule_states',
              {'id': semaglutideId, 'color': 'orange'});
        }
        await load();
      });
      final tracks = await tracksOf(tester);
      expect(
        {
          for (final track in tracks)
            if (track.colors.isNotEmpty) track.key: track.colors,
        },
        {
          tracks
              .firstWhere((it) =>
                  it.group == TrackGroup.doses && it.name == 'Semaglutide')
              .key: [ScheduleColor.orange],
        },
      );
    });

    testDiary('keep their order and leave out what is gone', (tester) async {
      await fill(tester);
      await tester.runAsync(() => preferences.setOverviewRows(
          ['weight', 'curve:gone:mg:oral', 'estradiol', 'lab:gone:x']));
      expect(await rowsOf(tester), ['weight', 'estradiol']);
      expect(tester.takeException(), isNull);
    });

    testDiary('belong to the person', (tester) async {
      await fill(tester);
      await tester.runAsync(() => preferences.setOverviewRows(['weight']));
      await tester.runAsync(() => preferences.setShadedCompound('biotin'));
      await tester
          .runAsync(() => db.insert('nikki_people', {'id': 7, 'name': 'Sam'}));
      final sams = preferences.of(7);
      expect(sams.overviewRows, isNull);
      expect(sams.shadedCompound, isNull);
      await tester.runAsync(() => sams.setOverviewRows(['systolic']));
      expect(preferences.overviewRows, ['weight']);
      expect(preferences.shadedCompound, 'biotin');
    });

    testDiary('are added, removed, moved and suggested again', (tester) async {
      await fill(tester);
      await show(tester, const _RowsPage(), size: const Size(412, 2400));
      Future<void> tap(String key) async {
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const ValueKey('overviewSuggestion')), findsNothing);
      await tap('row_estradiol');
      expect(preferences.overviewRows!.first, 'doses:biotin');
      expect(preferences.overviewRows, hasLength(7));
      await tap('row_steps');
      expect(preferences.overviewRows!.last, 'steps');

      final rows = preferences.overviewRows!;
      final from = tester
          .getCenter(find.byKey(const ValueKey('row_doses:biotin')))
          .translate(-200, 0);
      final to = tester
          .getCenter(find.byKey(const ValueKey('row_doses:semaglutide')))
          .translate(-200, 8);
      final finger = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 700));
      for (var i = 1; i <= 10; i++) {
        await finger.moveTo(Offset.lerp(from, to, i / 10)!);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(preferences.overviewRows, [
        rows[1],
        rows[2],
        rows[0],
        ...rows.skip(3),
      ]);

      final semantics = tester.ensureSemantics();
      final action = CustomSemanticsAction(label: t.moveUp);
      final node = tester.getSemantics(find
          .ancestor(
            of: find.byKey(const ValueKey('row_doses:biotin')),
            matching: find.byWidgetPredicate((it) =>
                it is Semantics &&
                (it.properties.customSemanticsActions?.containsKey(action) ??
                    false)),
          )
          .first);
      tester.binding.performSemanticsAction(SemanticsActionEvent(
        type: SemanticsAction.customAction,
        nodeId: node.id,
        viewId: tester.view.viewId,
        arguments: CustomSemanticsAction.getIdentifier(action),
      ));
      await tester.pumpAndSettle();
      expect(preferences.overviewRows![1], 'doses:biotin');
      semantics.dispose();

      await tap('overviewSuggestion');
      expect(preferences.overviewRows, isNull);
    });

    testDiary('without values keep their place while others move',
        (tester) async {
      await fill(tester);
      await tester.runAsync(() => preferences
          .setOverviewRows(['weight', 'lab:gone:x', 'estradiol', 'steps']));
      await show(tester, const _RowsPage(), size: const Size(412, 2400));
      await tester.tap(find.byKey(const ValueKey('row_steps')));
      await tester.pumpAndSettle();
      expect(preferences.overviewRows, ['weight', 'lab:gone:x', 'estradiol']);
    });

    testDiary('can be dragged past the edge of the screen', (tester) async {
      await tester.runAsync(() async {
        final test = BloodTest(
          id: 9,
          dateTime: now.toUtc(),
          timeZone: 'Europe/Paris',
        );
        await db.insert('blood_tests', test.toMap());
        for (var i = 0; i < 40; i++) {
          await db.insert('nikki_lab_results', {
            ...LabResult(
              id: 100 + i,
              marker: 'Value $i',
              bound: LabBound.exact,
              value: '$i',
              unit: 'x',
            ).toMap(),
            'bloodTestId': 9,
            'position': i,
          });
        }
        await load();
      });
      final keys = [for (final it in await tracksOf(tester)) it.key];
      expect(keys, hasLength(40));
      await tester.runAsync(() => preferences.setOverviewRows(keys));
      await show(tester, const _RowsPage(), size: const Size(412, 800));
      Future<void> drag(String key, double y) async {
        final row = find.byKey(ValueKey('row_$key'));
        final finger =
            await tester.startGesture(tester.getCenter(row).translate(-200, 0));
        await tester.pump(const Duration(milliseconds: 700));
        for (var i = 0; i < 260; i++) {
          await finger.moveTo(Offset(150, y + i % 2));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
        }
        await finger.up();
        await tester.pumpAndSettle();
      }

      await drag(keys.first, 780);
      expect(preferences.overviewRows, [...keys.skip(1), keys.first]);
      await drag(keys.first, 70);
      expect(preferences.overviewRows, keys);
    });

    testDiary('can all be gone', (tester) async {
      await fill(tester);
      await tester.runAsync(() => preferences.setOverviewRows([]));
      expect(await rowsOf(tester), isEmpty);
      await tester.tap(find.byKey(const ValueKey('chooseRows')));
      await tester.pumpAndSettle();
      expect(find.byType(OverviewRowsPage), findsOneWidget);
    });
  });

  group('the shading', () {
    testDiary('covers the days of the schedule, not of its doses',
        (tester) async {
      await fill(tester);
      final tracks = await tracksOf(tester);
      final start = ago(120);
      Date day(int index) => start.add(Duration(days: index));
      expect(keyed<MarkTrack>(tracks, 'doses:semaglutide').running, [
        (first: day(0), last: day(55)),
        (first: day(77), last: today),
      ]);
      expect(keyed<MarkTrack>(tracks, 'doses:biotin').running, [
        (first: start, last: ago(21)),
        (first: ago(10), last: today),
      ]);
      expect(keyed<MarkTrack>(tracks, 'doses:estradiol').running,
          [(first: start, last: today)]);
    });

    testDiary('joins two schedules and keeps the doses of a deleted one',
        (tester) async {
      await tester.runAsync(() async {
        for (final (id, from, to) in const [(1, 40, 25), (2, 30, 12)]) {
          final schedule = aMedicationSchedule(
            id: id,
            scheduling: anIntervalStrategy(),
            startDate: ago(from),
          );
          await db.insert('medication_schedules', schedule.toMap());
          await db.insert('nikki_schedule_states',
              ScheduleState(scheduleId: id, endDate: ago(to)).toMap());
        }
        for (final (id, days) in const [(21, 70), (22, 63), (23, 62)]) {
          await db.insert(
            'medication_intakes',
            anInjection(
              id: id,
              takenDateTime: ago(days).toDateTime().toUtc(),
            ).toMap(),
          );
        }
        await load();
      });
      final doses = keyed<MarkTrack>(await tracksOf(tester), 'doses:estradiol');
      expect(doses.running, [
        (first: ago(70), last: ago(70)),
        (first: ago(63), last: ago(62)),
        (first: ago(40), last: ago(12)),
      ]);
      expect(doses.marks[ago(70)], {markOfDose(DoseState.taken)});
    });

    testDiary('is chosen in a sheet, named and kept', (tester) async {
      await fill(tester);
      await show(tester, const OverviewPage());
      TimeBackdrop backdrop() => tester.widget<TimeBackdrop>(find.descendant(
          of: plot('estradiol'), matching: find.byType(TimeBackdrop)));
      expect(backdrop().shading, isNull);
      await tester.tap(find.byKey(const ValueKey('shadeDays')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shade_biotin')));
      await tester.pumpAndSettle();
      expect(preferences.shadedCompound, 'biotin');
      expect(backdrop().shading!.ranges, hasLength(2));
      expect(backdrop().shading!.name, t.compoundRan(compound: 'Biotin'));
      await tester.tap(find.byKey(const ValueKey('shadeDays')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shade_null')));
      await tester.pumpAndSettle();
      expect(backdrop().shading, isNull);
      await tester.runAsync(() => preferences.setShadedCompound('gone'));
      await tester.pumpAndSettle();
      expect(backdrop().shading, isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('the time', () {
    testDiary('is one for all rows while a finger drags', (tester) async {
      await fill(tester);
      await show(tester, const OverviewPage());
      final before = windowOf(tester);
      final tiles =
          tester.widgetList<TrackTile>(find.byType(TrackTile)).toList();
      expect({for (final tile in tiles) tile.window}, hasLength(1));
      final left = tester.getRect(plot('estradiol'));
      expect(tester.getRect(plot('doses:biotin')).left, left.left);
      expect(tester.getRect(plot('doses:biotin')).width, left.width);
      await tester.timedDragFrom(
          left.center, const Offset(80, 0), const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      final after = windowOf(tester);
      expect(after.days, before.days);
      expect(before.from - after.from,
          inInclusiveRange(50 / left.width * 30, 80 / left.width * 30));
      expect(find.byType(DayPage), findsNothing);
    });

    testDiary('stands still while the page scrolls', (tester) async {
      await fill(tester);
      await show(tester, const OverviewPage(), size: const Size(412, 600));
      final before = windowOf(tester);
      final top = tester.getTopLeft(plot('estradiol')).dy;
      await tester.timedDragFrom(tester.getCenter(plot('estradiol')),
          const Offset(12, -120), const Duration(milliseconds: 300));
      await tester.pump();
      expect(windowOf(tester), before);
      expect(tester.getTopLeft(plot('estradiol')).dy, lessThan(top - 60));
      await tester.pumpAndSettle();
    });

    testDiary('zooms around the two fingers', (tester) async {
      await fill(tester);
      await show(tester, const OverviewPage());
      final before = windowOf(tester);
      final box = tester.getRect(plot('estradiol'));
      final middle = box.center;
      final one = await tester.startGesture(middle.translate(-30, 0));
      final two = await tester.startGesture(middle.translate(30, 0));
      for (var i = 1; i <= 10; i++) {
        await one.moveTo(middle.translate(-30 - i * 3, 0));
        await two.moveTo(middle.translate(30 + i * 3, 0));
        await tester.pump();
      }
      await one.up();
      await two.up();
      await tester.pumpAndSettle();
      final after = windowOf(tester);
      expect(after.days, closeTo(15, 2));
      expect((after.from + after.to) / 2,
          closeTo((before.from + before.to) / 2, 1));
    });

    testDiary('jumps to a range and to everything', (tester) async {
      await fill(tester);
      await show(tester, const OverviewPage());
      Future<void> choose(String label) async {
        await tester.tap(find.text(label).first);
        await tester.pumpAndSettle();
      }

      await choose(t.overviewAllTime);
      expect(windowOf(tester).from, lessThanOrEqualTo(dayX(ago(120))));
      await choose(LevelDuration.twoWeeks.label);
      expect(windowOf(tester).days, 14);
      expect(dayAt(windowOf(tester).to), today.add(const Duration(days: 4)));
    });

    testDiary('moves without computing anything anew', (tester) async {
      await fill(tester);
      await show(tester, const OverviewPage());
      final tiles = {
        for (final element in find.byType(TrackTile).evaluate())
          element: element.widget,
      };
      final line = keyed<LineTrack>(
              [for (final it in tiles.values) (it as TrackTile).track],
              'weight')
          .lines
          .single
          .line;
      final finger =
          await tester.startGesture(tester.getCenter(plot('estradiol')));
      await finger.moveBy(const Offset(40, 0));
      await tester.pump();
      final shown = windowOf(tester);
      final rebuilt = <Widget>{};
      debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(const Offset(5, 0));
        await tester.pump();
      }
      debugOnRebuildDirtyWidget = null;
      expect(windowOf(tester).from, lessThan(shown.from));
      expect(rebuilt.whereType<TrackTile>(), isEmpty);
      expect(rebuilt.whereType<TimeAxis>(), isEmpty);
      for (final MapEntry(:key, :value) in tiles.entries) {
        expect(key.widget, same(value));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(
        (tester
                .widget<TrackTile>(find.byKey(const ValueKey('track_weight')))
                .track as LineTrack)
            .lines
            .single
            .line,
        same(line),
      );
    });
  });

  testDiary('a flick downwards never moves the time', (tester) async {
    await fill(tester);
    await show(tester, const OverviewPage(), size: const Size(412, 600));
    final before = windowOf(tester);
    final finger =
        await tester.startGesture(tester.getCenter(plot('estradiol')));
    await finger.moveBy(const Offset(40, -90));
    await finger.moveBy(const Offset(40, -90));
    await tester.pump();
    expect(windowOf(tester), before);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testDiary('a rebuild keeps the rows, a new value makes them anew',
      (tester) async {
    await fill(tester);
    final tracks = await tracksOf(tester);
    final state = tester.state<_TracksState>(find.byType(_Tracks));
    state.rebuild();
    await tester.pump();
    expect(state.tracks, same(tracks));
    await tester.runAsync(() => state.context
        .read<MeasurementProvider>()
        .add(_weight(DateTime(2026, 8, 1, 7), 90)));
    await tester.pumpAndSettle();
    expect(
      keyed(state.tracks, 'weight').days.first,
      Date(year: 2026, month: 8, day: 1),
    );
  });

  group('a day', () {
    testDiary('opens with a tap, and a near value wins', (tester) async {
      await fill(tester);
      await show(tester, const OverviewPage());
      await tester.tapAt(spotOf(tester, 'doses:estradiol', ago(8)));
      await tester.pumpAndSettle();
      expect(dayOf(tester), ago(8));
      Navigator.of(tester.element(find.byType(DayPage))).pop();
      await tester.pumpAndSettle();
      await tester.tapAt(spotOf(tester, 'doses:estradiol', ago(7)));
      await tester.pumpAndSettle();
      expect(dayOf(tester), ago(8));
      Navigator.of(tester.element(find.byType(DayPage))).pop();
      await tester.pumpAndSettle();
      await tester.tapAt(spotOf(tester, 'doses:estradiol', ago(4)));
      await tester.pumpAndSettle();
      expect(dayOf(tester), ago(4));
    });

    testDiary('is read out and stepped through in every row', (tester) async {
      await fill(tester);
      final semantics = tester.ensureSemantics();
      await show(tester, const OverviewPage());
      SemanticsNode node() => tester
          .getSemantics(find.byKey(const ValueKey('days_doses:estradiol')));
      void perform(SemanticsAction action) =>
          tester.binding.performSemanticsAction(SemanticsActionEvent(
            type: action,
            nodeId: node().id,
            viewId: tester.view.viewId,
          ));
      expect(node().label, 'Estradiol, ${t.doses}');
      expect(node().value, endsWith(t.trackedNothing));
      for (final (days, state) in [
        (1, 'taken'),
        (8, 'taken'),
        (15, 'missed')
      ]) {
        perform(SemanticsAction.decrease);
        await tester.pumpAndSettle();
        expect(node().value.toLowerCase(), contains('$state: 1'),
            reason: '$days');
        expect(node().value, contains('${ago(days).day}'));
      }
      for (var i = 0; i < 3; i++) {
        perform(SemanticsAction.decrease);
        await tester.pumpAndSettle();
      }
      expect(windowOf(tester).from, lessThan(dayX(ago(36))));
      perform(SemanticsAction.increase);
      await tester.pumpAndSettle();
      perform(SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(dayOf(tester), ago(29));
      semantics.dispose();
    });

    testDiary('before 04:00 doses and blood tests are of yesterday',
        (tester) async {
      final night = DateTime(2026, 12, 10, 2, 30);
      await tester.runAsync(() async {
        final schedule = aMedicationSchedule(
          id: 1,
          scheduling: anAsNeededStrategy(),
          startDate: ago(60),
        );
        await db.insert('medication_schedules', schedule.toMap());
        await db.insert(
          'medication_intakes',
          MedicationIntake(
            id: 2,
            takenDose: Decimal.one,
            takenDateTime: night.toUtc(),
            takenTimeZone: 'Europe/Paris',
            scheduleId: 1,
            molecule: schedule.molecule,
            administrationRoute: schedule.administrationRoute,
            dosingBasis: schedule.dosingBasis,
          ).toMap(),
        );
        await db.insert('nikki_measurements', _weight(night, 70).toMap());
        await db.insert(
          'blood_tests',
          BloodTest(
            id: 9,
            dateTime: night.toUtc(),
            timeZone: 'Europe/Paris',
            testosteroneLevels:
                UnitValue(Decimal.fromInt(20), TestosteroneUnit.ng_dL),
          ).toMap(),
        );
        await load();
      });
      final tracks = await tracksOf(tester);
      expect(keyed(tracks, 'doses:estradiol').days, [ago(3)]);
      expect(keyed<MarkTrack>(tracks, 'doses:estradiol').running,
          [(first: ago(3), last: ago(3))]);
      expect(keyed(tracks, 'weight').days, [ago(2)]);
      final testosterone = keyed<LineTrack>(tracks, 'testosterone');
      expect(testosterone.days, [ago(3)]);
      expect(
        testosterone.lines.single.line
            .between(0, 99999, daysPerPoint: 0.1)
            .single
            .single
            .x,
        closeTo(dayX(ago(2)) + 2.5 / 24, 1e-9),
      );
      await show(tester, DayPage(ago(3)));
      expect(
          find.byType(TakenTile).evaluate().length +
              find.byType(DoseTile).evaluate().length,
          1);
      expect(find.byKey(const ValueKey('bloodTestOfDay_9')), findsOneWidget);
      await show(tester, DayPage(ago(2)));
      expect(find.byType(TakenTile), findsNothing);
      expect(find.byType(DoseTile), findsNothing);
      expect(find.byKey(const ValueKey('bloodTestOfDay_9')), findsNothing);
      expect(find.text('70.0 kg'), findsWidgets);

      await tester
          .runAsync(() => preferences.setOverviewRows(['testosterone']));
      await show(tester, const OverviewPage());
      for (final range in [LevelDuration.month, LevelDuration.twoWeeks]) {
        await tester.tap(find.text(range.label).first);
        await tester.pumpAndSettle();
        final box = tester.getRect(plot('testosterone'));
        final shown = windowOf(tester);
        final x = dayX(ago(2)) + 2.5 / 24;
        await tester.tapAt(Offset(
          box.left + (x - shown.from) / shown.days * box.width,
          box.center.dy,
        ));
        await tester.pumpAndSettle();
        expect(dayOf(tester), ago(3), reason: range.label);
        Navigator.of(tester.element(find.byType(DayPage))).pop();
        await tester.pumpAndSettle();
      }
    });

    testDiary('leads from every value to its page', (tester) async {
      await fill(tester);
      Future<void> leads(int daysAgo, Finder from, Type page) async {
        await show(tester, DayPage(ago(daysAgo)), size: const Size(412, 2400));
        await tester.tap(from.first);
        await tester.pumpAndSettle();
        expect(find.byType(page), findsOneWidget, reason: '$page');
      }

      await leads(6, find.byType(DoseTile), EditIntakePage);
      await leads(6, find.byType(EstradiolTile), ChartPage);
      await leads(6, find.byKey(const ValueKey('levelOfDay_estradiol')),
          BloodTestsChartPage);
      await leads(6, find.byKey(const ValueKey('levelOfDay_testosterone')),
          BloodTestsChartPage);
      await leads(
          6, find.byKey(const ValueKey('labOfDay_ferritin')), LabMarkerPage);
      await leads(6, find.text(t.bodyWeight), WeightChartPage);
      await leads(6, find.textContaining(' kcal'), FoodValuesPage);
      await leads(6, find.text(t.systolic), NewDayValuesPage);
      await leads(3, find.text(t.symptomHeadache), SymptomPage);
      await show(tester, DayPage(ago(15)), size: const Size(412, 2400));
      expect(find.textContaining(t.doseMissed), findsWidgets);
    });

    testDiary('goes on to days with only a symptom or a blood test',
        (tester) async {
      await tester.runAsync(() async {
        for (final days in [30, 20]) {
          await db.insert(
            'nikki_symptoms',
            Symptom(name: 'nausea', days: [ago(days)], enteredAt: now).toMap(),
          );
        }
        await load();
      });
      await show(tester, DayPage(ago(25)));
      expect(find.text(t.dayEmpty), findsOneWidget);
      await tester.tap(find.byIcon(Symbols.chevron_left_rounded));
      await tester.pumpAndSettle();
      expect(find.text(t.symptomNausea), findsOneWidget);
      expect(find.text(t.dayEmpty), findsNothing);
      await tester.tap(find.byIcon(Symbols.chevron_right_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text(t.symptomNausea), findsOneWidget);
    });
  });

  group('the values', () {
    testDiary('stand where they were measured, in the chosen units',
        (tester) async {
      await tester.runAsync(() async {
        for (final (days, kg) in const [(18, 70.0), (17, 71.0), (9, 69.0)]) {
          await db.insert(
            'nikki_measurements',
            _weight(ago(days).toDateTime(), kg).toMap(),
          );
        }
        await db.insert(
          'blood_tests',
          BloodTest(
            dateTime: DateTime(2026, 12, 6, 18).toUtc(),
            timeZone: 'Europe/Paris',
            estradiolLevels: UnitValue(
                Decimal.fromInt(300), EstradiolUnit.pmol_L,
                comparison: ValueComparison.below),
          ).toMap(),
        );
        await preferences.setWeightUnit(WeightUnit.lb);
        await preferences.setEstradiolUnit(EstradiolUnit.pg_mL);
        await load();
      });
      await show(tester, const OverviewPage());
      LineChartData chart(String key) => tester
          .widget<LineChart>(
              find.descendant(of: plot(key), matching: find.byType(LineChart)))
          .data;
      const today = 20799.0;
      expect(dayX(Date(year: 2026, month: 12, day: 12)), today);
      final weight = chart('weight');
      expect((weight.minX, weight.maxX), (today + 4 - 30, today + 4));
      final spots = [
        for (final spot in weight.lineBarsData.single.spots)
          spot.isNull() ? null : (spot.x, spot.y.toStringAsFixed(1)),
      ];
      expect(spots, [
        (today - 17.5, '154.3'),
        (today - 16.5, '156.5'),
        null,
        (today - 8.5, '152.1'),
        null,
      ]);
      expect((weight.minY, weight.maxY), (150, 158));
      for (final label in ['150', '158']) {
        expect(find.text(label), findsOneWidget);
      }
      final estradiol = chart('estradiol').lineBarsData.single;
      expect(estradiol.spots.first.x, today - 6 + 0.75);
      expect(estradiol.spots.first.y, closeTo(300 / 3.671, 0.1));
      expect(
        estradiol.dotData.getDotPainter(estradiol.spots.first, 0, estradiol, 0),
        isA<LabBoundPainter>()
            .having((it) => it.bound, 'bound', LabBound.below),
      );
    });

    for (final ester in Ester.values) {
      testDiary('of ${ester.name} follow the curve on Levels', (tester) async {
        final doses = [
          for (var i = 0; i < 9; i++)
            anInjection(
              id: i + 1,
              ester: ester,
              dose: Decimal.fromInt(4),
              takenDateTime: DateTime.utc(2026, 11, 2, 7, 13)
                  .add(Duration(hours: 109 * i, minutes: 17 * i)),
            ),
        ];
        final test = BloodTest(
          dateTime: DateTime.utc(2026, 11, 20, 8),
          timeZone: 'Europe/Paris',
          estradiolLevels:
              UnitValue(Decimal.fromInt(1700), EstradiolUnit.pmol_L),
        );
        await tester.runAsync(() async {
          for (final dose in doses) {
            await db.insert('medication_intakes', dose.toMap());
          }
          await db.insert('blood_tests', test.toMap());
          await preferences.setCalibrationEnabled(true);
          await preferences.setEstradiolUnit(EstradiolUnit.pmol_L);
          await load();
        });
        final factor = calculateFactor([test], doses, true);
        expect(factor, isNot(closeTo(1, 0.01)));
        final line = keyed<LineTrack>(await tracksOf(tester), 'estradiol')
            .lines
            .first
            .line
            .between(0, 99999, daysPerPoint: 0.001)
            .single;
        expect(line.first.x, wallClockX(doses.first.takenDateTime!.toLocal()));
        expect(line.last.x, wallClockX(now));
        final peak = line.map((it) => it.y).max;
        var next = 1;
        for (var time = doses.first.takenDateTime!;
            time.isBefore(now);
            time = time.add(const Duration(minutes: 23))) {
          final x = wallClockX(time.toLocal());
          while (line[next].x < x) {
            next++;
          }
          final (before, after) = (line[next - 1], line[next]);
          final share =
              after.x == before.x ? 0 : (x - before.x) / (after.x - before.x);
          final drawn = before.y + (after.y - before.y) * share;
          final level = GraphCalculator().totalConcentrationAtTime(
              time, doses, EstradiolUnit.pmol_L,
              factor: factor);
          expect(drawn, closeTo(level, peak * 0.02), reason: '$time');
        }
      });
    }

    testDiary('of a typed half-life halve in that time and end now',
        (tester) async {
      await fill(tester);
      await tester.runAsync(() => preferences.saveCompound(preferences
          .compoundFor(const Molecule(name: 'Semaglutide', massUnit: 'mg'))!
          .copyWith(halfLifeHours: Decimal.fromInt(48))));
      final curve = keyed<LineTrack>(
          await tracksOf(tester), 'curve:semaglutide:mg:injection');
      final points =
          curve.lines.first.line.between(0, 99999, daysPerPoint: 0.001).single;
      final peak = List.generate(points.length, (index) => index).lastWhere(
          (index) =>
              index > 0 &&
              index + 1 < points.length &&
              points[index + 1].x < dayX(ago(7)) &&
              points[index].y > points[index - 1].y &&
              points[index].y >= points[index + 1].y);
      var rose = peak;
      while (rose > 0 && points[rose].y > points[rose - 1].y) {
        rose--;
      }
      expect(points[peak].x - points[rose].x, closeTo(2, 0.25));
      var falling = (0, 0);
      var since = 0;
      for (var index = 1; index < points.length; index++) {
        if (points[index].y > points[index - 1].y) {
          since = index;
        } else if (index - since > falling.$2 - falling.$1) {
          falling = (since, index);
        }
      }
      final earlier =
          points.firstWhere((it) => it.x >= points[falling.$1].x + 6);
      final later = points.firstWhere((it) => it.x >= earlier.x + 2);
      expect(later.y / earlier.y, closeTo(math.pow(0.5, 2 * 24 / 48), 0.02));
      expect(points.last.x, wallClockX(now));
      expect(points.first.y, 0);
      expect(points[1].y, greaterThan(0));
      expect(curve.valueOn(today), isNotNull);
      expect(curve.valueOn(today.add(const Duration(days: 1))), isNull);
      expect(curve.valueOn(ago(121)), isNull);
    });

    testDiary('of food leave out today and days that are not complete',
        (tester) async {
      await fill(tester);
      await tester.runAsync(() async {
        await db.insert(
          'nikki_meals',
          Meal(
            day: '2026-12-09',
            time: DateTime(2026, 12, 9, 18),
            daytime: 'dinner',
            name: 'Bread',
            food: 'Bread',
            amount: 1,
            unit: 'portion',
            nutrients: const {'energy_kcal': 200.0},
            source: 'yazio',
            key: 'bread',
          ).toMap(),
        );
        await load();
      });
      final tracks = await tracksOf(tester);
      expect(keyed(tracks, 'energy').days.last, ago(1));
      expect(keyed(tracks, 'energy').days, contains(ago(3)));
      expect(keyed(tracks, 'systolic').days.last, today);
      final fiber = tracks.firstWhere((track) => track.name == t.fiber).days;
      expect(fiber, isNot(contains(ago(3))));
      expect(fiber, contains(ago(4)));
    });

    testDiary('start at zero only where an amount is drawn', (tester) async {
      await fill(tester);
      await show(tester, const OverviewPage(), size: const Size(412, 4000));
      double lowest(String key) => tester
          .widget<LineChart>(
              find.descendant(of: plot(key), matching: find.byType(LineChart)))
          .data
          .minY;
      expect(lowest('estradiol'), 0);
      expect(lowest('weight'), greaterThan(60));
    });

    testDiary('of two units are two rows, a bound is a mark of its own',
        (tester) async {
      await fill(tester);
      await tester.runAsync(() async {
        await db.insert('nikki_lab_results', {
          ...LabResult(
            id: 5,
            marker: 'ferritin',
            bound: LabBound.exact,
            value: '40',
            unit: 'pmol/L',
          ).toMap(),
          'bloodTestId': (await db.query('blood_tests', limit: 1)).single['id'],
          'position': 1,
        });
        await load();
      });
      final labs = [
        for (final track in await tracksOf(tester))
          if (track.group == TrackGroup.labValues) track as LineTrack,
      ];
      expect({for (final track in labs) track.unit}, {'ng/mL', 'pmol/L'});
      final ferritin = labs.firstWhere((track) => track.unit == 'ng/mL');
      final points =
          ferritin.lines.single.line.between(0, 99999, daysPerPoint: 0.1);
      expect([for (final piece in points) piece.length], [1, 2]);
      expect(points.first.single.bound, LabBound.below);
      await tester.runAsync(() => preferences.setOverviewRows([ferritin.key]));
      await show(tester, const OverviewPage());
      Set<LabBound> legend() =>
          tester.widget<LabChartLegend>(find.byType(LabChartLegend)).bounds;
      expect(legend(), isNot(contains(LabBound.below)));
      await tester.tap(find.text(t.overviewAllTime).first);
      await tester.pumpAndSettle();
      expect(legend(), contains(LabBound.below));
    });

    testDiary('stay in the middle of their day across clock changes',
        (tester) async {
      final days = [
        Date(year: 2026, month: 3, day: 28),
        Date(year: 2026, month: 3, day: 29),
        Date(year: 2026, month: 3, day: 30),
        Date(year: 2026, month: 10, day: 25),
        Date(year: 2026, month: 10, day: 26),
      ];
      await tester.runAsync(() async {
        for (final day in days) {
          await db.insert(
            'nikki_measurements',
            _weight(DateTime(day.year, day.month, day.day, 23, 40), 70).toMap(),
          );
        }
        await load();
      });
      final weight = keyed<LineTrack>(await tracksOf(tester), 'weight');
      expect(weight.days, days);
      expect([
        for (final piece
            in weight.lines.single.line.between(0, 99999, daysPerPoint: 0.1))
          for (final point in piece) point.x,
      ], [
        for (final day in days) dayX(day) + 0.5,
      ]);
    });
  });

  testDiary('computes the rows once the page stands', (tester) async {
    await fill(tester);
    await show(tester, const Scaffold(body: LevelsPage()));
    await tester.tap(find.text(t.overviewTitle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(t.overviewTitle), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(TimeAxis), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(TimeAxis), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testDiary('waits for every list', (tester) async {
    await fill(tester);
    providers = [
      ...providers,
      ChangeNotifierProvider<FactProvider>(create: (_) => _LoadingFacts()),
    ];
    sized(tester, const Size(412, 900));
    await tester.pumpWidget(wrap(const OverviewPage()));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(TimeAxis), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testDiary('fits a phone on its side', (tester) async {
    await fill(tester);
    await tester.runAsync(() => preferences.setShadedCompound('biotin'));
    for (final language in ['en', 'de']) {
      LocaleSettings.setLocaleRawSync(language);
      for (final textScale in [1.0, 2.0]) {
        sized(tester, const Size(740, 360));
        for (final page in const [OverviewPage(), _RowsPage()]) {
          await tester.pumpWidget(
              wrap(page, textScale: textScale, locale: Locale(language)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull,
              reason: '$page $language $textScale');
          expect(cutTexts(tester), isEmpty);
        }
      }
    }
  });

  testDiary('stays readable at every size', (tester) async {
    await fill(tester);
    await tester.runAsync(() => preferences.setShadedCompound('biotin'));
    for (final language in ['en', 'de']) {
      LocaleSettings.setLocaleRawSync(language);
      for (final (width, textScale, brightness) in const [
        (320.0, 1.0, Brightness.light),
        (320.0, 2.0, Brightness.dark),
        (412.0, 1.0, Brightness.dark),
        (412.0, 2.0, Brightness.light),
      ]) {
        sized(tester, Size(width, 3000));
        for (final (name, page) in <(String, Widget)>[
          ('overview', const OverviewPage()),
          ('rows', const _RowsPage()),
          ('day', DayPage(ago(6))),
        ]) {
          final reason = '$name $language $width $textScale';
          await tester.pumpWidget(wrap(page,
              textScale: textScale,
              brightness: brightness,
              locale: Locale(language)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: reason);
          expectLabelsApart(tester, reason);
          expect(brokenWords(tester), isEmpty, reason: reason);
          expect(cutTexts(tester), isEmpty, reason: reason);
        }
      }
    }
  });

  testWidgets('draws every screen in both themes and languages',
      (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.runAsync(() async {
        await fillDiary(db, now);
        await load();
        await preferences.setShadedCompound('biotin');
      });
      final folder = Platform.environment['PICTURES'];
      for (final (name, language, brightness, size, textScale) in const [
        ('light_en_412', 'en', Brightness.light, Size(412, 1500), 1.0),
        ('dark_de_412', 'de', Brightness.dark, Size(412, 1500), 1.0),
        ('light_de_320', 'de', Brightness.light, Size(320, 1500), 1.0),
        ('dark_en_320_2', 'en', Brightness.dark, Size(320, 1800), 2.0),
        ('light_de_412_2', 'de', Brightness.light, Size(412, 1800), 2.0),
      ]) {
        LocaleSettings.setLocaleRawSync(language);
        sized(tester, size);
        for (final (screen, page) in <(String, Widget)>[
          ('overview', const OverviewPage()),
          ('rows', const _RowsPage()),
          ('day', DayPage(Date(year: 2026, month: 12, day: 6))),
          ('levels', const Scaffold(body: LevelsPage())),
        ]) {
          final view = GlobalKey();
          await tester.pumpWidget(RepaintBoundary(
            key: view,
            child: wrap(
              page,
              textScale: textScale,
              brightness: brightness,
              locale: Locale(language),
            ),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$screen $name');
          if (folder == null) continue;
          await tester.runAsync(() async {
            final image = await (view.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: folder.endsWith('small') ? 1 : 2);
            final data = await image.toByteData(format: ImageByteFormat.png);
            await File('$folder/${screen}_$name.png')
                .writeAsBytes(data!.buffer.asUint8List());
          });
        }
      }
    });
  });
}

/// @agent claude-opus-5-6
Measurement _weight(DateTime time, double value) => Measurement(
      time: time,
      kind: MeasurementKind.weight,
      value: value,
      unit: 'kg',
      source: 'scale',
    );

/// @agent claude-opus-5-6
class _LoadingFacts extends FactProvider {
  _LoadingFacts() : super(topics: const []);

  @override
  bool get isLoading => true;
}

/// @agent claude-opus-5-6
class _RowsPage extends StatefulWidget {
  const _RowsPage();

  @override
  State<_RowsPage> createState() => _RowsPageState();
}

/// @agent claude-opus-5-6
class _RowsPageState extends State<_RowsPage> with DiaryTracks {
  @override
  Widget build(BuildContext context) => OverviewRowsPage(watchTracks());
}

/// @agent claude-opus-5-6
class _Tracks extends StatefulWidget {
  const _Tracks();

  @override
  State<_Tracks> createState() => _TracksState();
}

/// @agent claude-opus-5-6
class _TracksState extends State<_Tracks> with DiaryTracks {
  late List<Track> tracks;

  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    tracks = watchTracks();
    return const SizedBox.shrink();
  }
}
