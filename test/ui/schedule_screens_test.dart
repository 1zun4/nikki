import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/dose_calendar_page.dart';
import 'package:mona/ui/views/home/home_page.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_main_info.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_scheduling_page.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_main_info_page.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_scheduling_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedules_page.dart';
import 'package:mona/ui/views/home/settings/schedules/titration_step_page.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/intakes/choose_schedule_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/supplies/mix_page.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/forms/form_datetime_field.dart';
import 'package:mona/ui/widgets/injection_type_picker.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';
import 'package:mona/ui/widgets/scheduling_type_picker.dart';
import 'package:mona/ui/widgets/weekday_picker.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';
import '../schedule_table.dart';

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  const peptide = Molecule(name: 'Testide', massUnit: 'mg');
  final now = DateTime(2026, 6, 1, 7);

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider schedules;
  late MedicationIntakeProvider intakes;
  late SupplyItemProvider supplies;
  late ScheduleStateProvider states;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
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
      bloodTests: _,
      measurements: _,
      meals: _
    ) = await db.providers(preferences);
    states = ScheduleStateProvider(db: db);
    await states.fetchStates();
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  MedicationSchedule schedule(
    SchedulingStrategy scheduling, {
    AdministrationRoute route = AdministrationRoute.oral,
    Date? startDate,
  }) =>
      MedicationSchedule(
        id: 1,
        name: 'Testide',
        dose: mg('2'),
        scheduling: scheduling,
        startDate: startDate ?? Date(year: 2026, month: 6, day: 1),
        molecule: peptide,
        administrationRoute: route,
        dosingBasis: DosingBasis.mass,
      );

  TitrationSchedule titration(int steps) => TitrationSchedule(steps: [
        for (var i = 0; i < steps; i++)
          TitrationStep(
            startWeek: i * 4 + 1,
            dose: mg('2.5') * Decimal.fromInt(i + 1),
            draw: '${(i + 1) * 10} units',
            scheduling: BlocksSchedule(blocks: [
              on([1, 4], [at(8)]),
            ]),
          ),
      ]);

  Widget wrap(Widget child, {double textScale = 1}) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: schedules),
          ChangeNotifierProvider.value(value: intakes),
          ChangeNotifierProvider.value(value: supplies),
          ChangeNotifierProvider.value(value: states),
          ChangeNotifierProvider(create: (_) => FactProvider(topics: const [])),
          ChangeNotifierProvider(create: (_) => TodayProvider()),
          ChangeNotifierProvider(create: (_) => IntakeTimeProvider(schedules)),
          ChangeNotifierProvider(
              create: (_) => DailyBackup(BackupService(preferences))),
        ],
        child: MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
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

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key)).first;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(ValueKey(key)), text);
    await tester.pumpAndSettle();
  }

  Future<void> store(
    WidgetTester tester,
    MedicationSchedule schedule, [
    ScheduleState? state,
  ]) =>
      tester.runAsync(() async {
        await schedules.add(schedule);
        if (state != null) await states.setState(state);
      });

  Future<SchedulingStrategy?> stored(WidgetTester tester) async {
    final rows =
        (await tester.runAsync(() => db.query('medication_schedules')))!;
    return rows.isEmpty
        ? null
        : SchedulingStrategyMapper.fromMap(
            jsonDecode(rows.single['scheduling'] as String));
  }

  Widget newPage({
    Date? startDate,
    bool reminderOnly = false,
    AdministrationRoute route = AdministrationRoute.oral,
    DoseUnit? unit,
    InjectionType? injectionType,
    ScheduleColor? color,
  }) =>
      NewScheduleSchedulingPage(
        name: 'Testide',
        dose: reminderOnly ? Decimal.zero : mg('2'),
        molecule: peptide,
        administrationRoute: route,
        startDate: startDate ?? Date(year: 2026, month: 6, day: 1),
        dosingBasis: DosingBasis.mass,
        displayUnit: unit,
        reminderOnly: reminderOnly,
        injectionType: injectionType,
        color: color,
      );

  Future<void> pick(WidgetTester tester, String type) async {
    await tapKey(tester, 'schedulingTypePicker');
    await tapKey(tester, type);
  }

  Future<void> addTime(WidgetTester tester,
      [String key = 'addDoseTile']) async {
    await tapKey(tester, key);
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
  }

  testWidgets('a cycle with breaks and a dose of its own, shown in advance',
      (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(newPage()));
      await pick(tester, 'scheduleTypeCycle');
      await type(tester, 'cycleDaysOn', '5');
      await type(tester, 'cycleDaysOff', '2');
      await addTime(tester);
      expect(find.text('Coming doses'), findsOneWidget);

      await tester.ensureVisible(find.byIcon(peptideIcon));
      await tester.tap(find.byIcon(peptideIcon));
      await tester.pumpAndSettle();
      expect(find.text('Empty means 2 mg'), findsOneWidget);
      await type(tester, 'doseAmount', '0.5');
      await tapKey(tester, 'doseDialogOk');
      expect(find.text('0.5 mg'), findsNWidgets(7));

      await tapKey(tester, 'breaksSwitch');
      expect(find.text('Coming doses'), findsNothing);
      await type(tester, 'weeksOn', '8');
      await type(tester, 'weeksOff', '4');
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
    });

    final washout = await stored(tester) as WashoutSchedule;
    expect((washout.weeksOn, washout.weeksOff), (8, 4));
    final cycle = washout.scheduling as CycleSchedule;
    expect((cycle.daysOn, cycle.daysOff), (5, 2));
    expect(cycle.doses.single.dose, mg('0.5'));
  });

  testWidgets('blocks that clash cannot be saved', (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(newPage()));
      await pick(tester, 'scheduleTypeBlocks');

      Future<void> addBlock(List<String> days) async {
        await tapKey(tester, 'addBlock');
        for (final day in days) {
          await tester.tap(find.text(day));
        }
        await addTime(tester);
        await tapKey(tester, 'blockSave');
      }

      await addBlock(['Mon', 'Thu']);
      await addBlock(['Thu', 'Sun']);
      expect(
          find.text('Two blocks have the same day and time.'), findsOneWidget);
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
      expect(await stored(tester), isNull);

      await tester.tap(find.byIcon(Symbols.delete_outline_rounded).last);
      await tester.pumpAndSettle();
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
    });

    final blocks = await stored(tester) as BlocksSchedule;
    expect(blocks.blocks.single.daysOfWeek, [1, 4]);
  });

  testWidgets('a titration step starts with the days of the one before',
      (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(newPage()));
      await pick(tester, 'scheduleTypeTitration');
      await tapKey(tester, 'addStep');
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      await addTime(tester, 'addNotificationTile');
      await tapKey(tester, 'stepSave');

      await tapKey(tester, 'addStep');
      await type(tester, 'stepWeek', '1');
      await type(tester, 'stepAmount', '4');
      expect(find.text('Another step starts in this week.'), findsOneWidget);
      await type(tester, 'stepWeek', '5');
      await tapKey(tester, 'stepSave');
      expect(find.text('From week 5 • 4 mg'), findsOneWidget);
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
    });

    final steps = (await stored(tester) as TitrationSchedule).steps;
    expect(steps.map((it) => (it.startWeek, it.dose)),
        [(1, mg('2')), (5, mg('4'))]);
    expect(steps.last.scheduling, steps.first.scheduling);
  });

  testWidgets('past doses are offered, not added', (tester) async {
    Future<void> create(String answer) => withClock(Clock.fixed(now), () async {
          await tester.pumpWidget(
              wrap(newPage(startDate: Date(year: 2026, month: 5, day: 29))));
          await addTime(tester, 'addNotificationTile');
          await tapKey(tester, 'newScheduleSave');
          await flushDb(tester);
          expect(find.textContaining('3 doses were due between May 29, 2026'),
              findsOneWidget);
          expect(intakes.takenIntakes, isEmpty);
          await tapKey(tester, answer);
          await flushDb(tester);
          await tester.pumpWidget(const SizedBox());
        });

    await create('noPastDoses');
    expect(intakes.takenIntakes, isEmpty);
    await create('addPastDoses');
    expect(intakes.takenIntakes.map((it) => it.scheduledDate!.day),
        unorderedEquals([29, 30, 31]));
  });

  testWidgets('a reminder only schedule asks for no amount', (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(const NewScheduleMainInfoPage()));
      expect(find.byKey(const ValueKey('newScheduleAmount')), findsOneWidget);
      await tapKey(tester, 'reminderOnlySwitch');
      expect(find.byKey(const ValueKey('newScheduleAmount')), findsNothing);

      await tester.pumpWidget(wrap(newPage(reminderOnly: true)));
      await tapKey(tester, 'schedulingTypePicker');
      expect(find.byKey(const ValueKey('scheduleTypeTitration')), findsNothing);
      await tapKey(tester, 'scheduleTypeCycle');
      await type(tester, 'cycleDaysOn', '1');
      await type(tester, 'cycleDaysOff', '6');
      await addTime(tester);
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
      expect(find.textContaining('mg'), findsNothing);

      final id = schedules.schedules.single.id;
      expect(states.stateOf(id)!.reminderOnly, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(wrap(TakeMedicationPage(
        schedules.schedules.single,
        scheduledDate: Date.today(),
      )));
      await tester.pump();
      expect(find.text('Taken amount'), findsNothing);
      await tapKey(tester, 'takeIntakeSubmit');
      await flushDb(tester);
      await tester.pump(const Duration(seconds: 2));
    });
    expect(intakes.takenIntakes.single.takenDose, Decimal.zero);
  });

  testWidgets('a color is chosen and seen wherever the schedule stands',
      (tester) async {
    final daily = schedule(
        const DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)]));
    await store(tester, daily);
    Finder dotBeside(String name) => find.descendant(
          of: find
              .ancestor(of: find.text(name), matching: find.byType(DottedText))
              .first,
          matching: find.byType(ScheduleDot),
        );

    await withClock(Clock.fixed(now), () async {
      Future<void> choose(String color) async {
        await tester
            .pumpWidget(wrap(EditScheduleMainInfoPage(schedule: daily)));
        await tester.pumpAndSettle();
        await tapKey(tester, 'scheduleColor_$color');
        await tapKey(tester, 'editScheduleSave');
        await flushDb(tester);
        await tester.pumpWidget(const SizedBox());
      }

      await choose('blue');
      expect(states.colorOf(1), ScheduleColor.blue);
      expect(states.regimenOf(daily).changes, isEmpty);
      for (final (page, name) in [
        (const Scaffold(body: HomePage()), 'Testide'),
        (SchedulesPage(), 'Testide'),
        (
          DoseCalendarPage(date: Date(year: 2026, month: 6, day: 1)),
          '8:00 AM • Testide'
        ),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(wrap(page));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(name), 100,
            scrollable: find.byType(Scrollable).first);
        expect(tester.widget<ScheduleDot>(dotBeside(name)).color,
            ScheduleColor.blue);
      }
      await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
      await tester.pumpAndSettle();
      expect(find.text('Blue'), findsOneWidget);

      await choose('none');
      expect(states.stateOf(1), isNull);
      await tester.pumpWidget(wrap(SchedulesPage()));
      await tester.pumpAndSettle();
      expect(find.byType(ScheduleDot), findsNothing);

      await tester.pumpWidget(wrap(NewScheduleMainInfoPage()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'scheduleColor_pink');
      expect(find.text('Color: Pink'), findsOneWidget);
    });
  });

  testWidgets('a new schedule keeps its color', (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(newPage(color: ScheduleColor.pink)));
      await addTime(tester, 'addNotificationTile');
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
    });
    expect(states.colorOf(schedules.schedules.single.id), ScheduleColor.pink);
  });

  testWidgets('pause with a reason, Home is empty, resume brings it back',
      (tester) async {
    await store(
        tester,
        schedule(
            const DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)])));

    await withClock(Clock.fixed(now), () async {
      Future<void> showEdit() async {
        await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
        await tester.pump();
      }

      Future<void> showHome() async {
        await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
        await tester.pump();
      }

      await showHome();
      expect(find.text('Testide'), findsOneWidget);

      await showEdit();
      await tapKey(tester, 'regimen_pause');
      await type(tester, 'changeReason', 'Travel');
      await tapKey(tester, 'confirmChange');
      await flushDb(tester);
      expect(find.text('Paused since Jun 1, 2026'), findsOneWidget);
      expect(find.text('Travel'), findsOneWidget);
      expect(find.byKey(const ValueKey('regimen_pause')), findsNothing);

      await showHome();
      expect(find.text('Testide'), findsNothing);
      expect(find.text('No intakes due'), findsNothing);

      await showEdit();
      await tapKey(tester, 'regimen_resume');
      expect(find.text('Next: Mon, Jun 1, 8:00 AM, 2 mg'), findsOneWidget);
      await tapKey(tester, 'confirmChange');
      await flushDb(tester);
      await showHome();
      expect(find.text('Testide'), findsOneWidget);
    });
  });

  group('realigning has a way back', () {
    Future<void> realign(
      WidgetTester tester, {
      Future<void> Function()? before,
    }) async {
      await store(
        tester,
        schedule(
          CycleSchedule(daysOn: 2, daysOff: 5, doses: [at(8)]),
          startDate: Date(year: 2026, month: 5, day: 4),
        ),
        ScheduleState(
          scheduleId: 1,
          endDate: Date(year: 2026, month: 5, day: 30),
          note: 'Mornings',
        ),
      );
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(
            wrap(const Scaffold(body: SchedulePage(scheduleId: 1))));
        await tapKey(tester, 'regimen_realign');
        await tapKey(tester, 'confirmChange');
        await flushDb(tester);
        expect(find.text('Counts from Jun 1, 2026'), findsOneWidget);
        expect(states.stateOf(1)?.endDate, isNull);
        await tester.runAsync(() async => before?.call());
        await tester.tap(find.text('Undo'));
        await flushDb(tester);
      });
    }

    testWidgets('that leaves no trace', (tester) async {
      await realign(tester);
      final regimen = states.regimenOf(schedules.schedules.single);
      expect(regimen.schedule.startDate, Date(year: 2026, month: 5, day: 4));
      expect(regimen.changes, isEmpty);
      expect(regimen.state.endDate, Date(year: 2026, month: 5, day: 30));
      expect(regimen.state.note, 'Mornings');
    });

    testWidgets('that takes nothing when the day was the same', (tester) async {
      await store(
        tester,
        schedule(CycleSchedule(daysOn: 2, daysOff: 5, doses: [at(8)])),
      );
      final manager = ScheduleManager(schedules, states);
      Regimen regimen() => states.regimenOf(schedules.schedules.single);
      await tester.runAsync(() async {
        await manager.change(regimen(), status: RegimenStatus.paused);
        await manager.change(regimen(), status: RegimenStatus.active);
        final before = regimen();
        await manager.undoRealigning(before, before.schedule.startDate);
      });
      expect([for (final it in regimen().changes) it.status],
          [RegimenStatus.paused, RegimenStatus.active]);
    });

    testWidgets('but not past a later change', (tester) async {
      await realign(tester, before: () {
        final schedule = schedules.schedules.single;
        return ScheduleManager(schedules, states).change(
          states.regimenOf(schedule),
          schedule: schedule.copyWith(dose: mg('7')),
        );
      });
      final regimen = states.regimenOf(schedules.schedules.single);
      expect(regimen.schedule.startDate, Date(year: 2026, month: 6, day: 1));
      expect(regimen.schedule.dose, mg('7'));
      expect(regimen.changes, hasLength(2));
    });
  });

  testWidgets('the list says how regularly doses were taken', (tester) async {
    await store(
      tester,
      schedule(
        const DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)]),
        startDate: Date(year: 2026, month: 5, day: 21),
      ),
    );
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(SchedulesPage()));
      await tester.pumpAndSettle();
      expect(
          find.textContaining('0 % taken in the last 30 days'), findsOneWidget);
      await tester.runAsync(() async {
        for (final day in [21, 22, 23]) {
          await intakes.add(MedicationIntake(
            id: day,
            takenDose: mg('2'),
            takenDateTime: DateTime.utc(2026, 5, day, 6),
            takenTimeZone: 'Europe/Paris',
            scheduledDate: Date(year: 2026, month: 5, day: day),
            scheduledTime: const TimeOfDay(hour: 8, minute: 0),
            scheduleId: 1,
            dosingBasis: schedules.schedules.single.dosingBasis,
            molecule: schedules.schedules.single.molecule,
            administrationRoute: schedules.schedules.single.administrationRoute,
          ));
        }
      });
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
            '${DoseHistory(states.regimenOf(schedules.schedules.single), intakes.takenIntakes).lastDays(30).percent} % taken'),
        findsOneWidget,
      );
      expect(find.textContaining('\n0 % taken'), findsNothing);
    });
  });

  testWidgets('deleting a schedule says that its doses stay', (tester) async {
    await store(
        tester,
        schedule(
            const DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)])));
    await tester.pumpWidget(
        wrap(EditScheduleMainInfoPage(schedule: schedules.schedules.single)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('The doses you have entered stay.'), findsOneWidget);
  });

  testWidgets('all weekdays are chosen and cleared at once', (tester) async {
    final days = <int>[2];
    final told = <(int, bool)>[];
    await tester.pumpWidget(wrap(Scaffold(
      body: StatefulBuilder(
        builder: (_, setState) => WeekdayPicker(
          selectedDays: days,
          onDayToggled: (day, selected) => setState(() {
            told.add((day, selected));
            selected ? days.add(day) : days.remove(day);
          }),
        ),
      ),
    )));
    TextButton button(String key) =>
        tester.widget<TextButton>(find.byKey(ValueKey(key)));

    await tapKey(tester, 'everyWeekday');
    expect(told, [
      for (final day in [1, 3, 4, 5, 6, 7]) (day, true)
    ]);
    expect(button('everyWeekday').onPressed, isNull);
    await tapKey(tester, 'noWeekday');
    expect(days, isEmpty);
    expect(button('noWeekday').onPressed, isNull);
  });

  testWidgets('saving the form after realigning keeps the new day',
      (tester) async {
    await store(
      tester,
      schedule(
        CycleSchedule(daysOn: 2, daysOff: 5, doses: [at(8)]),
        startDate: Date(year: 2026, month: 5, day: 4),
      ),
    );

    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
      await tapKey(tester, 'regimen_realign');
      await tapKey(tester, 'confirmChange');
      await flushDb(tester);
      await tapKey(tester, 'editSchedule');
      await tapKey(tester, 'editScheduleSave');
      await flushDb(tester);
    });

    expect(schedules.schedules.single.startDate,
        Date(year: 2026, month: 6, day: 1));
    expect(
        states.regimenOf(schedules.schedules.single).changes.single.startDate,
        Date(year: 2026, month: 5, day: 4));
  });

  group('the take page', () {
    String amount(WidgetTester tester) => tester
        .widgetList<TextField>(find.byType(TextField))
        .firstWhere((it) => it.decoration?.labelText == 'Taken amount')
        .controller!
        .text;

    Future<void> moveTo(WidgetTester tester, DateTime date) async {
      tester
          .widget<FormDateTimeField>(find.byType(FormDateTimeField))
          .onChanged(date);
      await tester.pump();
    }

    testWidgets('an extra dose takes the amount of its date until one is typed',
        (tester) async {
      await store(tester, schedule(titration(3)));
      await withClock(Clock.fixed(DateTime(2026, 7, 2, 9)), () async {
        await tester
            .pumpWidget(wrap(TakeMedicationPage(schedules.schedules.single)));
        await tester.pump();
        expect(amount(tester), '5');

        await moveTo(tester, DateTime(2026, 6, 4, 9));
        expect(amount(tester), '2.5');

        await tester.enterText(
          find.byWidgetPredicate((it) =>
              it is TextField && it.decoration?.labelText == 'Taken amount'),
          '3',
        );
        await moveTo(tester, DateTime(2026, 7, 2, 9));
        expect(amount(tester), '3');
      });
    });

    testWidgets('a planned dose keeps the amount of its slot', (tester) async {
      await store(tester, schedule(titration(3)));
      await withClock(Clock.fixed(DateTime(2026, 6, 26, 9)), () async {
        await tester.pumpWidget(wrap(TakeMedicationPage(
          schedules.schedules.single,
          scheduledDate: Date(year: 2026, month: 6, day: 25),
          scheduledTime: const TimeOfDay(hour: 8, minute: 0),
        )));
        await tester.pump();
        await moveTo(tester, DateTime(2026, 7, 2, 9));
        expect(amount(tester), '2.5');
      });
    });

    testWidgets('the draw stands there only without a vial', (tester) async {
      final shot = schedule(titration(2), route: AdministrationRoute.injection);
      await store(tester, shot);
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
        await tester.pump();
        expect(find.textContaining('Draw 10 units'), findsOneWidget);
        await tester.pumpWidget(wrap(TakeMedicationPage(shot)));
        await tester.pump();
        expect(find.textContaining('Draw 10 units', findRichText: true),
            findsOneWidget);

        await tester.runAsync(() => supplies.add(MedicationSupplyItem(
              id: 5,
              name: 'Vial',
              totalDose: mg('10'),
              dosePerUnit: mg('5'),
              molecule: peptide,
              administrationRoute: AdministrationRoute.injection,
              dosingBasis: DosingBasis.mass,
            )));
        await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
        await tester.pump();
        expect(find.textContaining('Draw 10 units'), findsNothing);
        expect(find.textContaining('Draw 50\u00A0units (0.5\u00A0mL)'),
            findsOneWidget);
        await tester.pumpWidget(wrap(TakeMedicationPage(shot)));
        await tester.pump();
        expect(find.textContaining('Draw 10 units', findRichText: true),
            findsNothing);
      });
    });
  });

  group('the kind of injection', () {
    const unknown = 'Under the skin or into the muscle?';
    final shot = schedule(const DailySchedule(intakeTimes: []),
        route: AdministrationRoute.injection);

    Future<void> take(WidgetTester tester) async {
      await tester.pumpWidget(wrap(TakeMedicationPage(shot)));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(InjectionTypePicker));
      await tester.pumpAndSettle();
    }

    Future<MedicationIntake> saved(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('takeIntakeSubmit')));
      await tester.pump();
      await flushDb(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      return intakes.intakes.last;
    }

    testWidgets('is asked and can stay open', (tester) async {
      await store(tester, shot);
      await withClock(Clock.fixed(now), () async {
        await take(tester);
        expect(find.text('Intramuscular'), findsNothing);
        expect(find.text('Not chosen'), findsOneWidget);
        expect(find.text(unknown), findsOneWidget);

        expect((await saved(tester)).injectionType, isNull);
      });
    });

    testWidgets('comes from the schedule, then from its last dose',
        (tester) async {
      await store(tester, shot);
      await tester.runAsync(() => intakes.add(aMedicationIntake(
            scheduleId: 1,
            dosingBasis: schedules.schedules.single.dosingBasis,
            administrationRoute: AdministrationRoute.injection,
            injectionType: InjectionType.intravenous,
            takenDateTime: DateTime.utc(2026, 5, 30),
          )));
      await withClock(Clock.fixed(now), () async {
        await take(tester);
        expect(find.text('Intravenous'), findsOneWidget);

        await tester.runAsync(() => states.setState(const ScheduleState(
            scheduleId: 1, injectionType: InjectionType.subcutaneous)));
        await tester.pumpWidget(const SizedBox());
        await take(tester);
        expect(find.text('Subcutaneous'), findsOneWidget);
        expect(find.text(unknown), findsNothing);
        expect((await saved(tester)).injectionType, InjectionType.subcutaneous);
      });
    });

    testWidgets('an open one stays open when its dose is edited',
        (tester) async {
      await store(tester, shot);
      final dose = aMedicationIntake(
        id: 9,
        scheduleId: 1,
        administrationRoute: AdministrationRoute.injection,
        takenDateTime: DateTime.utc(2026, 5, 30),
      );
      await tester.runAsync(() => intakes.add(dose));
      await tester.pumpWidget(wrap(EditIntakePage(dose)));
      await tester.pumpAndSettle();

      expect(find.text('Intramuscular'), findsNothing);
      expect(find.text('Not chosen'), findsOneWidget);
    });

    testWidgets('is chosen, shown, cleared and lost with the route',
        (tester) async {
      await store(tester, shot);
      Future<void> edit(Future<void> Function() change) async {
        await tester.pumpWidget(wrap(EditScheduleMainInfoPage(schedule: shot)));
        await tester.pumpAndSettle();
        await change();
        await tapKey(tester, 'editScheduleSave');
        await flushDb(tester);
        await tester.pumpWidget(const SizedBox());
      }

      Future<void> choose(String before, String after) async {
        await tester.ensureVisible(find.text(before));
        await tester.pumpAndSettle();
        await tester.tap(find.text(before));
        await tester.pumpAndSettle();
        await tester.tap(find.text(after).last);
        await tester.pumpAndSettle();
      }

      await edit(() => choose('Not chosen', 'Under the skin'));
      expect(states.stateOf(1)?.injectionType, InjectionType.subcutaneous);
      expect(states.regimenOf(schedules.schedules.single).changes, isEmpty);

      await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('scheduleInjectionType')),
          matching: find.text('Subcutaneous'),
        ),
        findsOneWidget,
      );

      await edit(() => choose('Subcutaneous', 'Not chosen'));
      expect(states.stateOf(1), isNull);

      await edit(() => choose('Not chosen', 'Into the muscle'));
      expect(states.stateOf(1)?.injectionType, InjectionType.intramuscular);
      await edit(() => choose('Injection', 'Sublingual'));
      expect(states.stateOf(1), isNull);
    });

    testWidgets('of a new schedule reaches the doses of the past',
        (tester) async {
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(wrap(newPage(
          startDate: Date(year: 2026, month: 5, day: 30),
          route: AdministrationRoute.injection,
          injectionType: InjectionType.subcutaneous,
        )));
        await addTime(tester, 'addNotificationTile');
        await tapKey(tester, 'newScheduleSave');
        await flushDb(tester);
        await tester.tap(find.byKey(const ValueKey('addPastDoses')));
        await flushDb(tester);

        expect(states.stateOf(schedules.schedules.single.id)?.injectionType,
            InjectionType.subcutaneous);
        expect(intakes.intakes.map((it) => it.injectionType),
            [InjectionType.subcutaneous, InjectionType.subcutaneous]);
      });
    });
  });

  testWidgets('a missed dose names its day across the days off',
      (tester) async {
    await store(
      tester,
      schedule(
          BlocksSchedule(blocks: [
            on([5], [at(8)]),
          ]),
          startDate: Date(year: 2026, month: 5, day: 29)),
    );
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pump();
    });
    expect(find.text('8:00 AM - 3 days ago'), findsOneWidget);
    expect(find.text('June 5 - in 4 days'), findsOneWidget);
  });

  group('changes and steps', () {
    Date june(int day) => Date(year: 2026, month: 6, day: day);

    testWidgets('a new titration step does not carry the own amounts along',
        (tester) async {
      final titrated = schedule(TitrationSchedule(steps: [
        TitrationStep(
          startWeek: 1,
          dose: mg('2.5'),
          scheduling: BlocksSchedule(blocks: [
            on([1], [at(8, 0, '2')]),
          ]),
        ),
      ]));
      await store(tester, titrated);
      await withClock(Clock.fixed(now), () async {
        await tester
            .pumpWidget(wrap(EditScheduleSchedulingPage(schedule: titrated)));
        await tapKey(tester, 'addStep');
        await type(tester, 'stepWeek', '2');
        await type(tester, 'stepAmount', '5');
        await tapKey(tester, 'stepSave');
        expect(find.text('From week 2 • 5 mg'), findsOneWidget);
        await tapKey(tester, 'editSchedulingSave');
        await flushDb(tester);
      });
      final doses = [
        for (final day in [1, 8])
          schedules.schedules.single.scheduling
              .dosesOn(june(day), startDate: june(1), dose: mg('1'))
              .single
              .dose,
      ];
      expect(doses, [mg('2'), mg('5')]);
    });

    testWidgets('resume goes on although the end date has passed',
        (tester) async {
      await store(
        tester,
        schedule(
          CycleSchedule(daysOn: 1, daysOff: 0, doses: [at(8)]),
          startDate: Date(year: 2026, month: 5, day: 1),
        ),
        ScheduleState(
            scheduleId: 1, endDate: Date(year: 2026, month: 5, day: 20)),
      );
      await withClock(Clock.fixed(now), () async {
        final manager = ScheduleManager(schedules, states);
        await tester.runAsync(() => manager.change(
            states.regimenOf(schedules.schedules.single),
            status: RegimenStatus.paused));
        await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
        await tapKey(tester, 'regimen_resume');
        await tapKey(tester, 'confirmChange');
        await flushDb(tester);
        final regimen = states.regimenOf(schedules.schedules.single);
        expect(regimen.status, RegimenStatus.active);
        expect(regimen.nextDateFrom(june(1)), june(1));
      });
    });

    testWidgets('a new amount can get a reason and symptoms', (tester) async {
      await store(
        tester,
        schedule(
          CycleSchedule(daysOn: 1, daysOff: 0, doses: [at(8)]),
          startDate: Date(year: 2026, month: 5, day: 1),
        ),
      );
      await withClock(Clock.fixed(now), () async {
        final before = schedules.schedules.single;
        await tester.runAsync(() => ScheduleManager(schedules, states).change(
            states.regimenOf(before),
            schedule: before.copyWith(dose: mg('4'))));
        await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
        await tester.pumpAndSettle();
        final line = find.text('Jun 1, 2026: Schedule changed');
        await tester.ensureVisible(line);
        await tester.pumpAndSettle();
        await tester.tap(line);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('changeReason')), findsOneWidget);
        expect(find.byKey(const ValueKey('changeSymptoms')), findsOneWidget);
      });
    });

    testWidgets('realign past the end date can be saved', (tester) async {
      await store(
        tester,
        schedule(
          CycleSchedule(daysOn: 1, daysOff: 0, doses: [at(8)]),
          startDate: Date(year: 2026, month: 5, day: 1),
        ),
        ScheduleState(
            scheduleId: 1, endDate: Date(year: 2026, month: 5, day: 20)),
      );
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
        await tapKey(tester, 'regimen_realign');
        await tapKey(tester, 'confirmChange');
        await flushDb(tester);
        final regimen = states.regimenOf(schedules.schedules.single);
        expect(regimen.nextDateFrom(june(1)), june(1));
      });
    });

    testWidgets('the typed draw reaches the first step', (tester) async {
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(wrap(NewScheduleSchedulingPage(
          name: 'Testide',
          dose: mg('2'),
          molecule: peptide,
          administrationRoute: AdministrationRoute.injection,
          startDate: june(1),
          dosingBasis: DosingBasis.mass,
          draw: '50 units',
        )));
        await pick(tester, 'scheduleTypeTitration');
        await tapKey(tester, 'addStep');
        expect(find.text('50 units'), findsOneWidget);
        await addTime(tester, 'addNotificationTile');
        await tapKey(tester, 'stepSave');
        await tapKey(tester, 'newScheduleSave');
        await flushDb(tester);
      });
      final steps = (await stored(tester) as TitrationSchedule).steps;
      expect(steps.single.draw, '50 units');
    });

    testWidgets('reminder only shows no amounts in a titration',
        (tester) async {
      final titrated = schedule(titration(2));
      await store(tester, titrated,
          const ScheduleState(scheduleId: 1, reminderOnly: true));
      await withClock(Clock.fixed(now), () async {
        await tester
            .pumpWidget(wrap(EditScheduleSchedulingPage(schedule: titrated)));
        await tester.pumpAndSettle();
        expect(find.textContaining(' mg'), findsNothing);
      });
    });

    testWidgets('every bin button has a name', (tester) async {
      final titrated = schedule(titration(2));
      await store(tester, titrated);
      await withClock(Clock.fixed(now), () async {
        await tester
            .pumpWidget(wrap(EditScheduleSchedulingPage(schedule: titrated)));
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<IconButton>(find.widgetWithIcon(
                  IconButton, Symbols.delete_outline_rounded))
              .map((it) => it.tooltip),
          everyElement(isNotNull),
        );
      });
    });

    testWidgets('two quick taps save one schedule', (tester) async {
      await withClock(Clock(() => DateTime.now()), () async {
        await tester.pumpWidget(wrap(Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) =>
                    newPage(startDate: Date(year: 2099, month: 1, day: 1)))),
            child: const Text('open'),
          ),
        )));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await addTime(tester, 'addNotificationTile');
        final save = find.byKey(const ValueKey('newScheduleSave'));
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 2)));
        await tester.tap(save, warnIfMissed: false);
        await flushDb(tester);
        await tester.pumpAndSettle();
      });
      final rows =
          (await tester.runAsync(() => db.query('medication_schedules')))!;
      expect(rows, hasLength(1));
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('own amounts do not change their unit silently',
        (tester) async {
      final blocks = schedule(BlocksSchedule(blocks: [
        on([1], [at(8, 0, '0.5')]),
      ]));
      await store(tester, blocks);
      await withClock(Clock.fixed(now), () async {
        await tester
            .pumpWidget(wrap(EditScheduleMainInfoPage(schedule: blocks)));
        await tester.pumpAndSettle();
        tester
            .widget<CompoundPickerField>(find.byType(CompoundPickerField))
            .onChanged(const Molecule(name: 'Unitide', massUnit: 'IU'));
        await tester.pumpAndSettle();
        await tapKey(tester, 'editScheduleSave');
        await flushDb(tester);
      });
      final saved = schedules.schedules.single;
      final own = saved.scheduling
          .dosesOn(june(1), startDate: june(1), dose: saved.dose)
          .single
          .dose;
      expect('$own ${saved.molecule.massUnit}', isNot('0.5 IU'));
    });
  });

  final everyType = <String, SchedulingStrategy>{
    'daily': const DailySchedule(
      intakeTimes: [TimeOfDay(hour: 8, minute: 0)],
      notify: false,
    ),
    'every three days': const IntervalDaysSchedule(
      intervalDays: 3,
      notificationTimes: [TimeOfDay(hour: 9, minute: 30)],
    ),
    'three days after the last dose': const DynamicIntervalSchedule(
      intervalDays: 3,
      notificationTimes: [TimeOfDay(hour: 9, minute: 30)],
    ),
    'weekly': const WeeklySchedule(
      daysOfWeek: [1, 4],
      notificationTimes: [TimeOfDay(hour: 9, minute: 30)],
    ),
    'monthly': const MonthlySchedule(
      dayOfMonth: 21,
      intervalMonths: 2,
      notificationTimes: [TimeOfDay(hour: 9, minute: 30)],
    ),
    'cycle': CycleSchedule(
      daysOn: 5,
      daysOff: 2,
      doses: [at(8, 0, '0.5'), at(20)],
      notify: false,
    ),
    'blocks': BlocksSchedule(blocks: [
      on([1, 4], [at(8)]),
      on([6], [at(8, 0, '3'), at(20)]),
    ]),
    'titration': titration(3),
    'washout': WashoutSchedule(
      weeksOn: 8,
      weeksOff: 4,
      scheduling: titration(2),
    ),
    'as needed': const AsNeededSchedule(),
  };

  for (final MapEntry(key: name, value: scheduling) in everyType.entries) {
    testWidgets('both forms save $name as it was', (tester) async {
      final before = schedule(scheduling, route: AdministrationRoute.injection);
      await store(
        tester,
        before,
        ScheduleState(
          scheduleId: 1,
          mealTiming: MealTiming.withMeal,
          endDate: Date(year: 2027, month: 12, day: 31),
          draw: '12.5 units',
        ),
      );
      Future<List<List<Map<String, Object?>>>> rows() async =>
          (await tester.runAsync(() async => [
                for (final table in [
                  'medication_schedules',
                  'nikki_schedule_states',
                  'nikki_schedule_changes',
                ])
                  await db.query(table),
              ]))!;

      final stored = await rows();
      expect(stored.map((it) => it.length), [1, 1, 0]);
      await withClock(Clock.fixed(now), () async {
        for (final (page, save) in [
          (EditScheduleMainInfoPage(schedule: before), 'editScheduleSave'),
          (EditScheduleSchedulingPage(schedule: before), 'editSchedulingSave'),
        ]) {
          await tester.pumpWidget(wrap(page));
          await tester.pumpAndSettle();
          if (page is EditScheduleSchedulingPage) {
            final picker = tester.widget<SchedulingTypePicker>(
                find.byType(SchedulingTypePicker));
            picker.onChanged(picker.value);
            await tester.pumpAndSettle();
          }
          await tapKey(tester, save);
          await flushDb(tester);
          await tester.pumpWidget(const SizedBox());
          expect(await rows(), stored, reason: save);
        }
      });
    });
  }

  testWidgets('a schedule brought back is paused', (tester) async {
    await store(tester, schedule(everyType['daily']!));
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
      await tester.pumpAndSettle();
      for (final (action, status) in [
        ('end', RegimenStatus.ended),
        ('bringBack', RegimenStatus.paused),
        ('resume', RegimenStatus.active),
      ]) {
        await tapKey(tester, 'regimen_$action');
        await tapKey(tester, 'confirmChange');
        await flushDb(tester);
        expect(states.regimenOf(schedules.schedules.single).status, status);
      }
    });
  });

  testWidgets('no notifications reaches every step', (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(newPage()));
      await pick(tester, 'scheduleTypeTitration');
      await tapKey(tester, 'addStep');
      await addTime(tester, 'addNotificationTile');
      await tapKey(tester, 'stepSave');
      final notify = find.text('Enable notifications');
      await tester.ensureVisible(notify);
      await tester.pumpAndSettle();
      await tester.tap(notify);
      await tester.pumpAndSettle();
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
    });
    final step = (await stored(tester) as TitrationSchedule).steps.single;
    expect((step.scheduling as DailySchedule).notify, isFalse);
  });

  testWidgets('an edited block stays one block', (tester) async {
    final blocks = schedule(everyType['blocks']!);
    await store(tester, blocks);
    await withClock(Clock.fixed(now), () async {
      await tester
          .pumpWidget(wrap(EditScheduleSchedulingPage(schedule: blocks)));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Symbols.date_range_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fri'));
      await tapKey(tester, 'blockSave');
      await tapKey(tester, 'editSchedulingSave');
      await flushDb(tester);
    });
    expect(
      (await stored(tester) as BlocksSchedule)
          .blocks
          .map((it) => it.daysOfWeek),
      [
        [1, 4, 5],
        [6],
      ],
    );
  });

  testWidgets('an own amount is typed in the unit of the form', (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(newPage(unit: DoseUnit.ug)));
      await pick(tester, 'scheduleTypeCycle');
      await type(tester, 'cycleDaysOn', '5');
      await type(tester, 'cycleDaysOff', '2');
      await addTime(tester);
      await tester.ensureVisible(find.byIcon(peptideIcon));
      await tester.tap(find.byIcon(peptideIcon));
      await tester.pumpAndSettle();
      await type(tester, 'doseAmount', '500');
      await tapKey(tester, 'doseDialogOk');
      expect(find.textContaining('500 µg'), findsWidgets);
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
    });
    expect(
        (await stored(tester) as CycleSchedule).doses.single.dose, mg('0.5'));
  });

  testWidgets('counts out of range cannot be saved', (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(newPage()));
      await pick(tester, 'scheduleTypeCycle');
      await addTime(tester);
      await tapKey(tester, 'breaksSwitch');
      const valid = {
        'cycleDaysOn': '365',
        'cycleDaysOff': '365',
        'weeksOn': '520',
        'weeksOff': '520',
      };
      for (final MapEntry(:key, :value) in valid.entries) {
        await type(tester, key, value);
      }
      expect(find.text('Coming doses'), findsOneWidget);
      for (final MapEntry(:key, :value) in valid.entries) {
        for (final wrong in ['', '0', '${int.parse(value) + 1}']) {
          await type(tester, key, wrong);
          await tapKey(tester, 'newScheduleSave');
          await flushDb(tester);
          expect(await stored(tester), isNull, reason: '$key "$wrong"');
        }
        await type(tester, key, value);
      }
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
    });
    expect(await stored(tester), isA<WashoutSchedule>());
  });

  testWidgets('a step needs a week in range and an amount', (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(newPage()));
      await pick(tester, 'scheduleTypeTitration');
      await tapKey(tester, 'addStep');
      await addTime(tester, 'addNotificationTile');
      for (final (week, amount) in [
        ('', '2'),
        ('0', '2'),
        ('521', '2'),
        ('1', ''),
        ('1', '0'),
      ]) {
        await type(tester, 'stepWeek', week);
        await type(tester, 'stepAmount', amount);
        await tapKey(tester, 'stepSave');
        expect(find.byKey(const ValueKey('stepSave')), findsOneWidget,
            reason: '"$week" "$amount"');
      }
      await type(tester, 'stepWeek', '520');
      await type(tester, 'stepAmount', '2');
      await tapKey(tester, 'stepSave');
      expect(find.text('From week 520 • 2 mg'), findsOneWidget);
      expect(find.text('The first step starts in week 1.'), findsOneWidget);
      await tapKey(tester, 'newScheduleSave');
      await flushDb(tester);
    });
    expect(await stored(tester), isNull);
  });

  for (final (name, scheduling) in [
    (
      'daily times',
      const DailySchedule(intakeTimes: [
        TimeOfDay(hour: 8, minute: 0),
        TimeOfDay(hour: 20, minute: 0),
      ]) as SchedulingStrategy,
    ),
    (
      'the times of a cycle',
      CycleSchedule(daysOn: 5, daysOff: 2, doses: [at(8), at(20)]),
    ),
  ]) {
    testWidgets('$name say when a time is already there', (tester) async {
      final twice = schedule(scheduling);
      await store(tester, twice,
          const ScheduleState(scheduleId: 1, reminderOnly: true));
      await withClock(Clock.fixed(now), () async {
        await tester
            .pumpWidget(wrap(EditScheduleSchedulingPage(schedule: twice)));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('8:00 PM').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('8:00 PM').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('AM'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('This time is already in the list.'), findsOneWidget);
      });
    });
  }

  group('a schedule and its supplies', () {
    final injected = schedule(
      const WeeklySchedule(
        daysOfWeek: [1],
        notificationTimes: [TimeOfDay(hour: 9, minute: 0)],
      ),
      route: AdministrationRoute.injection,
      startDate: Date(year: 2026, month: 5, day: 4),
    );

    Vial vial(String name, VialStage stage, {Molecule? molecule}) => Vial(
          id: 0,
          stage: stage,
          name: name,
          molecule: molecule ?? peptide,
          administrationRoute: AdministrationRoute.injection,
          amount: mg('10'),
          startStrength: stage == VialStage.powder ? null : Rational.fromInt(5),
        );

    Future<void> fill(WidgetTester tester) => tester.runAsync(() async {
          for (final it in [
            vial('Ready', VialStage.inUse),
            vial('Spare', VialStage.reserve),
            vial('Dry', VialStage.powder),
            vial('Thrown away', VialStage.powder),
            vial('Other', VialStage.powder,
                molecule: const Molecule(name: 'Otheride', massUnit: 'mg')),
          ]) {
            await supplies.changeVials((store) => store.addVials(it));
          }
          final thrown =
              supplies.stock.singleWhere((it) => it.name == 'Thrown away');
          await supplies.changeVials((store) async {
            await store.setStage(thrown, VialStage.discarded);
            return null;
          });
          await intakes.add(MedicationIntake(
            id: 41,
            takenDateTime: DateTime(2026, 5, 4, 9).toUtc(),
            takenTimeZone: 'Europe/Paris',
            takenDose: mg('2'),
            dosingBasis: DosingBasis.mass,
            scheduleId: 1,
            molecule: peptide,
            administrationRoute: AdministrationRoute.injection,
          ));
        });

    testWidgets('lead to each other', (tester) async {
      await store(tester, injected);
      await fill(tester);
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
        await tester.pumpAndSettle();
        expect(find.text('Began on May 4, 2026'), findsOneWidget);
        expect(find.text('4 weeks • 1 dose'), findsOneWidget);
        for (final name in ['Ready', 'Spare', 'Dry']) {
          expect(find.text(name), findsOneWidget);
        }
        for (final name in ['Thrown away', 'Other']) {
          expect(find.text(name), findsNothing);
        }
        expect(find.textContaining('5 doses left'), findsNWidgets(3));

        final ready =
            supplies.medicationItems.singleWhere((it) => it.name == 'Ready').id;
        await tapKey(tester, 'scheduleSupply_$ready');
        expect(find.byType(VialPage), findsOneWidget);
        expect(find.text('Used for'), findsOneWidget);
        await tapKey(tester, 'usedBy_1');
        expect(find.byType(VialPage), findsNothing);
        expect(find.byType(SchedulePage), findsOneWidget);

        await tapKey(tester,
            'scheduleSupply_${supplies.powders.singleWhere((it) => it.name == 'Dry').id}');
        expect(find.byType(MixPage), findsOneWidget);
        expect(find.byKey(const ValueKey('usedBy_1')), findsOneWidget);
      });
    });

    testWidgets('a new one begins with what the schedule knows',
        (tester) async {
      await store(tester, injected);
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
        await tester.pumpAndSettle();
        await tapKey(tester, 'scheduleAddSupply');
        String name() => tester
            .widget<TextField>(find.byKey(const ValueKey('newItemName')))
            .controller!
            .text;
        expect(name(), 'Testide');
        for (final tile in [
          'newItemNasalSpray',
          'newItemTablets',
          'newItemMixingLiquid',
        ]) {
          expect(find.byKey(ValueKey(tile)), findsNothing);
        }
        await tapKey(tester, 'newItemTypeConsumable');
        expect(name(), isEmpty);
        await tapKey(tester, 'newItemTypeMedication');
        expect(name(), 'Testide');
        await tapKey(tester, 'newItemVial');
        await type(tester, 'vialAmount', '10');
        await type(tester, 'vialVolume', '2');
        await tapKey(tester, 'newVialAdd');
        await flushDb(tester);
      });
      final item = supplies.medicationItems.single;
      expect([item.molecule, item.administrationRoute],
          [peptide, AdministrationRoute.injection]);
      expect(supplies.stock.single.owner, isNull);
      expect(find.byType(SchedulePage), findsOneWidget);
    });

    testWidgets('are not asked for when it only reminds or is over',
        (tester) async {
      await store(tester, injected,
          const ScheduleState(scheduleId: 1, reminderOnly: true));
      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('scheduleAddSupply')), findsNothing);
        await fill(tester);
        final part = supplies.stock.firstWhere((it) => it.name == 'Ready');
        expect(states.regimenOf(injected).uses(part), isFalse);
        await tester.runAsync(
            () => states.setState(const ScheduleState(scheduleId: 1)));
        expect(states.regimenOf(injected).uses(part), isTrue);
        await tester.runAsync(() => states.setState(ScheduleState(
              scheduleId: 1,
              endDate: Date(year: 2026, month: 5, day: 20),
            )));
        expect(states.regimenOf(injected).uses(part), isFalse);
        await tester.pumpWidget(
            wrap(const SchedulePage(key: ValueKey('again'), scheduleId: 1)));
        await tester.pumpAndSettle();
        expect(find.text('2 weeks • 2 days • 1 dose'), findsOneWidget);
      });
    });
  });

  testWidgets('a deleted schedule leaves no blank page behind', (tester) async {
    await store(tester, schedule(everyType['daily']!));
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(wrap(SchedulesPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Testide'));
      await tester.pumpAndSettle();
      await tapKey(tester, 'editSchedule');
      await tapKey(tester, 'editScheduleDelete');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      await flushDb(tester);
      await tester.pumpAndSettle();
      expect(schedules.schedules, isEmpty);
      expect(find.text('Add a schedule to get started.'), findsOneWidget);
    });
  });

  testWidgets('every form fits a small phone, German, with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    LocaleSettings.setLocaleRawSync('de');
    final long = schedule(
      WashoutSchedule(weeksOn: 12, weeksOff: 4, scheduling: titration(14)),
      route: AdministrationRoute.injection,
    );
    await store(
      tester,
      long,
      ScheduleState(
        scheduleId: 1,
        mealTiming: MealTiming.withMeal,
        endDate: Date(year: 2027, month: 12, day: 31),
        draw: '12,5 Einheiten',
      ),
    );
    await tester.runAsync(() async {
      for (final status in [RegimenStatus.paused, RegimenStatus.active]) {
        await db.insert(
          'nikki_schedule_changes',
          ScheduleChange(
            before: long,
            dateTime: DateTime(2026, 6, 11 - status.index),
            status: status,
            reason: 'Eine lange Reise durch mehrere Zeitzonen',
            symptoms: 'Übelkeit am Morgen',
          ).toMap(),
        );
      }
      await states.fetchStates();
    });

    await withClock(Clock.fixed(DateTime(2026, 6, 25, 7)), () async {
      for (final page in <Widget Function()>[
        SchedulesPage.new,
        ChooseSchedulePage.new,
        NewScheduleMainInfoPage.new,
        () => EditScheduleMainInfoPage(schedule: long),
        () => const SchedulePage(scheduleId: 1),
        () => EditScheduleSchedulingPage(schedule: long),
        () => TitrationStepPage(
              step: titration(2).steps.last,
              takenWeeks: const {1},
              schedule: long,
              unit: null,
            ),
        () => TakeMedicationPage(long),
        () => const Scaffold(body: HomePage()),
      ]) {
        for (final textScale in [
          1.0,
          page() is TakeMedicationPage ? 1.3 : 2.0
        ]) {
          await tester.pumpWidget(wrap(page(), textScale: textScale));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '${page()}');
          await tester.pumpWidget(const SizedBox());
        }
      }

      await tester
          .pumpWidget(wrap(const SchedulePage(scheduleId: 1), textScale: 2));
      await tester.pumpAndSettle();
      for (final action in ['pause', 'end', 'realign']) {
        await tapKey(tester, 'regimen_$action');
        expect(tester.takeException(), isNull, reason: action);
        await tester.tap(find.text('Abbrechen'));
        await tester.pumpAndSettle();
      }
    });
  });
}

final IconData peptideIcon = AdministrationRoute.oral.icon;
