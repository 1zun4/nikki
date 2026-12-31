import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/data/import_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../../../../diary.dart';
import '../../../../../services/import/mona_backups.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  tzdata.initializeTimeZones();
  late Database db;
  late PreferencesService preferences;
  late ({
    MedicationScheduleProvider schedules,
    MedicationIntakeProvider intakes,
    SupplyItemProvider supplies,
    BloodTestProvider bloodTests,
    MeasurementProvider measurements,
    MealProvider meals,
  }) providers;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 300; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 16));
      if (i > 5 && find.byType(CircularProgressIndicator).evaluate().isEmpty) {
        break;
      }
    }
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester,
    Uint8List file, {
    Size size = const Size(1080, 6000),
    double? devicePixelRatio,
  }) async {
    tester.view.physicalSize = size;
    if (devicePixelRatio != null) {
      tester.view.devicePixelRatio = devicePixelRatio;
    }
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    final lists = await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = await AppDatabase.getInstance().database;
      preferences = await PreferencesService.init();
      return db.providers(preferences);
    });
    providers = lists!;
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<PreferencesService>.value(value: preferences),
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
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ImportPage(file))),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> import(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('importConfirm')));
    await settle(tester);
  }

  testWidgets('shows what is new and writes it only when asked',
      (tester) async {
    await open(tester, asFile(monaBackup(27)));

    expect(find.text('Mona 1.27.0'), findsOneWidget);
    expect(find.text('Injection, Evening pill'), findsOneWidget);
    expect(find.text('Vial 40 mg/ml, Syringes'), findsOneWidget);
    expect(find.text('Jan 1, 2026 – Jan 6, 2026'), findsOneWidget);
    expect(find.text(t.importChanged), findsNothing);
    expect(await tester.runAsync(db.intakes), isEmpty);

    await import(tester);

    expect(find.byType(ImportPage), findsNothing);
    expect(find.text(t.importDone(count: 8)), findsOneWidget);
    expect(await tester.runAsync(db.intakes), hasLength(3));
    expect(providers.intakes.intakes, hasLength(3));
    expect(providers.schedules.schedules, hasLength(2));
  });

  testWidgets('says that there is nothing to do', (tester) async {
    await open(tester, asFile(monaBackup(27)));
    await import(tester);
    await tester.tap(find.text('open'));
    await settle(tester);

    expect(find.text(t.importNothingNew), findsOneWidget);
    expect(find.text(t.importNew), findsNothing);
    await import(tester);
    expect(find.byType(ImportPage), findsOneWidget);
  });

  testWidgets('replaces only what is ticked', (tester) async {
    await open(tester, asFile(monaBackup(27)));
    await import(tester);
    final backup = monaBackup(27);
    rowOf(backup, 'medication_schedules', injections)['dose'] = '5';
    rowOf(backup, 'medication_intakes', firstDose)
      ..['notes'] = null
      ..['placements'] = '[]';
    await open(tester, asFile(backup));

    expect(find.text('Amount: 4 mg → 5 mg'), findsOneWidget);
    expect(find.text('Notes: First one → None\nApplication sites'),
        findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey(('medication_schedules', injections))));
    await tester.pumpAndSettle();
    await import(tester);

    expect(find.text(t.importDone(count: 1)), findsOneWidget);
    final schedules = await tester.runAsync(db.schedules);
    expect('${schedules![injections]!.dose}', '5');
    final intakes = await tester.runAsync(db.intakes);
    expect(intakes![firstDose]!.notes, 'First one');
  });

  testWidgets('ticks everything at once', (tester) async {
    await open(tester, asFile(monaBackup(27)));
    await import(tester);
    await tester.runAsync(() => db.delete('medication_intakes'));
    await open(tester, asFile(monaBackup(27)));

    expect(find.text(t.importDeleted), findsNWidgets(3));
    await tester.tap(find.text(t.allItemsFilter));
    await tester.pumpAndSettle();
    await import(tester);

    expect(await tester.runAsync(db.intakes), hasLength(3));
  });

  testWidgets('asks for what the file lacks and saves settings cleanly',
      (tester) async {
    await open(tester, asFile(monaBackup(27)));
    await import(tester);
    await open(tester, asFile(monaBackup(27)));

    await tester.tap(find.byKey(const ValueKey('importHrtStart')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('importHrtStartClear')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('importHrtStartClear')));
    await tester.pumpAndSettle();
    expect(find.text(t.hrtStartDateDefault), findsOneWidget);

    final expectedDate = Date.today();
    await tester.tap(find.byKey(const ValueKey('importHrtStart')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(preferences.hrtStartDate, isNull);

    await tester.tap(find.byKey(const ValueKey('importDayStart')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '6');
    await tester.enterText(fields.at(1), '00');
    await tester.tap(find.text('OK'));
    await settle(tester);

    await import(tester);

    expect(find.text(t.importSettingsSaved), findsOneWidget);
    expect(preferences.hrtStartDate, expectedDate);
    expect(preferences.logicalDayStart, const TimeOfDay(hour: 6, minute: 0));
  });

  testWidgets('formats savedAt in local time and entry dates in their timezone',
      (tester) async {
    final backup = monaBackup(27);
    (backup['metadata'] as Map)['export_date'] = '2026-01-05T23:30:00.000Z';
    rowOf(backup, 'medication_intakes', firstDose)
      ..['takenDateTime'] = '2026-01-01T02:00:00.000Z'
      ..['takenTimeZone'] = 'America/New_York';
    rowOf(backup, 'medication_intakes', lateDose)
      ..['takenDateTime'] = '2026-01-01T02:00:00.000Z'
      ..['takenTimeZone'] = 'America/New_York';
    rowOf(backup, 'medication_intakes', pill)
      ..['takenDateTime'] = '2026-01-01T02:00:00.000Z'
      ..['takenTimeZone'] = 'America/New_York';

    await open(tester, asFile(backup));

    expect(find.text('Saved on Jan 6, 2026'), findsOneWidget);
    expect(find.text('Dec 31, 2025'), findsOneWidget);
  });

  testWidgets(
      'keeps cross-table duplicate ids apart and uses binary checkboxes',
      (tester) async {
    const sharedId = 1767225600099;
    final b1 = monaBackup(27);
    rowOf(b1, 'medication_schedules', pills)['id'] = sharedId;
    rowOf(b1, 'medication_intakes', pill)['scheduleId'] = sharedId;
    rowOf(b1, 'blood_tests', bloodTest)['id'] = sharedId;
    await open(tester, asFile(b1));
    await import(tester);

    final b2 = monaBackup(27);
    rowOf(b2, 'medication_schedules', pills)
      ..['id'] = sharedId
      ..['name'] = 'Renamed';
    rowOf(b2, 'medication_intakes', pill)['scheduleId'] = sharedId;
    rowOf(b2, 'blood_tests', bloodTest)
      ..['id'] = sharedId
      ..['notes'] = 'Updated';
    await open(tester, asFile(b2));

    expect(find.byKey(const ValueKey(('medication_schedules', sharedId))),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey(('blood_tests', sharedId))), findsOneWidget);
    final tiles = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    expect(tiles.first.tristate, isTrue);
    expect(tiles.skip(1).every((tile) => !tile.tristate), isTrue);
  });

  testWidgets('builds only the visible ones of 500 changed rows',
      (tester) async {
    final b1 = monaBackup(27);
    final base = rowOf(b1, 'medication_intakes', firstDose);
    (b1['data'] as Map)['medication_intakes'] = [
      for (var i = 0; i < 500; i++)
        {...base, 'id': 1767225600100 + i, 'notes': 'Old $i'},
    ];
    await open(tester, asFile(b1));
    await import(tester);

    final b2 = monaBackup(27);
    (b2['data'] as Map)['medication_intakes'] = [
      for (var i = 0; i < 500; i++)
        {...base, 'id': 1767225600100 + i, 'notes': 'New $i'},
    ];
    final file = asFile(b2);
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<PreferencesService>.value(value: preferences),
        ChangeNotifierProvider<MedicationScheduleProvider>.value(
            value: providers.schedules),
        ChangeNotifierProvider<MedicationIntakeProvider>.value(
            value: providers.intakes),
        ChangeNotifierProvider<SupplyItemProvider>.value(
            value: providers.supplies),
        ChangeNotifierProvider<BloodTestProvider>.value(
            value: providers.bloodTests),
        ChangeNotifierProvider<MeasurementProvider>.value(
            value: providers.measurements),
        ChangeNotifierProvider<MealProvider>.value(value: providers.meals),
      ],
      child: MaterialApp(home: ImportPage(file)),
    ));
    await settle(tester);
    expect(find.byType(CheckboxListTile).evaluate().length, lessThan(40));

    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pump();
    expect(
        tester
            .widget<CheckboxListTile>(find.byType(CheckboxListTile).first)
            .value,
        isTrue);
    expect(find.byType(CheckboxListTile).evaluate().length, lessThan(40));
  });

  testWidgets('lists what Nikki does not know', (tester) async {
    final backup = monaBackup(27);
    (backup['data'] as Map)['cycles'] = [
      {'id': 1},
      {'id': 2},
    ];

    await open(tester, asFile(backup));

    expect(find.text(t.importUnknown), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'cycles'), findsOneWidget);
  });

  testWidgets('says why a file cannot be imported', (tester) async {
    await open(tester, Uint8List.fromList([1, 2, 3]));
    expect(find.text(t.importUnreadable), findsOneWidget);

    final backup = monaBackup(27);
    (backup['metadata'] as Map)['database_version'] = 99;
    await open(tester, asFile(backup));
    expect(find.text(t.importNewerMona), findsOneWidget);
  });
}
