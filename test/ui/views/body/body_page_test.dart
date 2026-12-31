import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/repository.dart';
import 'package:mona/ui/views/body/body_page.dart';
import 'package:mona/ui/views/body/composition_page.dart';
import 'package:mona/ui/views/body/weight_chart_page.dart';
import 'package:mona/ui/views/home/settings/data/import_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../../diary.dart';

/// @agent gemini-4-neon
void main() {
  tzdata.initializeTimeZones();

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
  }

  Future<
      ({
        Database db,
        PreferencesService prefs,
        MeasurementProvider measurements,
        FactProvider facts,
      })> setupEnv(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    late Database db;
    late PreferencesService prefs;
    late MeasurementProvider measurements;
    late FactProvider facts;

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = await AppDatabase.getInstance().database;
      prefs = await PreferencesService.init();
      await prefs.setHeightCm(170.0);
      await prefs.setGoalWeightKg(68.0);
      measurements = MeasurementProvider(
        repository: Repository<Measurement>(
          db: db,
          tableName: 'nikki_measurements',
          toMap: (m) => m.toMap(),
          fromMap: Measurement.fromMap,
        ),
      );
      facts = FactProvider();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });

    return (db: db, prefs: prefs, measurements: measurements, facts: facts);
  }

  Widget wrap(
    PreferencesService prefs,
    MeasurementProvider measurements,
    FactProvider facts,
    Widget child,
  ) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: prefs),
          ChangeNotifierProvider.value(value: measurements),
          ChangeNotifierProvider.value(value: facts),
        ],
        child: MaterialApp(home: Scaffold(body: child)),
      );

  testWidgets('shows trend weight, BMI facts, scale values and BIA facts',
      (tester) async {
    final env = await setupEnv(tester);
    await tester.runAsync(() async {
      await env.measurements.addAll([
        Measurement(
          time: DateTime(2026, 5, 1, 8, 0),
          kind: MeasurementKind.weight,
          value: 76.0,
          unit: 'kg',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8, 0),
          kind: MeasurementKind.weight,
          value: 72.0,
          unit: 'kg',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8, 0),
          kind: MeasurementKind.fatPct,
          value: 24.0,
          unit: '%',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8, 0),
          kind: MeasurementKind.waterPct,
          value: 54.0,
          unit: '%',
        ),
      ]);
    });

    await tester.pumpWidget(
      wrap(env.prefs, env.measurements, env.facts, const BodyPage()),
    );
    await settle(tester);

    expect(find.text(t.bodyTrendWeight), findsOneWidget);
    expect(find.text(t.bodyTrendSubtitle), findsOneWidget);
    expect(find.text('24.9'), findsOneWidget);
    expect(find.byType(FactTile), findsWidgets);
    expect(find.textContaining('WHO'), findsWidgets);
    expect(find.textContaining('weak current'), findsOneWidget);
  });

  testWidgets('shows Tape WHR, US Navy toggle, input error guard and facts',
      (tester) async {
    final env = await setupEnv(tester);
    final d = DateTime(2026, 6, 10, 12, 0);
    await tester.runAsync(() async {
      await env.measurements.addAll([
        Measurement(
            time: d, kind: MeasurementKind.neck, value: 33.0, unit: 'cm'),
        Measurement(
            time: d,
            kind: MeasurementKind.waistNarrowest,
            value: 70.0,
            unit: 'cm'),
        Measurement(
            time: d,
            kind: MeasurementKind.waistNavel,
            value: 33.01,
            unit: 'cm'),
        Measurement(
            time: d, kind: MeasurementKind.waistWho, value: 76.0, unit: 'cm'),
        Measurement(
            time: d, kind: MeasurementKind.hip, value: 95.0, unit: 'cm'),
      ]);
    });

    await tester.pumpWidget(
      wrap(env.prefs, env.measurements, env.facts, const BodyPage()),
    );
    await settle(tester);

    await tester.tap(
      find
          .descendant(
            of: find.byKey(const ValueKey('bodySectionToggle')),
            matching: find.text(t.bodyTape),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('0.80'), findsOneWidget);
    expect(find.textContaining(t.bodyNavyInputError), findsOneWidget);
    expect(find.text(t.bodyNavyWomenLabel), findsOneWidget);
    expect(find.textContaining('US Navy'), findsWidgets);

    await tester.tap(
      find
          .descendant(
            of: find.byKey(const ValueKey('navyFormulaToggle')),
            matching: find.text(t.bodyNavyWomen),
          )
          .first,
    );
    await settle(tester);
    expect(env.prefs.navyFormula, NavyFormulaChoice.women);
    expect(find.textContaining(t.bodyNavyInputError), findsNothing);
  });

  testWidgets('WeightChartPage and CompositionPage show their facts',
      (tester) async {
    final env = await setupEnv(tester);
    await tester.runAsync(() async {
      await env.measurements.addAll([
        Measurement(
          time: DateTime(2026, 6, 1, 8, 0),
          kind: MeasurementKind.weight,
          value: 75.0,
          unit: 'kg',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8, 0),
          kind: MeasurementKind.fatPct,
          value: 25.0,
          unit: '%',
        ),
      ]);
    });

    await tester.pumpWidget(
      wrap(env.prefs, env.measurements, env.facts, const WeightChartPage()),
    );
    await settle(tester);
    expect(find.textContaining('0.5 kg or more'), findsOneWidget);

    await tester.pumpWidget(
      wrap(env.prefs, env.measurements, env.facts, const CompositionPage()),
    );
    await settle(tester);
    expect(find.textContaining('trans women'), findsWidgets);
    expect(find.textContaining('trans men'), findsWidgets);
  });

  testWidgets('ImportPage previews and imports a measurements CSV',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    late Database db;
    late PreferencesService prefs;
    late ({
      MedicationScheduleProvider schedules,
      MedicationIntakeProvider intakes,
      SupplyItemProvider supplies,
      BloodTestProvider bloodTests,
    }) lists;
    late MeasurementProvider measurements;

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = await AppDatabase.getInstance().database;
      prefs = await PreferencesService.init();
      lists = await db.providers(prefs);
      measurements = MeasurementProvider(
        repository: Repository<Measurement>(
          db: db,
          tableName: 'nikki_measurements',
          toMap: (m) => m.toMap(),
          fromMap: Measurement.fromMap,
        ),
      );
      await measurements.fetchMeasurements();
    });

    final csv = Uint8List.fromList(utf8.encode(
      'date,weight_kg,fat_pct\n2026-06-01,74.2,23.1\n2026-06-05,73.8,22.9\n',
    ));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: prefs),
          ChangeNotifierProvider.value(value: lists.schedules),
          ChangeNotifierProvider.value(value: lists.intakes),
          ChangeNotifierProvider.value(value: lists.supplies),
          ChangeNotifierProvider.value(value: lists.bloodTests),
          ChangeNotifierProvider.value(value: measurements),
        ],
        child: MaterialApp(home: ImportPage(csv)),
      ),
    );
    await settle(tester);

    expect(find.text(t.measurementsCsv), findsOneWidget);
    expect(find.text(t.bodyValuesTable), findsOneWidget);
    expect(find.text(t.importMissing), findsNothing);

    await tester.tap(find.byKey(const ValueKey('importConfirm')));
    await settle(tester);

    expect(measurements.measurements, hasLength(4));
  });
}
