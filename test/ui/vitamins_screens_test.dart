import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:m3e_core/m3e_core.dart';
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
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/repository.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_form_page.dart';
import 'package:mona/ui/views/home/settings/compounds/compounds_page.dart';
import 'package:mona/ui/views/home/settings/compounds/multi_nutrient_tablet_page.dart';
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
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
  }

  group('typing 500 µg saves 0.5 mg in DB across every form', () {
    testWidgets(
        'TakeMedicationPage, EditIntakePage, EditScheduleMainInfoPage, NewMedicationItemSpecificsPage and EditItemPage save 0.5 mg for 500 µg',
        (tester) async {
      const b12 = Molecule(name: 'vitamin b12', massUnit: 'mg');
      await tester.runAsync(
        () => preferences.setCompoundDisplayUnit(b12, DoseUnit.ug),
      );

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
      await tester.runAsync(() => scheduleProvider.add(schedule));

      await tester.pumpWidget(wrap(TakeMedicationPage(schedule)));
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, '500');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('takeIntakeSubmit')));
      await flushDb(tester);
      await tester.pump(const Duration(seconds: 1));

      final intakeRows = await tester.runAsync(
        () => db.query('medication_intakes', where: 'scheduleId = 1001'),
      );
      expect(intakeRows, hasLength(1));
      expect(Decimal.parse(intakeRows!.single['takenDose'] as String),
          Decimal.parse('0.5'));

      final savedIntake = MedicationIntakeMapper.fromMap(
        Map<String, dynamic>.from(intakeRows.single),
      );
      await tester.pumpWidget(wrap(EditIntakePage(savedIntake)));
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, '750');
      await tester.pump();
      await tester.tap(find.byType(M3EButton).last);
      await flushDb(tester);

      final editedIntakeRows = await tester.runAsync(
        () => db.query(
          'medication_intakes',
          where: 'id = ?',
          whereArgs: [savedIntake.id],
        ),
      );
      expect(Decimal.parse(editedIntakeRows!.single['takenDose'] as String),
          Decimal.parse('0.75'));

      await tester.pumpWidget(wrap(EditScheduleMainInfoPage(schedule: schedule)));
      await tester.pump();
      final editSchedFields = find.byType(TextField);
      await tester.enterText(editSchedFields.at(1), '500');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('doseUnit_mg')).first);
      await tester.pump();
      expect(find.text('0.5'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('doseUnit_ug')).first);
      await tester.pump();
      expect(find.text('500'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('editScheduleSave')));
      await flushDb(tester);

      final schedRows = await tester.runAsync(
        () => db.query('medication_schedules', where: 'id = 1001'),
      );
      expect(Decimal.parse(schedRows!.single['dose'] as String),
          Decimal.parse('0.5'));

      await tester.pumpWidget(
        wrap(const NewMedicationItemSpecificsPage(name: 'B12 Box')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('moleculeField')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('compoundSearch')),
        'Vitamin B12',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vitamin B12').first);
      await tester.pumpAndSettle();
      await tester
          .tap(find.byType(DropdownButtonFormField<AdministrationRoute>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oral').last);
      await tester.pumpAndSettle();
      final newItemFields = find.byType(TextField);
      await tester.enterText(newItemFields.at(0), '10');
      await tester.enterText(newItemFields.at(1), '500');
      await tester.pump();
      await tester.tap(find.byType(M3EButton).last);
      await flushDb(tester);

      final itemRows = await tester.runAsync(() => db.query('supply_items'));
      expect(itemRows, hasLength(1));
      expect(Decimal.parse(itemRows!.single['dosePerUnit'] as String),
          Decimal.parse('0.5'));

      final savedItem = SupplyItemMapper.fromMap(
        Map<String, dynamic>.from(itemRows.single),
      ) as MedicationSupplyItem;
      await tester.pumpWidget(wrap(EditItemPage(item: savedItem)));
      await tester.pump();
      final editItemFields = find.byType(TextField);
      await tester.enterText(editItemFields.at(2), '600');
      await tester.pump();
      await tester.tap(find.byType(M3EButton).last);
      await flushDb(tester);

      final editedItemRows = await tester.runAsync(
        () => db.query('supply_items',
            where: 'id = ?', whereArgs: [savedItem.id]),
      );
      expect(Decimal.parse(editedItemRows!.single['dosePerUnit'] as String),
          Decimal.parse('0.6'));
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
      await tester.tap(find.byKey(const ValueKey('doseUnit_ug')).first);
      await tester.pump();

      expect(find.text('50'), findsOneWidget);
      expect(preferences.compoundFor(d3)!.displayUnit, DoseUnit.iu);
    });
  });

  group('DoseUnitPicker, CompoundPickerPage and Compounds UI', () {
    testWidgets('DoseUnitPicker shows IU only for vitamin D with >=48 dp targets',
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
      expect(find.text('Vitamin D3 units'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('doseUnitPicker'))).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(find.byKey(const ValueKey('doseUnit_ug')).first);
      await tester.pump();
      expect(find.text('Vitamin D3 units'), findsNothing);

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
      await tester.enterText(
          find.byKey(const ValueKey('euRow_vitamin a')), '800');
      await tester.enterText(
          find.byKey(const ValueKey('euRow_vitamin d3')), '20');
      await tester.pump();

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
      await flushDb(tester);
      await tester.pump();

      expect(intakeProvider.takenIntakes, hasLength(1));
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await flushDb(tester);
      expect(intakeProvider.takenIntakes, isEmpty);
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
}
