import 'dart:async';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/app.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/services/repository.dart';
import 'package:mona/theme/app_theme_controller.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_form_page.dart';
import 'package:mona/ui/views/home/settings/compounds/compounds_page.dart';
import 'package:mona/ui/views/home/settings/compounds/multi_nutrient_tablet_page.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_main_info.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_scheduling_page.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_main_info_page.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_scheduling_page.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/edit_blood_test_page.dart';
import 'package:mona/ui/views/supplies/edit_item_page.dart';
import 'package:mona/ui/views/supplies/new_medication_item_specifics_page.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/dosing_basis_field.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../diary.dart';
import '../services/notification_service_test.dart'
    show FakeFlutterLocalNotificationsPlugin;

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Etc/UTC'));

  late List<FactTopic> allTopics;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
    allTopics = [
      for (final file in Directory('assets/facts')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json')))
        FactTopicMapper.fromJson(file.readAsStringSync()),
    ];
  });

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider scheduleProvider;
  late MedicationIntakeProvider intakeProvider;
  late SupplyItemProvider supplyProvider;
  late ScheduleStateProvider stateProvider;
  late BloodTestProvider bloodTestProvider;
  late FactProvider factProvider;

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Etc/UTC' : null,
    );
    SharedPreferences.setMockInitialValues({});
    selectedPerson = yourself;
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();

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
    bloodTestProvider = BloodTestProvider(
      repository: Repository<BloodTest>(
        db: db,
        tableName: 'blood_tests',
        toMap: (b) => b.toMap(),
        fromMap: (m) => BloodTestMapper.fromMap(Map<String, dynamic>.from(m)),
      ),
    );
    stateProvider = ScheduleStateProvider(db: db);
    factProvider = FactProvider(topics: allTopics);

    while (scheduleProvider.isLoading ||
        intakeProvider.isLoading ||
        supplyProvider.isLoading ||
        bloodTestProvider.isLoading ||
        stateProvider.isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  });

  tearDown(() {
    LocaleSettings.setLocaleRawSync('en');
  });

  Widget wrap(
    Widget child, {
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: scheduleProvider),
          ChangeNotifierProvider.value(value: intakeProvider),
          ChangeNotifierProvider.value(value: supplyProvider),
          ChangeNotifierProvider.value(value: bloodTestProvider),
          ChangeNotifierProvider.value(value: stateProvider),
          ChangeNotifierProvider.value(value: factProvider),
          ChangeNotifierProvider(create: (_) => TodayProvider()),
        ],
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          darkTheme: ThemeData.dark(useMaterial3: true),
          themeMode: themeMode,
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: withMaterialUiTheme(
              scheme: Theme.of(context).colorScheme,
              child: inner ?? const SizedBox.shrink(),
            ),
          ),
          home: child,
        ),
      );

  Future<void> flushDb(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      for (var trip = 0; trip < 8; trip++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 4)));
        await tester.idle();
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  Future<Object?> stored(
    WidgetTester tester,
    String table,
    String column,
  ) async =>
      (await tester.runAsync(() => db.query(table)))!.single[column];

  Future<void> pick(WidgetTester tester, String search, String name) async {
    await tapVisible(tester, find.byKey(const ValueKey('moleculeField')));
    await tester.enterText(
        find.byKey(const ValueKey('compoundSearch')), search);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, name).first);
    await tester.pumpAndSettle();
  }

  group('typing 500 µg saves 0.5 mg in DB across every form', () {
    const b12 = Molecule(name: 'vitamin b12', massUnit: 'mg');
    final schedule = MedicationSchedule(
      id: 1001,
      name: 'B12 Daily',
      dose: Decimal.parse('0.25'),
      molecule: b12,
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
      scheduling:
          DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
    );
    final supply = MedicationSupplyItem(
      id: 1002,
      name: 'B12 Box',
      totalDose: Decimal.parse('2.5'),
      dosePerUnit: Decimal.parse('0.25'),
      molecule: b12,
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
    );

    testWidgets('new schedule', (tester) async {
      await tester.pumpWidget(wrap(const NewScheduleMainInfoPage()));
      await pick(tester, 'b12', 'Vitamin B12');
      await tester.enterText(
          find.byKey(const ValueKey('newScheduleAmount')), '500');
      await tester.pump();
      await tapVisible(tester, find.byKey(const ValueKey('newScheduleNext')));
      await tapVisible(
          tester, find.byKey(const ValueKey('addNotificationTile')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(
          tester, find.byKey(const ValueKey('mealTiming_withMeal')));
      await tester.tap(find.byKey(const ValueKey('newScheduleSave')));
      await flushDb(tester);

      expect(await stored(tester, 'medication_schedules', 'dose'), '0.5');
      expect(
          await stored(tester, 'medication_schedules', 'name'), 'Vitamin B12');
      expect(await stored(tester, 'nikki_schedule_states', 'mealTiming'),
          'withMeal');
    });

    testWidgets('edit schedule, also after switching the unit twice',
        (tester) async {
      await tester.runAsync(() => scheduleProvider.add(schedule));
      await tester
          .pumpWidget(wrap(EditScheduleMainInfoPage(schedule: schedule)));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, '250'), '500');
      await tester.pump();
      await tapVisible(tester, find.byKey(const ValueKey('doseUnit_mg')));
      expect(find.widgetWithText(TextField, '0.5'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('doseUnit_ug')));
      expect(find.widgetWithText(TextField, '500'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('editScheduleSave')));
      await flushDb(tester);

      expect(await stored(tester, 'medication_schedules', 'dose'), '0.5');
    });

    testWidgets('take and edit intake', (tester) async {
      await tester.runAsync(() => scheduleProvider.add(schedule));
      await tester.pumpWidget(wrap(TakeMedicationPage(schedule)));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, '250'), '500');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('takeIntakeSubmit')));
      await flushDb(tester);
      expect(await stored(tester, 'medication_intakes', 'takenDose'), '0.5');

      final intake = intakeProvider.takenIntakes.single
          .copyWith(takenDose: Decimal.parse('0.25'));
      await tester.runAsync(() => intakeProvider.updateIntake(intake));
      await tester.pumpWidget(wrap(EditIntakePage(intake)));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, '250'), '500');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('editIntakeSave')));
      await flushDb(tester);
      expect(await stored(tester, 'medication_intakes', 'takenDose'), '0.5');
    });

    testWidgets('new supply', (tester) async {
      await tester.pumpWidget(
        wrap(const NewMedicationItemSpecificsPage(name: 'B12 Box')),
      );
      await pick(tester, 'b12', 'Vitamin B12');
      await tester.enterText(
          find.byKey(const ValueKey('newMedicationItemTotalAmount')), '10');
      await tester.enterText(
          find.byKey(const ValueKey('newMedicationItemConcentration')), '500');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('newMedicationItemAdd')));
      await flushDb(tester);

      expect(await stored(tester, 'supply_items', 'dosePerUnit'), '0.5');
      expect(await stored(tester, 'supply_items', 'totalDose'), '5');
    });

    testWidgets('edit supply', (tester) async {
      await tester.runAsync(() => supplyProvider.add(supply));
      await tester.pumpWidget(wrap(EditItemPage(item: supply)));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, '250'), '500');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('editItemSave')));
      await flushDb(tester);

      expect(await stored(tester, 'supply_items', 'dosePerUnit'), '0.5');
    });

    testWidgets('an amount typed as µg/day is read anew as µg', (tester) async {
      final patch = MedicationSchedule(
        id: 1003,
        name: 'Patch',
        dose: Decimal.fromInt(50),
        molecule: KnownMolecules.estradiol,
        administrationRoute: AdministrationRoute.patch,
        dosingBasis: DosingBasis.releaseRate,
        scheduling: IntervalDaysSchedule(intervalDays: 3),
      );
      await tester.runAsync(() async {
        await preferences.setCompoundDisplayUnit(
            KnownMolecules.estradiol, DoseUnit.ug);
        await scheduleProvider.add(patch);
      });
      await tester.pumpWidget(wrap(EditScheduleMainInfoPage(schedule: patch)));
      await tester.pump();
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(DosingBasisField),
          matching: find.text('µg'),
        ),
      );
      expect(find.widgetWithText(TextField, '50'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('editScheduleSave')));
      await flushDb(tester);

      expect(await stored(tester, 'medication_schedules', 'dose'), '0.05');
    });

    testWidgets(
        'switching unit in NewScheduleMainInfoPage converts value and does not persist unit until saved',
        (tester) async {
      const d3 = Molecule(name: 'vitamin d3', massUnit: 'mg');
      expect(preferences.compoundByKey('vitamin d3')!.displayUnit, DoseUnit.iu);

      await tester.pumpWidget(wrap(const NewScheduleMainInfoPage()));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('moleculeField')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('compoundSearch')),
        'Colecalciferol',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vitamin D3').first);
      await tester.pumpAndSettle();

      expect(find.text('Vitamin D3'), findsWidgets);
      await tester.enterText(
        find.byKey(const ValueKey('newScheduleAmount')),
        '2000',
      );
      await tester.pump();
      await tapVisible(tester, find.byKey(const ValueKey('doseUnit_ug')));

      expect(find.text('50'), findsOneWidget);
      expect(preferences.compoundFor(d3)!.displayUnit, DoseUnit.iu);
    });
  });

  group('DoseUnitPicker, CompoundPickerPage and Compounds UI', () {
    testWidgets(
        'DoseUnitPicker shows IU only for vitamin D with >=48 dp targets',
        (tester) async {
      DoseUnit selected = DoseUnit.iu;
      await tester.pumpWidget(wrap(Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => DoseUnitPicker(
            molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
            dosingBasis: DosingBasis.mass,
            selectedUnit: selected,
            onUnitChanged: (u) => setState(() => selected = u),
          ),
        ),
      )));
      await tester.pump();

      expect(find.byKey(const ValueKey('doseUnit_iu')), findsWidgets);
      expect(find.text('Vitamin D3 units (IU / µg)'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('doseUnitPicker'))).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(find.byKey(const ValueKey('doseUnit_ug')).first);
      await tester.pump();
      expect(find.text('Vitamin D3 units (IU / µg)'), findsNothing);

      await tester.pumpWidget(wrap(Scaffold(
        body: DoseUnitPicker(
          molecule: const Molecule(name: 'vitamin a', massUnit: 'mg'),
          dosingBasis: DosingBasis.mass,
          selectedUnit: DoseUnit.ug,
          onUnitChanged: (_) {},
        ),
      )));
      await tester.pump();
      expect(find.byKey(const ValueKey('doseUnit_iu')), findsNothing);
    });

    testWidgets(
        'CompoundPickerPage has category chips, bilingual search, localized single synonym, clear button and button semantics on field',
        (tester) async {
      await tester.pumpWidget(wrap(Scaffold(
        body: CompoundPickerField(
          value: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
          onChanged: (_) {},
          label: 'Compound',
        ),
      )));
      await tester.pump();
      final sem =
          tester.getSemantics(find.byKey(const ValueKey('moleculeField')));
      expect(sem.flagsCollection.isButton, isTrue);

      await tester.pumpWidget(wrap(const CompoundPickerPage()));
      await tester.pump();

      expect(find.byKey(const ValueKey('pickerChip_all')), findsOneWidget);
      expect(find.byKey(const ValueKey('pickerChip_vitamin')), findsOneWidget);
      expect(find.byKey(const ValueKey('pickerChip_hormone')), findsOneWidget);
      expect(find.byKey(const ValueKey('pickerChip_medicine')), findsOneWidget);
      expect(find.byKey(const ValueKey('pickerChip_library')), findsOneWidget);
      expect(find.byKey(const ValueKey('pickerChip_custom')), findsOneWidget);

      expect(find.text('Cholecalciferol'), findsOneWidget);
      expect(find.textContaining('Beta-Carotin'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('compoundSearch')),
        'Eisensulfat',
      );
      await tester.pump();
      expect(find.text('Iron'), findsOneWidget);
      expect(find.byKey(const ValueKey('compoundSearchClear')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('compoundSearchClear')));
      await tester.pump();
      expect(find.byKey(const ValueKey('compoundSearchClear')), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('compoundSearch')),
        'NovelBlend',
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('pickerAddByName')), findsOneWidget);
    });

    testWidgets(
        'CompoundFormPage hides delete and locks unit when in use by another person',
        (tester) async {
      final custom = Compound(name: 'SharedMed', rawUnit: 'mg');
      await tester.runAsync(() async {
        await preferences.saveCompound(custom);
        await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
        selectedPerson = 7;
        await scheduleProvider.repository.insert(
          MedicationSchedule(
            id: 700,
            name: 'Sam Med',
            dose: Decimal.one,
            molecule: custom.toMolecule(),
            administrationRoute: AdministrationRoute.oral,
            dosingBasis: DosingBasis.mass,
            scheduling: AsNeededSchedule(),
          ),
        );
        selectedPerson = yourself;
      });

      await tester.pumpWidget(wrap(CompoundFormPage(compound: custom)));
      await flushDb(tester);

      expect(find.byKey(const ValueKey('compoundFormDelete')), findsNothing);
      expect(find.text(t.compoundInUse), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('compoundUnitPicker'))).height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets(
        'MultiNutrientTabletPage lists 27 EU rows in order and saves only filled ones',
        (tester) async {
      await tester.pumpWidget(wrap(const MultiNutrientTabletPage()));
      await tester.pump();

      await tester.enterText(
          find.byKey(const ValueKey('tabletName')), 'Box A-Z');
      for (final amount in ['800', '20']) {
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();
        tester.testTextInput.enterText(amount);
        await tester.pump();
      }

      await tester.tap(find.byKey(const ValueKey('tabletFormSave')));
      await flushDb(tester);

      final saved = preferences.compoundByKey('box a-z');
      expect(saved, isNotNull);
      expect(saved!.rawUnit, 'pieces');
      expect(saved.parts, hasLength(2));
      expect(saved.countsAsMultivitamin, isTrue);
      expect(saved.parts.first.compound, 'vitamin a');
      expect(saved.parts.first.amount, Decimal.parse('0.8'));
      expect(saved.parts.last.compound, 'vitamin d3');
      expect(saved.parts.last.amount, Decimal.parse('0.02'));
      expect(CompoundCatalogue.euAnnexXiiiOrder, hasLength(27));
    });
  });

  testWidgets('CompoundsPage creates, refuses a double, renames and deletes',
      (tester) async {
    await tester.pumpWidget(wrap(const CompoundsPage()));
    await tester.pump();
    expect(find.text(t.noOwnCompounds), findsOneWidget);

    Future<void> name(String text) async {
      await tester.enterText(find.byKey(const ValueKey('compoundName')), text);
      await tester.pump();
    }

    await tapVisible(tester, find.byKey(const ValueKey('addCompoundFab')));
    await name('Eisen');
    expect(find.text(t.compoundDuplicate), findsNothing);
    await name('iron');
    expect(find.text(t.compoundDuplicate), findsOneWidget);
    await name('Moon Dust');
    await tapVisible(tester, find.byKey(const ValueKey('compoundUnit_ug')));
    await tester.tap(find.byKey(const ValueKey('compoundFormSave')));
    await flushDb(tester);
    await tester.pumpAndSettle();
    expect(preferences.ownCompounds.single.displayUnit, DoseUnit.ug);

    await tapVisible(tester, find.text('Moon Dust'));
    await name('Star Dust');
    await tester.tap(find.byKey(const ValueKey('compoundFormSave')));
    await flushDb(tester);
    await tester.pumpAndSettle();
    expect(preferences.ownCompounds.single.key, 'moon dust');
    expect(find.text('Star Dust'), findsOneWidget);

    await tapVisible(tester, find.text('Star Dust'));
    await flushDb(tester);
    await tapVisible(tester, find.byKey(const ValueKey('compoundFormDelete')));
    await tester.tap(find.byKey(const ValueKey('confirmDeleteConfirmButton')));
    await flushDb(tester);
    await tester.pumpAndSettle();
    expect(preferences.ownCompounds, isEmpty);
  });

  testWidgets('a schedule shows its facts and can lose its meal timing',
      (tester) async {
    MedicationSchedule daily(int id, String name) => MedicationSchedule(
          id: id,
          name: name,
          dose: Decimal.fromInt(14),
          molecule: Molecule(name: name, massUnit: 'mg'),
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
          scheduling:
              DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
        );
    final iron = daily(1101, 'iron');
    await tester.runAsync(() async {
      await scheduleProvider.add(iron);
      await scheduleProvider.add(daily(1102, 'calcium'));
      await stateProvider.setMealTiming(1101, MealTiming.beforeMeal);
    });
    await tester.pumpWidget(wrap(EditScheduleSchedulingPage(schedule: iron)));
    await tester.pump();

    await tapVisible(tester, find.byKey(const ValueKey('showMoreFacts')));
    expect(find.text('Iron and calcium'), findsOneWidget);
    await tapVisible(
        tester, find.byKey(const ValueKey('mealTiming_beforeMeal')));
    await tester.tap(find.byType(M3EButton).last);
    await flushDb(tester);

    expect(await tester.runAsync(() => db.query('nikki_schedule_states')),
        isEmpty);
  });

  group('CollapsibleFactsCard, IntakeTile and EditBloodTestPage', () {
    testWidgets('CollapsibleFactsCard caps at 3 rows and expands remaining',
        (tester) async {
      final ironFacts = factProvider.allFacts
          .where((f) => f.compounds.contains('iron'))
          .take(5)
          .toList();
      await tester.pumpWidget(wrap(Scaffold(
        body: SingleChildScrollView(
          child: CollapsibleFactsCard(
            facts: ironFacts,
            allFactsLabel: 'All facts on Iron',
            allFactsCompounds: const {'iron'},
          ),
        ),
      )));
      await tester.pump();

      expect(find.byKey(const ValueKey('showMoreFacts')), findsOneWidget);
      expect(find.text('2 more facts'), findsOneWidget);
      expect(find.byKey(const ValueKey('allFactsOnCompound')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('showMoreFacts')));
      await tester.pump();
      expect(find.byKey(const ValueKey('showMoreFacts')), findsNothing);

      final first = ironFacts.first;
      expect(find.text(first.text.en), findsNothing);
      await tapVisible(tester, find.text(first.label!.en));
      expect(find.text(first.text.en), findsOneWidget);

      await tapVisible(
          tester, find.byKey(const ValueKey('allFactsOnCompound')));
      expect(find.byType(FactsPage), findsOneWidget);
    });

    testWidgets(
        'IntakeTile has trailing 48 dp check button with label, logs on tap, and shows 8s Undo SnackBar',
        (tester) async {
      final schedule = MedicationSchedule(
        id: 801,
        name: 'Vitamin D3',
        dose: Decimal.parse('0.05'),
        molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await tester.runAsync(() async {
        await scheduleProvider.add(schedule);
        await stateProvider.setMealTiming(801, MealTiming.withMeal);
      });

      await tester.pumpWidget(wrap(Scaffold(
        body: ListView(
          children: [
            IntakeTile(IntakeSlot(
              schedule: schedule,
              status: ScheduleStatus.today,
              date: Date.today(),
              time: const TimeOfDay(hour: 8, minute: 0),
            )),
          ],
        ),
      )));
      await tester.pump();

      final buttonFinder = find.byKey(const ValueKey('quickTake_801_8_0'));
      expect(buttonFinder, findsOneWidget);
      expect(tester.getSize(buttonFinder).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(buttonFinder).height, greaterThanOrEqualTo(48));
      expect(find.byTooltip('Enter Vitamin D3 as taken'), findsOneWidget);
      expect(find.textContaining('With a meal'), findsOneWidget);

      await tester.tap(buttonFinder);
      await tester.tap(buttonFinder);
      await flushDb(tester);
      await tester.pump();

      expect(intakeProvider.takenIntakes, hasLength(1));
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await flushDb(tester);
      expect(intakeProvider.takenIntakes, isEmpty);

      await tester.pumpAndSettle();
      await tester.tap(buttonFinder);
      await flushDb(tester);
      expect(find.text('Undo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);

      Future<void> pumpTile(
              MedicationSchedule schedule, ScheduleStatus status) =>
          tester.pumpWidget(wrap(Scaffold(
            body: IntakeTile(IntakeSlot(
              schedule: schedule,
              status: status,
              date: Date.today(),
              time: const TimeOfDay(hour: 8, minute: 0),
            )),
          )));

      await pumpTile(schedule, ScheduleStatus.taken);
      expect(buttonFinder, findsNothing);
      await pumpTile(
        schedule.copyWith(administrationRoute: AdministrationRoute.injection),
        ScheduleStatus.today,
      );
      expect(buttonFinder, findsNothing);
    });

    testWidgets('EditBloodTestPage shows biotin fact when biotin is active',
        (tester) async {
      await tester.runAsync(() async {
        await scheduleProvider.add(MedicationSchedule(
          id: 802,
          name: 'Biotin',
          dose: Decimal.parse('0.05'),
          molecule: const Molecule(name: 'biotin', massUnit: 'mg'),
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
          startDate: Date(year: 2026, month: 5, day: 1),
          scheduling:
              DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
        ));
      });
      final testRecord = BloodTest(
        id: 901,
        dateTime: DateTime.utc(2026, 6, 1, 10, 0),
        timeZone: 'Etc/UTC',
      );
      await tester.pumpWidget(wrap(EditBloodTestPage(bloodtest: testRecord)));
      await tester.pump();
      expect(find.text('Biotin and lab tests'), findsOneWidget);
    });
  });

  group('responsive layout: German, dark, 320 & 412 dp, text scale 1.0 & 2.0',
      () {
    testWidgets('new pages render with zero overflow across widths and scales',
        (tester) async {
      LocaleSettings.setLocaleRawSync('de');
      final errors = <FlutterErrorDetails>[];
      final oldOnError = FlutterError.onError;
      FlutterError.onError = (details) => errors.add(details);
      addTearDown(() {
        FlutterError.onError = oldOnError;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final az = Compound(
        name: 'A–Z Komplex Langname',
        rawUnit: 'pieces',
        parts: [
          for (var i = 0; i < 12; i++)
            CompoundPart(
              compound: CompoundCatalogue.euAnnexXiiiOrder[i].compoundKey,
              amount: Decimal.parse('1'),
              rawUnit: 'mg',
              displayUnit: CompoundCatalogue.euAnnexXiiiOrder[i].unit,
            ),
        ],
      );
      await tester.runAsync(() => preferences.saveCompound(az));

      final schedule = MedicationSchedule(
        id: 999,
        name: 'Vitamin D3 Morgens',
        dose: Decimal.parse('0.05'),
        molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await tester.runAsync(() => scheduleProvider.add(schedule));

      final pages = <String, Widget Function()>{
        'CompoundPickerPage': () => const CompoundPickerPage(),
        'CompoundsPage': () => const CompoundsPage(),
        'CompoundFormPage': () => const CompoundFormPage(),
        'MultiNutrientTabletPage': () => MultiNutrientTabletPage(compound: az),
        'NewScheduleMainInfoPage': () => const NewScheduleMainInfoPage(),
        'NewScheduleSchedulingPage': () => NewScheduleSchedulingPage(
              name: 'Vitamin D3',
              dose: Decimal.parse('0.05'),
              molecule: schedule.molecule,
              administrationRoute: AdministrationRoute.oral,
              startDate: Date(year: 2026, month: 6, day: 1),
              dosingBasis: DosingBasis.mass,
            ),
        'EditScheduleMainInfoPage': () =>
            EditScheduleMainInfoPage(schedule: schedule),
        'EditScheduleSchedulingPage': () =>
            EditScheduleSchedulingPage(schedule: schedule),
        'IntakeTile': () => Scaffold(
              body: ListView(
                children: [
                  IntakeTile(IntakeSlot(
                    schedule: schedule,
                    status: ScheduleStatus.today,
                    date: Date.today(),
                    time: const TimeOfDay(hour: 8, minute: 0),
                  )),
                ],
              ),
            ),
      };

      try {
        for (final width in [320.0, 412.0]) {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = Size(width, 800);
          for (final scale in [1.0, 2.0]) {
            for (final entry in pages.entries) {
              errors.clear();
              await tester.pumpWidget(wrap(
                entry.value(),
                themeMode: ThemeMode.dark,
                textScale: scale,
              ));
              await flushDb(tester);
              expect(
                errors,
                isEmpty,
                reason:
                    'Overflow/error on ${entry.key} at ${width}dp scale=$scale: $errors',
              );
            }
          }
        }
      } finally {
        FlutterError.onError = oldOnError;
      }
    });
  });

  group('forms leave alone what nobody changed', () {
    for (final keyboard in [0.0, 300.0]) {
      testWidgets('next goes through every row, keyboard $keyboard',
          (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(412 * 3, 915 * 3);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(wrap(const MultiNutrientTabletPage()));
        await tester.pump();
        await tester.enterText(find.byKey(const ValueKey('tabletName')), 'Box');
        for (var i = 0; i < CompoundCatalogue.euAnnexXiiiOrder.length; i++) {
          await tester.testTextInput.receiveAction(TextInputAction.next);
          await tester.pumpAndSettle();
          final focused = tester
              .widgetList<EditableText>(find.byType(EditableText))
              .where((field) => field.focusNode.hasFocus);
          expect(focused, hasLength(1), reason: 'after row $i');
          tester.testTextInput.enterText('5');
          await tester.pump();
        }
        await tester.tap(find.byKey(const ValueKey('tabletFormSave')));
        await flushDb(tester);
        expect(
          preferences.compoundByKey('box')!.parts,
          hasLength(CompoundCatalogue.euAnnexXiiiOrder.length),
        );
      });
    }

    testWidgets('the form of a reminder keeps the time of the tap',
        (tester) async {
      final plugin = FakeFlutterLocalNotificationsPlugin();
      final origCreate = NotificationService.createPlugin;
      final origSupported = NotificationService.isPlatformSupported;
      NotificationService.createPlugin = () => plugin;
      NotificationService.isPlatformSupported = () => true;
      addTearDown(() {
        NotificationService.createPlugin = origCreate;
        NotificationService.isPlatformSupported = origSupported;
      });
      final tapped = DateTime.now().toUtc().subtract(const Duration(hours: 5));
      final slot = tapped.toLocal();
      const b12 = Molecule(name: 'vitamin b12', massUnit: 'mg');
      const store = SharedPreferencesNoteStore();
      final notes = ReminderNotesState()..hold();
      await tester.runAsync(() async {
        await preferences.setNotificationsEnabled(false);
        await scheduleProvider.add(MedicationSchedule(
          id: 50,
          name: 'B12',
          dose: Decimal.one,
          molecule: b12,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
          scheduling: DailySchedule(
              intakeTimes: [TimeOfDay(hour: slot.hour, minute: slot.minute)]),
        ));
        await supplyProvider.add(MedicationSupplyItem(
          id: 51,
          name: 'Nearly empty',
          totalDose: Decimal.one,
          usedDose: Decimal.parse('0.5'),
          dosePerUnit: Decimal.one,
          molecule: b12,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        ));
        final note = ReminderNote(
          kind: ReminderNoteKind.taken,
          scheduleId: 50,
          scheduledTime: slot,
          scheduledDate: Date.fromDateTime(slot),
          slotTime: TimeOfDay.fromDateTime(slot),
          tappedAtUtc: tapped,
        );
        await store.write(note.storageKey, note.toJson());
      });
      final household = (await tester.runAsync(() => Household.open(
            preferences,
            diaryWith: (_) => PersonalDiary(
              preferences,
              schedules: scheduleProvider,
              states: stateProvider,
              intakes: intakeProvider,
              supplies: supplyProvider,
              bloodTests: bloodTestProvider,
            ),
          )))!;
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: household),
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: scheduleProvider),
          ChangeNotifierProvider.value(value: intakeProvider),
          ChangeNotifierProvider.value(value: supplyProvider),
          ChangeNotifierProvider.value(value: bloodTestProvider),
          ChangeNotifierProvider.value(value: stateProvider),
          ChangeNotifierProvider.value(value: factProvider),
          ChangeNotifierProvider(create: (_) => TodayProvider()),
          ChangeNotifierProvider.value(value: notes),
          ChangeNotifierProvider(
              create: (_) => IntakeTimeProvider(scheduleProvider)),
          ChangeNotifierProvider(create: (_) => MeasurementProvider()),
          ChangeNotifierProvider(create: (_) => MealProvider()),
          ChangeNotifierProvider(
              create: (_) =>
                  LinkedAppProvider(onStored: () async {}, apps: const [])),
          ChangeNotifierProvider(create: (_) => AppThemeProvider(preferences)),
          ChangeNotifierProvider(create: (_) => LocaleProvider(preferences)),
          ChangeNotifierProvider(
              create: (_) => DailyBackup(BackupService(preferences))),
        ],
        child: const MonaApp(),
      ));
      await flushDb(tester);
      expect(find.byType(TakeMedicationPage), findsNothing);
      unawaited(notes.release());
      await flushDb(tester);
      expect(find.byType(TakeMedicationPage), findsOneWidget);
      expect(await tester.runAsync(store.readAll), hasLength(1));
      await tester.tap(find.byKey(const ValueKey('takeIntakeSubmit')));
      await flushDb(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(intakeProvider.takenIntakes.single.takenDateTime, tapped);
      expect(await tester.runAsync(store.readAll), isEmpty);
    });

    for (final (total, used, per) in [
      ('100', '1', '3'),
      ('1', '0.1', '0.03')
    ]) {
      testWidgets('saving an untouched supply keeps $total/$used/$per',
          (tester) async {
        final item = MedicationSupplyItem(
          id: 60,
          name: 'Box',
          totalDose: Decimal.parse(total),
          usedDose: Decimal.parse(used),
          dosePerUnit: Decimal.parse(per),
          molecule: const Molecule(name: 'zinc', massUnit: 'mg'),
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        );
        await tester.runAsync(() => supplyProvider.add(item));
        await tester.pumpWidget(wrap(EditItemPage(item: item)));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('editItemSave')));
        await flushDb(tester);
        final row =
            (await tester.runAsync(() => db.query('supply_items')))!.single;
        expect((row['totalDose'], row['usedDose'], row['dosePerUnit']),
            (total, used, per));
      });
    }

    for (final form in ['schedule', 'editSchedule', 'newItem', 'editItem']) {
      testWidgets('choosing the same compound again keeps the unit: $form',
          (tester) async {
        const zinc = Molecule(name: 'zinc', massUnit: 'mg');
        final schedule = MedicationSchedule(
          id: 70,
          name: 'Zinc',
          dose: Decimal.parse('500'),
          molecule: zinc,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
          scheduling: AsNeededSchedule(),
        );
        final item = MedicationSupplyItem(
          id: 71,
          name: 'Zinc',
          totalDose: Decimal.parse('5000'),
          dosePerUnit: Decimal.parse('500'),
          molecule: zinc,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        );
        await tester.pumpWidget(wrap(switch (form) {
          'schedule' => const NewScheduleMainInfoPage(),
          'editSchedule' => EditScheduleMainInfoPage(schedule: schedule),
          'newItem' => const NewMedicationItemSpecificsPage(name: 'Zinc'),
          _ => EditItemPage(item: item),
        }));
        await tester.pump();
        if (form == 'schedule' || form == 'newItem') {
          await pick(tester, 'zinc', 'Zinc');
        }
        List<String?> suffixes() => [
              for (final field
                  in tester.widgetList<TextField>(find.byType(TextField)))
                field.decoration?.suffixText,
            ];
        await tapVisible(
            tester,
            find.descendant(
                of: find.byType(DoseUnitPicker), matching: find.text('µg')));
        final before = suffixes();
        await pick(tester, 'zinc', 'Zinc');
        expect(suffixes(), before);
      });
    }

    testWidgets('German names count as taken', (tester) async {
      LocaleSettings.setLocaleRawSync('de');
      await tester.pumpWidget(wrap(const CompoundFormPage()));
      await tester.pump();
      await tester.enterText(
          find.byKey(const ValueKey('compoundName')), 'Eisen');
      await tester.pump();
      expect(find.text(t.compoundDuplicate), findsOneWidget);
    });

    testWidgets('saving an untouched dose keeps the row', (tester) async {
      final schedule = MedicationSchedule(
        id: 80,
        name: 'Zinc',
        dose: Decimal.one,
        molecule: const Molecule(name: 'zinc', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling: AsNeededSchedule(),
      );
      final manager =
          MedicationIntakeManager(intakeProvider, supplyProvider, preferences);
      final logged = (await tester.runAsync(() async {
        await scheduleProvider.add(schedule);
        return manager.quickTake(schedule: schedule);
      })) as QuickTakeLogged;
      await tester.pumpWidget(wrap(EditIntakePage(logged.intake)));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('editIntakeSave')));
      await flushDb(tester);
      expect(await tester.runAsync(() => manager.undoQuickTake(logged.intake)),
          isTrue);
    });

    testWidgets('another compound keeps the unit or empties the amount',
        (tester) async {
      await tester.pumpWidget(wrap(const NewScheduleMainInfoPage()));
      await tester.pump();
      TextField amount() => tester.widget<TextField>(find.descendant(
            of: find.byKey(const ValueKey('newScheduleAmount')),
            matching: find.byType(TextField),
            matchRoot: true,
          ));
      Future<void> type(String text) async {
        await tester.enterText(
            find.byKey(const ValueKey('newScheduleAmount')), text);
        await tester.pump();
      }

      await pick(tester, 'zinc', 'Zinc');
      await tapVisible(tester, find.byKey(const ValueKey('doseUnit_ug')));
      await type('500');
      await pick(tester, 'copper', 'Copper');
      expect(amount().controller!.text, '500');
      expect(amount().decoration!.suffixText, 'µg');

      await pick(tester, 'vitamin d3', 'Vitamin D3');
      await tapVisible(tester, find.byKey(const ValueKey('doseUnit_iu')));
      await type('2000');
      await pick(tester, 'zinc', 'Zinc');
      expect(amount().controller!.text, isEmpty);
      expect(amount().decoration!.suffixText, 'mg');
    });

    testWidgets('switching the unit of a supply converts its strength',
        (tester) async {
      await tester.pumpWidget(wrap(EditItemPage(
        item: MedicationSupplyItem(
          id: 61,
          name: 'Box',
          totalDose: Decimal.fromInt(50),
          dosePerUnit: Decimal.parse('0.5'),
          molecule: const Molecule(name: 'zinc', massUnit: 'mg'),
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        ),
      )));
      await tester.pump();
      await tapVisible(tester, find.byKey(const ValueKey('doseUnit_ug')));
      expect(find.widgetWithText(TextField, '500'), findsOneWidget);
      expect(find.widgetWithText(TextField, '0.5'), findsNothing);
    });
  });
}
