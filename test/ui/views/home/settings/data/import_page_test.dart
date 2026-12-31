import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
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
void main() {
  tzdata.initializeTimeZones();
  late Database db;
  late PreferencesService preferences;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, Uint8List file) async {
    tester.view.physicalSize = const Size(1080, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    final lists = await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = await AppDatabase.getInstance().database;
      preferences = await PreferencesService.init();
      return db.providers(preferences);
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<PreferencesService>.value(value: preferences),
        ChangeNotifierProvider<MedicationScheduleProvider>.value(
            value: lists!.schedules),
        ChangeNotifierProvider<MedicationIntakeProvider>.value(
            value: lists.intakes),
        ChangeNotifierProvider<SupplyItemProvider>.value(value: lists.supplies),
        ChangeNotifierProvider<BloodTestProvider>.value(
            value: lists.bloodTests),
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
    await tester.tap(find.byKey(const ValueKey(injections)));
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

  testWidgets('asks for what the file lacks', (tester) async {
    await open(tester, asFile(monaBackup(27)));

    await tester.tap(find.byKey(const ValueKey('importHrtStart')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(preferences.hrtStartDate, isNull);
    await import(tester);

    expect(preferences.hrtStartDate, Date.today());
    expect(preferences.logicalDayStartMinutesRaw, 240);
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
