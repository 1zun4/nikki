import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/measurements_csv.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/body/body_page.dart';
import 'package:mona/ui/views/body/body_settings_page.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/composition_page.dart';
import 'package:mona/ui/views/body/measurements_page.dart';
import 'package:mona/ui/views/body/new_tape_page.dart';
import 'package:mona/ui/views/body/new_weight_page.dart';
import 'package:mona/ui/views/body/progress.dart';
import 'package:mona/ui/views/body/weight_chart_page.dart';
import 'package:mona/ui/views/home/settings/data/import_page.dart';
import 'package:mona/ui/views/home/settings/settings_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../diary.dart';

/// @agent claude-opus-5-6
class _App implements AccountApp {
  AppProblem? problem;
  int syncs = 0;

  @override
  String get id => 'yazio';

  @override
  String get name => 'YAZIO';

  @override
  String get source => 'yazio';

  @override
  Future<Map<String, String>?> signIn(String user, String password,
          {required AskCode askCode}) async =>
      null;

  @override
  Future<AppReport> sync(Tokens tokens, FetchedDays days,
      {void Function(int done, int total)? onProgress}) async {
    syncs++;
    return problem == null ? (leftOut: 0, skippedDays: 0) : throw problem!;
  }
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
void main() {
  late Database db;
  late PreferencesService prefs;
  late MeasurementProvider measurements;
  late MealProvider meals;
  late FactProvider facts;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  Future<void> resetDb(WidgetTester tester) async {
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = await AppDatabase.getInstance().database;
      prefs = await PreferencesService.init();
      measurements = MeasurementProvider(repository: db.measurementRepository);
      await measurements.fetchMeasurements();
      meals = MealProvider(repository: db.mealRepository);
      await meals.fetchMeals();
      facts = FactProvider();
      while (facts.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
  }

  Widget wrap(
    Widget child, {
    bool dark = false,
    double textScale = 1.0,
    Locale locale = const Locale('en'),
    List<LinkedApp> apps = const [],
  }) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PreferencesService>.value(value: prefs),
          ChangeNotifierProvider<MeasurementProvider>.value(
              value: measurements),
          ChangeNotifierProvider<MealProvider>.value(value: meals),
          ChangeNotifierProvider(create: (_) => TodayProvider()),
          ChangeNotifierProvider<FactProvider>.value(value: facts),
          ChangeNotifierProvider(
              create: (_) =>
                  LinkedAppProvider(onStored: () async {}, apps: apps)),
        ],
        child: MaterialApp(
          locale: locale,
          theme: ThemeData.light(useMaterial3: true),
          darkTheme: ThemeData.dark(useMaterial3: true),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: inner!,
          ),
          home: child,
        ),
      );

  Future<void> pushPage(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(wrap(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => page),
            ),
            child: const Text('launch'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('launch'));
    await settle(tester);
  }

  List<Measurement> fullDiary() {
    final start = DateTime(2025, 9, 1, 8, 0);
    final items = <Measurement>[];
    for (var w = 0; w < 30; w++) {
      final d = start.add(Duration(days: w * 7));
      final weight = w < 10
          ? 88.0 - w * 0.8
          : w < 15
              ? 80.0 + (w - 10) * 1.8
              : 89.0 - (w - 15) * 0.9;
      items.add(Measurement(
        time: d,
        kind: MeasurementKind.weight,
        value: weight,
        unit: 'kg',
      ));
      items.add(Measurement(
        time: d,
        kind: MeasurementKind.fatPct,
        value: 26.0 - w * 0.1,
        unit: '%',
      ));
      items.add(Measurement(
        time: d,
        kind: MeasurementKind.muscle,
        value: 53.0,
        unit: 'kg',
      ));
      items.add(Measurement(
        time: d,
        kind: MeasurementKind.waterPct,
        value: 54.0,
        unit: '%',
      ));
      items.add(Measurement(
        time: d,
        kind: MeasurementKind.visceralFat,
        value: 6.0,
        unit: '',
      ));
      items.add(Measurement(
        time: d,
        kind: MeasurementKind.bone,
        value: 2.8,
        unit: 'kg',
      ));
    }
    for (final (day, waistNavel, waistNarrow, waistWho, hip, neck) in [
      (DateTime(2025, 9, 1, 10), 90.0, 82.0, 85.0, 104.0, 35.0),
      (DateTime(2026, 3, 20, 10), 82.0, 72.0, 76.0, 99.0, 34.0),
    ]) {
      for (final (kind, val) in [
        (MeasurementKind.bust, 94.0),
        (MeasurementKind.underBust, 80.0),
        (MeasurementKind.waistNavel, waistNavel),
        (MeasurementKind.waistNarrowest, waistNarrow),
        (MeasurementKind.waistWho, waistWho),
        (MeasurementKind.hip, hip),
        (MeasurementKind.thigh, 57.0),
        (MeasurementKind.arm, 30.0),
        (MeasurementKind.neck, neck),
      ]) {
        items.add(Measurement(
          time: day,
          kind: kind,
          value: val,
          unit: 'cm',
        ));
      }
    }
    return items;
  }

  testWidgets(
      'responsive matrix: 320 and 412 dp, German, 1.0x and 2.0x, full and empty, zero overflows',
      (tester) async {
    LocaleSettings.setLocaleRawSync('de');
    addTearDown(() => LocaleSettings.setLocaleRawSync('en'));
    await resetDb(tester);

    for (final isFull in [false, true]) {
      await tester.runAsync(() async {
        await db.delete('nikki_measurements');
        if (isFull) {
          await prefs.setHeightCm(172.0);
          await prefs.setGoalWeightKg(68.0, startKg: 89.0);
          await measurements.addAll(fullDiary());
        } else {
          await prefs.setHeightCm(null);
          await prefs.setGoalWeightKg(null);
          await measurements.fetchMeasurements();
        }
      });

      for (final width in [320.0, 412.0]) {
        for (final scale in [1.0, 2.0]) {
          tester.view.physicalSize = Size(width, 915);
          tester.view.devicePixelRatio = 1.0;

          final screens = <Widget>[
            const Scaffold(body: BodyPage()),
            const WeightChartPage(),
            const CompositionPage(),
            const MeasurementsPage(),
            const BodySettingsPage(),
            const NewWeightPage(),
            const NewTapePage(),
          ];

          for (final screen in screens) {
            await tester.pumpWidget(wrap(
              screen,
              dark: width == 320.0,
              textScale: scale,
              locale: const Locale('de'),
            ));
            await settle(tester);
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'isFull=$isFull width=$width scale=$scale screen=${screen.runtimeType}',
            );
          }

          if (isFull) {
            await tester.pumpWidget(wrap(
              const Scaffold(body: BodyPage()),
              dark: true,
              textScale: scale,
              locale: const Locale('de'),
            ));
            await settle(tester);
            for (final tab in [t.bodyTape, t.bodyProgress]) {
              await tester.tap(
                find
                    .descendant(
                      of: find.byKey(const ValueKey('bodySectionToggle')),
                      matching: find.text(tab),
                    )
                    .first,
              );
              await settle(tester);
              expect(
                tester.takeException(),
                isNull,
                reason: 'isFull=$isFull width=$width scale=$scale tab=$tab',
              );
            }
          }
        }
      }
    }
    tester.view.reset();
  });

  testWidgets('the add button never covers the end of the page',
      (tester) async {
    tester.view.physicalSize = const Size(412, 500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await resetDb(tester);
    await tester.runAsync(() => measurements.addAll(fullDiary()));
    await tester.pumpWidget(wrap(const Scaffold(body: BodyPage())));
    await settle(tester);

    final scroll = find.byKey(const ValueKey('bodySectionScroll_0'));
    await tester.drag(scroll, const Offset(0, -9000));
    await settle(tester);
    final content =
        find.descendant(of: scroll, matching: find.byType(Column)).first;
    expect(tester.getBottomLeft(content).dy.round(),
        lessThanOrEqualTo(tester.getBottomLeft(scroll).dy - 88));
  });

  testWidgets('Overview shows plain trend text, BMI facts, and chart semantics',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.runAsync(() async {
      await prefs.setHeightCm(172.0);
      await prefs.setGoalWeightKg(68.0, startKg: 89.0);
      await measurements.addAll(fullDiary());
    });

    final semanticsHandle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(const Scaffold(body: BodyPage())));
    await settle(tester);

    expect(find.textContaining('Last weighed:'), findsOneWidget);
    expect(find.textContaining('below the highest weight'), findsOneWidget);
    expect(find.textContaining('exponential'), findsNothing);
    expect(find.byType(FactTile), findsNWidgets(4));
    expect(
      find.bySemanticsLabel(RegExp('Weight from .* to .*: from .* to .* kg')),
      findsOneWidget,
    );
    expect(find.widgetWithText(ListTile, 'Body fat'), findsOneWidget);
    semanticsHandle.dispose();
  });

  testWidgets(
      'CompositionPage fixes dashed swatches, plots lb muscle under Mass, hides empty Mass chart, and shows older metric dates',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.runAsync(() async {
      await prefs.setWeightUnit(WeightUnit.lb);
      await measurements.addAll([
        Measurement(
          time: DateTime(2026, 6, 1, 8),
          kind: MeasurementKind.weight,
          value: 75.0,
          unit: 'kg',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8),
          kind: MeasurementKind.fatPct,
          value: 24.0,
          unit: '%',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8),
          kind: MeasurementKind.muscle,
          value: 50.0,
          unit: 'kg',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8),
          kind: MeasurementKind.waterPct,
          value: 55.0,
          unit: '%',
        ),
        Measurement(
          time: DateTime(2026, 6, 10, 8),
          kind: MeasurementKind.visceralFat,
          value: 7.0,
          unit: '',
        ),
      ]);
    });

    await tester.pumpWidget(wrap(const CompositionPage()));
    await settle(tester);

    final boxes = tester.widgetList<ColoredBox>(
      find.descendant(
        of: find.byType(BodyChartLegend),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(boxes, isNotEmpty);
    for (final box in boxes) {
      final size = tester.getSize(find.byWidget(box));
      expect(size.height, greaterThanOrEqualTo(3.0));
    }

    final lineChart = tester.widget<LineChart>(find.byType(LineChart));
    final muscleSpots = lineChart.data.lineBarsData.last.spots;
    expect(muscleSpots.single.y, closeTo(WeightUnit.lb.fromKg(50.0), 0.1));

    expect(find.text('110.2 lb'), findsOneWidget);
    expect(find.text('55.0 %'), findsOneWidget);
    expect(find.text('Jun 1, 2026'), findsWidgets);

    await tester.tap(
      find
          .descendant(
            of: find.byKey(const ValueKey('compositionTabToggle')),
            matching: find.text(t.bodyCompositionPercent),
          )
          .first,
    );
    await settle(tester);
    expect(find.byType(LineChart), findsOneWidget);

    await tester.runAsync(() async {
      await db.delete('nikki_measurements');
      await measurements.addAll([
        Measurement(
          time: DateTime(2026, 6, 1, 8),
          kind: MeasurementKind.fatPct,
          value: 24.0,
          unit: '%',
        ),
      ]);
    });
    await tester.pumpWidget(wrap(CompositionPage(key: UniqueKey())));
    await settle(tester);
    expect(find.byType(LineChart), findsNothing);
    expect(find.byType(BodyChartLegend), findsNothing);
  });

  testWidgets(
      'WeightChartPage shows reference values in legend, clean rows, and years on 10-year span',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.runAsync(() async {
      await prefs.setHeightCm(172.0);
      await prefs.setGoalWeightKg(68.0, startKg: 90.0);
      await measurements.addAll([
        for (var y = 2016; y <= 2026; y++)
          Measurement(
            time: DateTime(y, 6, 15, 8),
            kind: MeasurementKind.weight,
            value: 90.0 - (y - 2016) * 1.5,
            unit: 'kg',
          ),
      ]);
    });

    await tester.pumpWidget(wrap(const WeightChartPage()));
    await settle(tester);

    expect(find.textContaining('Goal 68.0 kg'), findsOneWidget);
    expect(find.textContaining('BMI 25 = 74.0 kg'), findsOneWidget);
    expect(find.text(t.bodyDiffToTrend), findsOneWidget);
    expect(find.text(t.bodyHighestWeight), findsOneWidget);

    await tester.tap(
      find
          .descendant(
            of: find.byType(BodyRangeSelector),
            matching: find.text(t.allItemsFilter),
          )
          .first,
    );
    await settle(tester);
    expect(find.textContaining('2016'), findsWidgets);

    await tester.tap(
      find
          .descendant(
            of: find.byKey(const ValueKey('weightChartModeToggle')),
            matching: find.text(t.bodyWeeksMode),
          )
          .first,
    );
    await settle(tester);
    expect(find.byType(LineChart), findsOneWidget);
  });

  testWidgets('Progress hides empty phases and milestones, switches metrics',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.runAsync(() async {
      await measurements.addAll([
        Measurement(
          time: DateTime(2026, 6, 1, 8),
          kind: MeasurementKind.weight,
          value: 75.0,
          unit: 'kg',
        ),
        Measurement(
          time: DateTime(2026, 6, 2, 8),
          kind: MeasurementKind.fatPct,
          value: 24.0,
          unit: '%',
        ),
      ]);
    });

    await tester.pumpWidget(wrap(const Scaffold(body: BodyPage())));
    await settle(tester);
    await tester.tap(
      find
          .descendant(
            of: find.byKey(const ValueKey('bodySectionToggle')),
            matching: find.text(t.bodyProgress),
          )
          .first,
    );
    await settle(tester);

    expect(find.text(t.bodyPhases), findsNothing);
    expect(find.text(t.bodyMilestones), findsNothing);
    expect(find.byKey(const ValueKey('singleMetricDropdown')), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<SingleBodyMetric>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${t.bodyFatPct} (%)').last);
    await settle(tester);
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('${t.bodyFatPct} (%)'), findsOneWidget);
  });

  testWidgets('BMI 25 never stands without what the WHO means by it',
      (tester) async {
    tester.view.physicalSize = const Size(412, 9000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.runAsync(() async {
      await prefs.setHeightCm(170);
      await measurements.addAll([
        for (var day = 0; day < 20; day++)
          Measurement(
            time: DateTime(2026, 5, 1 + day, 8),
            kind: MeasurementKind.weight,
            value: 76 - day / 2,
            unit: 'kg',
          ),
      ]);
    });
    final classes = find.textContaining('the WHO calls 18.5 to 24.99');

    await tester.pumpWidget(wrap(const Scaffold(body: BodyPage())));
    await settle(tester);
    await tester.tap(
      find
          .descendant(
            of: find.byKey(const ValueKey('bodySectionToggle')),
            matching: find.text(t.bodyProgress),
          )
          .first,
    );
    await settle(tester);
    expect(find.text('BMI 25'), findsOneWidget);
    expect(classes, findsOneWidget);

    await pushPage(tester, const WeightChartPage());
    expect(find.textContaining('BMI 25 = '), findsOneWidget);
    expect(classes, findsOneWidget);

    await tester.runAsync(() => prefs.setHeightCm(null));
    await settle(tester);
    expect(find.textContaining('BMI 25'), findsNothing);
    expect(classes, findsNothing);
  });

  testWidgets(
      'NewWeightPage validates >100%, uses kind as edit title, preserves untouched value and deletes',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await pushPage(tester, const NewWeightPage());

    expect(find.text('${t.bodyWeight} (kg)'), findsOneWidget);
    expect(find.text('${t.bodyFatPct} (%)'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('fatPctField')), '105');
    await tester.pump();
    expect(find.text(t.bodyMaxPercent), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('fatPctField')), '24,5');
    await tester.enterText(find.byKey(const ValueKey('weightField')), '74,2');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('saveWeightButton')));
    await settle(tester);

    final stored = measurements.measurements;
    expect(stored, hasLength(2));
    final fat = stored.firstWhere((m) => m.kind == MeasurementKind.fatPct);
    expect(fat.value, closeTo(24.5, 1e-9));

    await pushPage(tester, NewWeightPage(existing: fat));
    expect(find.text(t.bodyFatPct), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('deleteMeasurementButton')));
    await settle(tester);
    await tester.tap(find.text(t.delete).last);
    await settle(tester);
    expect(measurements.measurements, hasLength(1));
  });

  testWidgets(
      'NewTapePage edits in place without drifting untouched inches and keeps duplicate same-day rows',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.runAsync(() async {
      await prefs.setLengthUnit(LengthUnit.inch);
      const source = MeasurementsCsv();
      final incoming = await source.read(
        Uint8List.fromList(utf8.encode(
          'time,waist_who_in,hip_in\n2026-06-01T08:00:00,31.25,39.0\n',
        )),
        dayStart: 240,
      );
      await (await Merge.prepare(db, source.id, incoming!.rows))
          .apply(const {}, prefs);
      await measurements.fetchMeasurements();
    });

    final beforeRows = List<Measurement>.from(measurements.measurements);
    final waistRow =
        beforeRows.firstWhere((m) => m.kind == MeasurementKind.waistWho);
    final hipRow = beforeRows.firstWhere((m) => m.kind == MeasurementKind.hip);

    await pushPage(
      tester,
      NewTapePage(
        initialDate: Date(year: 2026, month: 6, day: 1),
        existingRows: beforeRows,
      ),
    );

    expect(find.text('${t.bodyBust} (in)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('saveTapeButton')));
    await settle(tester);

    final afterBareSave = measurements.measurements;
    final waistAfter =
        afterBareSave.firstWhere((m) => m.kind == MeasurementKind.waistWho);
    expect(waistAfter.id, waistRow.id);
    expect(waistAfter.value, closeTo(31.25, 1e-9));
    expect(waistAfter.source, waistRow.source);
    expect(waistAfter.key, waistRow.key);

    await pushPage(
      tester,
      NewTapePage(
        initialDate: Date(year: 2026, month: 6, day: 1),
        existingRows: afterBareSave,
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('tapeField_hip')),
      '38.5',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('saveTapeButton')));
    await settle(tester);

    final hipAfter = measurements.measurements
        .firstWhere((m) => m.kind == MeasurementKind.hip);
    expect(hipAfter.id, hipRow.id);
    expect(hipAfter.value, closeTo(38.5, 1e-9));
    expect(hipAfter.key, hipRow.key);

    final reIncoming = await const MeasurementsCsv().read(
      Uint8List.fromList(utf8.encode(
        'time,waist_who_in,hip_in\n2026-06-01T08:00:00,31.25,39.0\n',
      )),
      dayStart: 240,
    );
    final reMerge = await tester.runAsync(
      () => Merge.prepare(db, 'measurements_csv', reIncoming!.rows),
    );
    expect(
      reMerge!.rows.every((r) => r.state == MergeState.present),
      isTrue,
    );

    await tester.runAsync(() async {
      await measurements.add(Measurement(
        time: DateTime(2026, 6, 1, 20, 0),
        kind: MeasurementKind.waistWho,
        value: 31.75,
        unit: 'in',
      ));
    });
    final dupDayRows = [
      for (final m in measurements.measurements)
        if (m.kind.isTape &&
            m.calendarDay == Date(year: 2026, month: 6, day: 1))
          m,
    ];
    await pushPage(
      tester,
      NewTapePage(
        initialDate: Date(year: 2026, month: 6, day: 1),
        existingRows: dupDayRows,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('saveTapeButton')));
    await settle(tester);
    expect(
      measurements.measurements
          .where((m) => m.kind == MeasurementKind.waistWho),
      hasLength(2),
    );
  });

  testWidgets(
      'BodySettingsPage avoids imperial rounding drift, sets goalStartKg, and SettingsPage shows units',
      (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Nikki',
      packageName: 'net.ccbluex.nikki',
      version: '0.2.0',
      buildNumber: '200',
      buildSignature: '',
    );
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.runAsync(() async {
      await prefs.setLengthUnit(LengthUnit.inch);
      await prefs.setWeightUnit(WeightUnit.lb);
      await prefs.setHeightCm(170.0);
      await prefs.setGoalWeightKg(70.0, startKg: 80.0);
      await measurements.add(Measurement(
        time: DateTime(2026, 6, 1, 8),
        kind: MeasurementKind.weight,
        value: 76.0,
        unit: 'kg',
      ));
    });

    await pushPage(tester, const BodySettingsPage());
    await tester.tap(find.byKey(const ValueKey('saveBodySettingsButton')));
    await settle(tester);

    expect(prefs.heightCm, closeTo(170.0, 1e-9));
    expect(prefs.goalWeightKg, closeTo(70.0, 1e-9));
    expect(prefs.goalStartKg, closeTo(80.0, 1e-9));

    await pushPage(tester, const BodySettingsPage());
    await tester.enterText(
      find.byKey(const ValueKey('bodyGoalWeightField')),
      '180',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('saveBodySettingsButton')));
    await settle(tester);
    expect(prefs.goalWeightKg, closeTo(WeightUnit.lb.toKg(180.0), 1e-6));
    expect(prefs.goalStartKg, closeTo(76.0, 1e-6));

    late MedicationScheduleProvider schedules;
    late DailyBackup daily;
    await tester.runAsync(() async {
      schedules = (await db.providers(prefs)).schedules;
      daily = DailyBackup(BackupService(prefs));
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<PreferencesService>.value(value: prefs),
        ChangeNotifierProvider<MeasurementProvider>.value(value: measurements),
        ChangeNotifierProvider<MedicationScheduleProvider>.value(
            value: schedules),
        ChangeNotifierProvider<DailyBackup>.value(value: daily),
      ],
      child: const MaterialApp(home: SettingsPage()),
    ));
    await settle(tester);
    expect(find.textContaining('lb · in'), findsOneWidget);
  });

  testWidgets('a corrected value of the scale becomes one typed by hand',
      (tester) async {
    await resetDb(tester);
    final weighed = Measurement(
      time: DateTime(2026, 6, 2, 7),
      kind: MeasurementKind.weight,
      value: 174.4,
      unit: 'kg',
      source: 'scale',
      key: '1/weight',
    );
    await tester.runAsync(() => measurements.addAll([
          weighed,
          Measurement(
            time: DateTime(2026, 6, 2, 12),
            kind: MeasurementKind.energy,
            value: 1800,
            unit: 'kcal',
            source: 'yazio',
          ),
        ]));
    await tester.pumpWidget(wrap(const MeasurementsPage()));
    await settle(tester);
    expect(find.textContaining('Mi Fit'), findsOneWidget);
    expect(find.textContaining('kcal'), findsNothing);

    await pushPage(tester, NewWeightPage(existing: weighed));
    await tester.enterText(find.byKey(const ValueKey('weightField')), '74.4');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('saveWeightButton')));
    await settle(tester);
    final corrected = measurements.measurements.single;
    expect((corrected.id, corrected.value, corrected.source),
        (weighed.id, 74.4, 'manual'));
  });

  testWidgets(
      'MeasurementsPage groups by calendar day and ImportPage shows skipped lines',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.runAsync(() async {
      await measurements.add(Measurement(
        time: DateTime(2026, 6, 15, 0, 30),
        kind: MeasurementKind.weight,
        value: 74.2,
        unit: 'kg',
      ));
    });

    await tester.pumpWidget(wrap(const MeasurementsPage()));
    await settle(tester);
    expect(find.text(t.bodyHistory), findsOneWidget);
    expect(find.text('Jun 15, 2026'), findsOneWidget);

    const csv = 'date,weight_kg,fat_pct\n'
        '2026-06-01,75.0,24.0\n'
        '2026-02-30,74.5,23.5\n'
        '2026-06-03,74.0,150\n';
    late ({
      MedicationScheduleProvider schedules,
      MedicationIntakeProvider intakes,
      SupplyItemProvider supplies,
      BloodTestProvider bloodTests,
      MeasurementProvider measurements,
      MealProvider meals,
    }) lists;
    await tester.runAsync(() async {
      lists = await db.providers(prefs);
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<PreferencesService>.value(value: prefs),
        ChangeNotifierProvider<MedicationScheduleProvider>.value(
            value: lists.schedules),
        ChangeNotifierProvider<MedicationIntakeProvider>.value(
            value: lists.intakes),
        ChangeNotifierProvider<SupplyItemProvider>.value(value: lists.supplies),
        ChangeNotifierProvider<BloodTestProvider>.value(
            value: lists.bloodTests),
        ChangeNotifierProvider<MeasurementProvider>.value(
            value: lists.measurements),
        ChangeNotifierProvider<MealProvider>.value(value: lists.meals),
      ],
      child: MaterialApp(
        home: ImportPage(Uint8List.fromList(utf8.encode(csv))),
      ),
    ));
    await settle(tester);

    expect(find.text(t.measurementsCsv), findsOneWidget);
    expect(
      find.text(t.importSkippedLines(count: 2, lines: '3, 4')),
      findsOneWidget,
    );
  });

  testWidgets(
      'BodySettingsPage shows empty CSV message and BodyPage ignores unrelated prefs',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await resetDb(tester);
    await tester.pumpWidget(wrap(const BodySettingsPage()));
    await settle(tester);
    await tester.tap(find.text(t.exportMeasurementsCsv));
    await settle(tester);
    expect(find.text(t.exportMeasurementsCsvEmpty), findsOneWidget);

    await tester.runAsync(() async {
      await measurements.add(Measurement(
        time: DateTime(2026, 6, 15, 8),
        kind: MeasurementKind.weight,
        value: 74.2,
        unit: 'kg',
      ));
    });
    await tester.pumpWidget(wrap(const Scaffold(body: BodyPage())));
    await settle(tester);
    await tester.runAsync(() => prefs.setNotificationsEnabled(false));
    await settle(tester);
    expect(find.textContaining('74.2'), findsWidgets);
  });

  testWidgets('a sign-in that cannot be read is named on the empty tab',
      (tester) async {
    await resetDb(tester);
    FlutterSecureStorage.setMockInitialValues({'yazio': 'no json'});
    await tester
        .pumpWidget(wrap(const Scaffold(body: BodyPage()), apps: [_App()]));
    await settle(tester);
    expect(find.byKey(const ValueKey('yazioNotice')), findsOneWidget);
  });

  for (final hasValues in [true, false]) {
    testWidgets(
        'a linked app ${hasValues ? 'beside values' : 'without any value'} '
        'can be pulled and says what is wrong', (tester) async {
      await resetDb(tester);
      if (hasValues) {
        await tester.runAsync(() => measurements.addAll(fullDiary()));
      }
      final app = _App();
      final notice = find.byKey(const ValueKey('yazioNotice'));
      Future<void> pull() async {
        await tester.fling(find.byType(BodyPage), const Offset(0, 400), 1500);
        await settle(tester);
      }

      FlutterSecureStorage.setMockInitialValues({});
      await tester
          .pumpWidget(wrap(const Scaffold(body: BodyPage()), apps: [app]));
      await settle(tester);
      expect(find.text(t.bodyEmpty), hasValues ? findsNothing : findsOneWidget);
      if (hasValues) {
        final indicator =
            tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
        expect(
            indicator.notificationPredicate(ScrollEndNotification(
                metrics: FixedScrollMetrics(
                    minScrollExtent: 0,
                    maxScrollExtent: 0,
                    pixels: 0,
                    viewportDimension: 1,
                    axisDirection: AxisDirection.down,
                    devicePixelRatio: 1),
                context: tester.element(find.byType(BodyPage)))),
            isFalse);
      }
      await pull();
      expect((app.syncs, notice.evaluate().length), (0, 0));

      await tester.pumpWidget(const SizedBox());
      FlutterSecureStorage.setMockInitialValues({
        'yazio': jsonEncode({
          'user': 'me@example.org',
          'tokens': {'access': 'a'},
          'lastTry': clock.now().toIso8601String(),
        }),
      });
      await tester
          .pumpWidget(wrap(const Scaffold(body: BodyPage()), apps: [app]));
      await settle(tester);
      expect(app.syncs, 0);
      expect(find.text(t.bodyEmpty), hasValues ? findsNothing : findsOneWidget);

      app.problem = AppProblem.unreachable;
      await pull();
      expect((app.syncs, notice.evaluate().length), (1, 0));
      app.problem = AppProblem.nonsense;
      await pull();
      expect((app.syncs, notice.evaluate().length), (2, 1));
      app.problem = null;
      await pull();
      expect((app.syncs, notice.evaluate().length), (3, 0));
    });
  }
}
