import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/helpers/medication_intake_l10n.dart';
import 'package:mona/i18n/helpers/merge_row_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/repository.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_main_info.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/intakes/choose_schedule_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/intakes/intakes_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/new_blood_test_page.dart';
import 'package:mona/ui/views/supplies/edit_item_page.dart';
import 'package:mona/ui/views/supplies/pharmacy_page.dart';
import 'package:mona/ui/widgets/meal_timing_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// @agent gemini-4-neon
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Etc/UTC'));

  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider scheduleProvider;
  late MedicationIntakeProvider intakeProvider;
  late SupplyItemProvider supplyProvider;
  late ScheduleStateProvider stateProvider;
  late Molecule b12;
  late MedicationSchedule schedule;
  late MedicationIntake intake;
  late MedicationSupplyItem supply;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Etc/UTC' : null,
    );
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();

    b12 = const Molecule(name: 'vitamin b12', massUnit: 'mg');
    await preferences.setCompoundDisplayUnit(b12, DoseUnit.ug);

    scheduleProvider = MedicationScheduleProvider(
      preferences: preferences,
      repository: Repository<MedicationSchedule>(
        db: db,
        tableName: 'medication_schedules',
        toMap: (s) => s.toMap(),
        fromMap: (m) =>
            MedicationScheduleMapper.fromMap(Map<String, dynamic>.from(m)),
      ),
    );
    intakeProvider = MedicationIntakeProvider(
      repository: Repository<MedicationIntake>(
        db: db,
        tableName: 'medication_intakes',
        toMap: (i) => i.toMap(),
        fromMap: (m) =>
            MedicationIntakeMapper.fromMap(Map<String, dynamic>.from(m)),
      ),
    );
    supplyProvider = SupplyItemProvider(
      repository: Repository<SupplyItem>(
        db: db,
        tableName: 'supply_items',
        toMap: (i) => i.toMap(),
        fromMap: (m) => SupplyItemMapper.fromMap(Map<String, dynamic>.from(m)),
      ),
    );
    stateProvider = ScheduleStateProvider(db: db);

    while (scheduleProvider.isLoading ||
        intakeProvider.isLoading ||
        supplyProvider.isLoading ||
        stateProvider.isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }

    final scheduleId = DateTime.utc(2026, 6, 1, 8).millisecondsSinceEpoch;
    schedule = MedicationSchedule(
      id: scheduleId,
      name: 'Morning B12',
      dose: Decimal.parse('0.5'),
      molecule: b12,
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
      scheduling:
          DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
    );
    await scheduleProvider.add(schedule);

    supply = MedicationSupplyItem(
      id: scheduleId + 1,
      name: 'B12 Pack',
      totalDose: Decimal.parse('30'),
      dosePerUnit: Decimal.parse('0.5'),
      molecule: b12,
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
    );
    await supplyProvider.add(supply);

    intake = MedicationIntake(
      id: scheduleId + 2,
      takenDose: Decimal.parse('0.5'),
      takenDateTime: DateTime.utc(2026, 6, 1, 8, 5),
      takenTimeZone: 'Etc/UTC',
      scheduleId: scheduleId,
      molecule: b12,
      administrationRoute: AdministrationRoute.oral,
      medicationSupplyItemId: scheduleId + 1,
      dosingBasis: DosingBasis.mass,
    );
    await intakeProvider.add(intake);
  });

  Widget wrap(Widget child) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: scheduleProvider),
          ChangeNotifierProvider.value(value: intakeProvider),
          ChangeNotifierProvider.value(value: supplyProvider),
          ChangeNotifierProvider.value(value: stateProvider),
          ChangeNotifierProvider(create: (_) => TodayProvider()),
          ChangeNotifierProvider(create: (_) => FactProvider()),
        ],
        child: MaterialApp(
          builder: (context, child) => withMaterialUiTheme(
            scheme: Theme.of(context).colorScheme,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Scaffold(body: child),
        ),
      );

  testWidgets('every screen shows 500 µg instead of 0.5 mg', (tester) async {
    expect(Regimen(schedule).localizedSummary, contains('500 µg'));
    expect(intake.localizedSummary, contains('500 µg'));
    expect(supply.localizedSummary, contains('500 µg'));
    expect(
        supply.localizedSupplyAmount(Decimal.parse('0.5')), contains('500 µg'));

    final (merge, diffRow) = (await tester.runAsync(() async {
      final m = await Merge.prepare(db, 'test', [
        IncomingRow(
          table: 'medication_schedules',
          key: '1',
          values: schedule.toMap()..remove('id'),
        ),
      ]);
      final d = await Merge.prepare(db, 'test', [
        IncomingRow(
          table: 'medication_schedules',
          key: '${schedule.id}',
          id: schedule.id,
          values: (schedule.copyWith(dose: Decimal.parse('1')).toMap())
            ..remove('id'),
        ),
      ]);
      return (m, d);
    }))!;
    expect(
      merge.rows.single.title(DateFormat.yMMMd('en')),
      'Morning B12',
    );
    expect(
      diffRow.rows.single.localizedChange(DateFormat.yMMMd('en')),
      contains('500 µg → 1000 µg'),
    );

    await tester.pumpWidget(wrap(
      IntakeTile(IntakeSlot(
        schedule: schedule,
        status: ScheduleStatus.today,
        date: Date.today(),
        time: const TimeOfDay(hour: 8, minute: 0),
      )),
    ));
    await tester.pump();
    expect(find.textContaining('500 µg'), findsOneWidget);

    await tester.pumpWidget(wrap(TakeMedicationPage(schedule)));
    await tester.pump();
    expect(find.text('500'), findsOneWidget);
    expect(find.text('µg'), findsWidgets);

    await tester.pumpWidget(wrap(ChooseSchedulePage()));
    await tester.pump();
    expect(find.textContaining('500 µg'), findsOneWidget);

    await tester.pumpWidget(wrap(IntakesPage()));
    await tester.pump();
    expect(find.textContaining('500 µg'), findsOneWidget);

    await tester.pumpWidget(wrap(EditIntakePage(intake)));
    await tester.pump();
    expect(find.text('500'), findsOneWidget);
    expect(find.text('µg'), findsWidgets);

    await tester.pumpWidget(wrap(EditScheduleMainInfoPage(schedule: schedule)));
    await tester.pump();
    expect(find.text('500'), findsOneWidget);
    expect(find.text('µg'), findsWidgets);

    await tester.pumpWidget(wrap(const PharmacyPage()));
    await tester.pump();
    expect(find.textContaining('500 µg'), findsOneWidget);

    await tester.pumpWidget(wrap(EditItemPage(item: supply)));
    await tester.pump();
    expect(find.text('500'), findsOneWidget);
    expect(find.text('µg'), findsWidgets);
  });

  testWidgets('saving a supply without a change changes nothing in its row',
      (tester) async {
    final item = supply.copyWith(
      totalDose: Decimal.parse('10'),
      usedDose: Decimal.parse('2'),
      dosePerUnit: Decimal.parse('3.809523809523809523'),
    );
    Future<List<Map<String, Object?>>> rows() async =>
        (await tester.runAsync(() => db.query('supply_items')))!;
    await tester.runAsync(() => supplyProvider.updateItem(item));
    final before = await rows();
    await tester.pumpWidget(wrap(const SizedBox()));
    Navigator.of(tester.element(find.byType(SizedBox).first)).push(
      MaterialPageRoute<void>(builder: (_) => EditItemPage(item: item)),
    );
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await tester.tap(find.byIcon(Symbols.save_rounded));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(find.byType(EditItemPage), findsNothing);
    expect(await rows(), before);
  });

  testWidgets('MealTimingPicker never preselects an option', (tester) async {
    await tester.pumpWidget(wrap(
      MealTimingPicker(value: null, onChanged: (_) {}),
    ));
    await tester.pump();

    for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) {
      expect(chip.selected, isFalse);
    }
  });

  testWidgets('NewBloodTestPage shows biotin fact when biotin is scheduled',
      (tester) async {
    await tester.runAsync(() async {
      final biotinSchedule = MedicationSchedule(
        id: DateTime.utc(2026, 5, 1).millisecondsSinceEpoch,
        name: 'Biotin',
        dose: Decimal.parse('0.05'),
        molecule: const Molecule(name: 'biotin', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        startDate: Date(year: 2014, month: 1, day: 1),
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(biotinSchedule);
    });

    final factProvider = FactProvider(topics: [
      FactTopicMapper.fromJson(
        File('assets/facts/biotin.json').readAsStringSync(),
      ),
    ]);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: scheduleProvider),
          ChangeNotifierProvider.value(value: factProvider),
        ],
        child: MaterialApp(
          builder: (context, child) => withMaterialUiTheme(
            scheme: Theme.of(context).colorScheme,
            child: child ?? const SizedBox.shrink(),
          ),
          home: NewBloodTestPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Biotin and lab tests'), findsOneWidget);
  });
}
