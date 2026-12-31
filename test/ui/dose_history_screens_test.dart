import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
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
import 'package:mona/ui/extensions/dose_state_look.dart';
import 'package:mona/ui/views/home/dose_calendar_page.dart';
import 'package:mona/ui/views/home/home_page.dart';
import 'package:mona/ui/views/home/overdue_doses_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/widgets/adherence_card.dart';
import 'package:mona/ui/widgets/dose_tile.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../schedule_table.dart';

const _eight = TimeOfDay(hour: 8, minute: 0);
const _vitamin = Molecule(name: 'vitamin c', massUnit: 'mg');

Date _june(int day) => Date(year: 2026, month: 6, day: day);

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 6, 3, 12);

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

  MedicationSchedule schedule({
    int id = 1,
    String name = 'Morning C',
    SchedulingStrategy scheduling = const DailySchedule(intakeTimes: [_eight]),
    Date? startDate,
  }) =>
      MedicationSchedule(
        id: id,
        name: name,
        dose: mg('100'),
        scheduling: scheduling,
        startDate: startDate ?? _june(1),
        molecule: _vitamin,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      );

  Widget wrap(
    Widget child, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) =>
      MultiProvider(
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
          theme: ThemeData(brightness: brightness),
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
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(ValueKey(key)), text);
    await tester.pumpAndSettle();
  }

  void at412(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  MedicationIntake intake({
    required int id,
    required int scheduleId,
    required Date? date,
    Date? takenOn,
  }) =>
      MedicationIntake(
        id: id,
        scheduleId: scheduleId,
        scheduledDate: date,
        scheduledTime: date == null ? null : _eight,
        takenDateTime:
            (takenOn ?? date ?? _june(3)).toDateTimeAt(_eight).toUtc(),
        takenTimeZone: 'Europe/Paris',
        takenDose: mg('100'),
        molecule: _vitamin,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      );

  Future<void> atNoon(Future<void> Function() body) =>
      withClock(Clock.fixed(now), body);

  Future<void> store(WidgetTester tester, List<MedicationSchedule> all) =>
      tester.runAsync(() async {
        for (final schedule in all) {
          await schedules.add(schedule);
        }
      });

  List<String> happened([int id = 1]) {
    final schedule = schedules.getScheduleById(id)!;
    return [
      for (final it in DoseHistory(
        states.regimenOf(schedule),
        intakes.getTakenIntakesDescForSchedule(id),
      ).between(_june(1), _june(3)))
        '${it.date.day} ${it.isExtra ? 'extra ' : ''}${it.state.name}'
            '${it.skipped?.reason == null ? '' : ': ${it.skipped!.reason}'}',
    ];
  }

  testWidgets('skip on Home with a reason, undo it, take it', (tester) async {
    await atNoon(() async {
      await store(tester, [schedule(startDate: _june(3))]);
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await flushDb(tester);

      await tapKey(tester, 'skip_1_8_0');
      await type(tester, 'skipReason', 'Upset stomach');
      await tapKey(tester, 'confirmSkip');
      await flushDb(tester);

      expect(happened(), ['3 skipped: Upset stomach']);
      expect(find.text('Skipped • Upset stomach'), findsOneWidget);
      expect(find.byKey(const ValueKey('skip_1_8_0')), findsNothing);

      await tester.tap(find.text('Skipped • Upset stomach'));
      await tester.pumpAndSettle();
      await tapKey(tester, 'undoSkip');
      await flushDb(tester);
      expect(happened(), ['3 open']);

      await tapKey(tester, 'takeIntakeSubmit');
      await flushDb(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(happened(), ['3 taken']);
    });
  });

  testWidgets('overdue doses, one at a time', (tester) async {
    await atNoon(() async {
      await store(tester, [
        schedule(),
        schedule(id: 2, name: 'Evening C', startDate: _june(2)),
      ]);
      await tester.pumpWidget(wrap(const HomePage()));
      await flushDb(tester);

      await tapKey(tester, 'overdueReview');
      expect(find.text('3 doses left'), findsOneWidget);
      expect(find.text('Planned for Mon, Jun 1, 8:00 AM'), findsOneWidget);
      await tapKey(tester, 'overdueTaken');
      await flushDb(tester);
      expect(happened(), ['1 taken', '2 open', '3 open']);
      expect(
        intakes.takenIntakes.single.takenDateTime,
        DateTime(2026, 6, 1, 8).toUtc(),
      );

      expect(find.text('2 doses left'), findsOneWidget);
      await tapKey(tester, 'overdueMissed');
      await flushDb(tester);
      expect(find.text('1 dose left'), findsOneWidget);
      await tapKey(tester, 'overdueLater');
      expect(find.textContaining('What you put off'), findsOneWidget);
      expect(
        [happened(), happened(2)],
        [
          ['1 taken', '2 missed', '3 open'],
          ['2 open', '3 open'],
        ],
      );
    });
  });

  testWidgets('an entry without a slot is the planned dose or an extra one',
      (tester) async {
    await atNoon(() async {
      final daily = schedule(startDate: _june(3));
      await store(tester, [daily]);
      Future<void> enter() async {
        await tapKey(tester, 'takeIntakeSubmit');
        await flushDb(tester);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpWidget(const SizedBox());
      }

      await tester.pumpWidget(wrap(TakeMedicationPage(daily)));
      await tester.pumpAndSettle();
      expect(find.text('Planned for Wed, Jun 3, 8:00 AM'), findsOneWidget);
      expect(find.byKey(const ValueKey('extraDoseCounts')), findsNothing);
      await enter();
      expect(happened(), ['3 taken']);

      await tester.pumpWidget(wrap(TakeMedicationPage(daily)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fillsPlannedDose')), findsNothing);
      await tapKey(tester, 'extraDoseCounts');
      await enter();
      expect(happened(), ['3 taken', '3 extra taken']);
      expect(states.regimenOf(daily).extraDoses.values, [true]);
    });
  });

  testWidgets('the page of a schedule counts, corrects and leads to the rest',
      (tester) async {
    await atNoon(() async {
      await store(tester, [schedule(startDate: Date(year: 2026, month: 5))]);
      await tester.runAsync(() => states.skip(SkippedDose(
            scheduleId: 1,
            date: Date(year: 2026, month: 5, day: 20),
            time: _eight,
          )));
      await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
      await flushDb(tester);

      expect(find.text('Taken: 0\nSkipped: 1\nMissed: 22'), findsOneWidget);
      expect(find.text('Taken: 0\nSkipped: 1\nMissed: 26'), findsOneWidget);
      expect(find.text('0 %'), findsNWidgets(2));

      await tapKey(tester, 'scheduleCalendar');
      await tapKey(tester, 'previousMonth');
      await tapKey(tester, 'day_5_20');
      expect(find.text('Skipped • 100 mg'), findsOneWidget);
      await tester.tap(find.text('Skipped • 100 mg'));
      await tester.pumpAndSettle();
      await tapKey(tester, 'takeIntakeSubmit');
      await flushDb(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('Taken • 100 mg'), findsOneWidget);
      expect(find.text('Taken: 1\nSkipped: 0\nMissed: 26'), findsOneWidget);
      expect(find.text('3 %'), findsOneWidget);
      expect(
        intakes.takenIntakes.single.takenDateTime,
        DateTime(2026, 5, 20, 8).toUtc(),
      );
    });
  });

  testWidgets('the calendar filters and shows two months ahead',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await atNoon(() async {
      await store(tester, [
        schedule(),
        schedule(
          id: 2,
          name: 'Weekly C',
          scheduling: const WeeklySchedule(daysOfWeek: [DateTime.monday]),
        ),
      ]);
      await tester.pumpWidget(wrap(const DoseCalendarPage()));
      await tester.pumpAndSettle();
      expect(find.byType(DoseTile), findsOneWidget);
      await tapKey(tester, 'day_6_8');
      expect(find.byType(DoseTile), findsNWidgets(2));

      await tapKey(tester, 'calendarState_open');
      expect(find.byType(DoseTile), findsNothing);
      await tapKey(tester, 'day_6_1');
      expect(find.byType(DoseTile), findsNWidgets(2));

      await tapKey(tester, 'calendarSchedule');
      await tester.tap(find.text('Weekly C').last);
      await tester.pumpAndSettle();
      expect(find.byType(DoseTile), findsOneWidget);
      await tapKey(tester, 'calendarState_open');

      await tapKey(tester, 'nextMonth');
      await tapKey(tester, 'nextMonth');
      expect(find.text('August 2026'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('nextMonth')))
            .onPressed,
        isNull,
      );
      await tapKey(tester, 'day_8_3');
      expect(find.byType(DoseTile), findsOneWidget);
      await tapKey(tester, 'day_8_31');
      expect(find.byType(DoseTile), findsOneWidget);
      await tapKey(tester, 'day_8_30');
      expect(find.byType(DoseTile), findsNothing);
      expect(find.text('No doses'), findsOneWidget);
    });
  });

  testWidgets('the week starts on the day of the settings', (tester) async {
    double left(int weekday) =>
        tester.getTopLeft(find.byKey(ValueKey('week_$weekday'))).dx;

    await atNoon(() async {
      await store(tester, [schedule()]);
      await tester.pumpWidget(wrap(const HomePage()));
      await flushDb(tester);
      expect(left(DateTime.sunday), lessThan(left(DateTime.monday)));

      await tester.runAsync(() => preferences.setWeekStart(DateTime.monday));
      await tester.pumpAndSettle();
      expect(left(DateTime.monday), lessThan(left(DateTime.sunday)));
      expect(find.text('0/1'), findsNWidgets(7));
    });
  });

  testWidgets('everything fits, German, small and dark', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    LocaleSettings.setLocaleRawSync('de');

    await atNoon(() async {
      final long = schedule(
        name: 'Multivitamin mit Mineralstoffen für Erwachsene',
        scheduling: const DailySchedule(intakeTimes: [
          _eight,
          TimeOfDay(hour: 22, minute: 30),
        ]),
        startDate: Date(year: 2026, month: 5, day: 20),
      );
      await store(tester, [long, schedule(id: 2)]);
      await tester.runAsync(() async {
        await states.skip(SkippedDose(
          scheduleId: 1,
          date: _june(3),
          time: _eight,
          reason: 'Übelkeit nach dem Frühstück auf der langen Reise',
        ));
        await states.skip(SkippedDose(
          scheduleId: 1,
          date: _june(1),
          time: _eight,
          state: DoseState.missed,
        ));
      });
      for (final page in <Widget>[
        const Scaffold(body: HomePage()),
        const OverdueDosesPage(),
        const SchedulePage(scheduleId: 1),
        const DoseCalendarPage(),
        TakeMedicationPage(long,
            scheduledDate: _june(3), scheduledTime: _eight),
        TakeMedicationPage(long),
        TakeMedicationPage(long, isExtra: true),
      ]) {
        for (final (width, textScale) in [
          (320.0, 1.0),
          (320.0, 2.0),
          (412.0, 1.0),
          (412.0, 2.0),
        ]) {
          tester.view.physicalSize = Size(width, 720);
          await tester.pumpWidget(wrap(
            page,
            textScale: textScale,
            brightness: Brightness.dark,
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull,
              reason: '$page $width $textScale');
          await tester.pumpWidget(const SizedBox());
        }
      }

      tester.view.physicalSize = const Size(320, 720);
      await tester.pumpWidget(wrap(const DoseCalendarPage(), textScale: 2));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Liste').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Liste').hitTestable().first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pumpAndSettle();
      await tapKey(tester, 'skip_1_22_30');
      expect(tester.takeException(), isNull);
    });
  });

  group('answers and days', () {
    testWidgets('a day can be opened with TalkBack', (tester) async {
      at412(tester);
      final handle = tester.ensureSemantics();
      await atNoon(() async {
        await store(tester, [schedule()]);
        await tester.pumpWidget(wrap(const HomePage()));
        await flushDb(tester);
        final week = tester
            .getSemantics(find.byKey(const ValueKey('week_3')))
            .getSemanticsData();
        await tester.pumpWidget(wrap(const DoseCalendarPage()));
        await tester.pumpAndSettle();
        final day = tester
            .getSemantics(find.byKey(const ValueKey('day_6_2')))
            .getSemanticsData();
        expect([week, day].map((it) => it.hasAction(SemanticsAction.tap)),
            everyElement(isTrue));
      });
      handle.dispose();
    });

    testWidgets('an overdue dose opened from Home names its day',
        (tester) async {
      at412(tester);
      await atNoon(() async {
        await store(tester, [schedule()]);
        await tester.pumpWidget(wrap(const HomePage()));
        await flushDb(tester);
        await tester.tap(find.text('Morning C').first);
        await tester.pumpAndSettle();
        expect(
            find.textContaining('Planned for Mon, Jun 1, 8:00 AM',
                findRichText: true),
            findsOneWidget);
      });
    });

    testWidgets('a planned dose of a later day names its day', (tester) async {
      at412(tester);
      await atNoon(() async {
        await store(tester, [schedule()]);
        await tester.pumpWidget(wrap(DoseCalendarPage(date: _june(10))));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(DoseTile));
        await tester.pumpAndSettle();
        expect(
            find.textContaining('Planned for Wed, Jun 10, 8:00 AM',
                findRichText: true),
            findsOneWidget);
      });
    });

    for (final key in ['overdueMissed', 'overdueTaken']) {
      testWidgets('two quick taps answer one dose: $key', (tester) async {
        at412(tester);
        await atNoon(() async {
          await store(tester, [
            schedule(startDate: Date(year: 2026, month: 5, day: 30)),
          ]);
          await tester.pumpWidget(wrap(const OverdueDosesPage()));
          await flushDb(tester);
          final spot = tester.getCenter(find.byKey(ValueKey(key)));
          await tester.tapAt(spot);
          for (var i = 0; i < 6; i++) {
            await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)));
            await tester.pump(const Duration(milliseconds: 20));
          }
          await tester.tapAt(spot);
          await flushDb(tester);
          final answered = DoseHistory(
            states.regimenOf(schedules.schedules.single),
            intakes.getTakenIntakesDescForSchedule(1),
          )
              .between(Date(year: 2026, month: 5, day: 30), _june(3))
              .map((it) => '${it.date.day} ${it.state.name}')
              .toList();
          expect(answered.where((it) => !it.endsWith('open')), hasLength(1));
        });
      });
    }

    testWidgets('skipping an overdue dose can be undone', (tester) async {
      at412(tester);
      await atNoon(() async {
        await store(tester, [schedule()]);
        await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
        await flushDb(tester);
        await tapKey(tester, 'skip_1_8_0_1');
        await tapKey(tester, 'confirmSkip');
        await flushDb(tester);
        expect(find.text('Undo'), findsOneWidget);
      });
    });
  });

  testWidgets('each state has a shape of its own', (tester) async {
    expect(DoseState.values.map((it) => it.icon).toSet(),
        hasLength(DoseState.values.length));
    expect(DoseState.missed.icon, Symbols.close_rounded);
  });

  testWidgets('a day of the week shows what was missed before what was taken',
      (tester) async {
    await atNoon(() async {
      await store(tester, [schedule(), schedule(id: 2, name: 'Evening C')]);
      await tester.runAsync(() async {
        await states.skip(SkippedDose(
          scheduleId: 1,
          date: _june(2),
          time: _eight,
          state: DoseState.missed,
        ));
        await intakes.add(intake(id: 7, scheduleId: 2, date: _june(2)));
      });
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await flushDb(tester);
      final day = find.byKey(const ValueKey('week_2'));
      expect(
        tester
            .widget<DoseStateAvatar>(find.descendant(
                of: day, matching: find.byType(DoseStateAvatar)))
            .state,
        DoseState.missed,
      );
      expect(
          find.descendant(of: day, matching: find.text('1/2')), findsOneWidget);
    });
  });

  testWidgets('a filter changes the list, not the adherence', (tester) async {
    at412(tester);
    await atNoon(() async {
      await store(tester, [schedule()]);
      await tester.runAsync(() async {
        await intakes.add(intake(id: 7, scheduleId: 1, date: _june(1)));
        await states
            .skip(SkippedDose(scheduleId: 1, date: _june(2), time: _eight));
      });
      await tester.pumpWidget(wrap(const DoseCalendarPage()));
      await tester.pumpAndSettle();
      expect(find.text('50 %'), findsOneWidget);
      await tapKey(tester, 'calendarState_taken');
      expect(find.text('50 %'), findsOneWidget);
      expect(find.text('Taken: 1\nSkipped: 1\nMissed: 0'), findsOneWidget);
    });
  });

  testWidgets('the list goes back from today, then ahead', (tester) async {
    tester.view.physicalSize = const Size(412, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await atNoon(() async {
      await store(tester, [schedule()]);
      await tester.pumpWidget(wrap(const DoseCalendarPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('List').hitTestable());
      await tester.pumpAndSettle();
      double top(String day) => tester.getTopLeft(find.text(day)).dy;
      final tops = [
        for (final day in [
          'Wed, Jun 3',
          'Tue, Jun 2',
          'Mon, Jun 1',
          'Thu, Jun 4',
          'Fri, Jun 5',
          'Tue, Jun 30',
        ])
          top(day),
      ];
      expect(tops, [...tops]..sort());
    });
  });

  testWidgets('Home shows three overdue doses and counts the rest',
      (tester) async {
    at412(tester);
    await atNoon(() async {
      await store(tester, [
        schedule(startDate: Date(year: 2026, month: 5, day: 30)),
      ]);
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await flushDb(tester);
      expect(find.textContaining(RegExp(r'^8:00 AM - ')), findsNWidgets(3));
      expect(find.text('Go through 4 doses'), findsOneWidget);
    });
  });

  testWidgets('a second skip starts with the old reason, undo brings it back',
      (tester) async {
    await atNoon(() async {
      await store(tester, [schedule(startDate: _june(3))]);
      await tester.runAsync(() => states.skip(SkippedDose(
            scheduleId: 1,
            date: _june(3),
            time: _eight,
            reason: 'Upset stomach',
          )));
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await flushDb(tester);
      await tester.tap(find.text('Skipped • Upset stomach'));
      await tester.pumpAndSettle();
      await tapKey(tester, 'skipDose');
      expect(find.widgetWithText(TextField, 'Upset stomach'), findsOneWidget);
      await type(tester, 'skipReason', 'Travelling');
      await tapKey(tester, 'confirmSkip');
      await flushDb(tester);
      expect(happened(), ['3 skipped: Travelling']);
      await tester.tap(find.text('Undo'));
      await flushDb(tester);
      expect(happened(), ['3 skipped: Upset stomach']);
    });
  });

  testWidgets('a missed dose can be undone', (tester) async {
    at412(tester);
    await atNoon(() async {
      await store(tester, [schedule(startDate: _june(2))]);
      await tester.pumpWidget(wrap(const OverdueDosesPage()));
      await flushDb(tester);
      await tapKey(tester, 'overdueMissed');
      await flushDb(tester);
      expect(happened(), ['2 missed', '3 open']);
      await tester.tap(find.text('Undo'));
      await flushDb(tester);
      expect(happened(), ['2 open', '3 open']);
    });
  });

  testWidgets('what was put off waits on Home, whatever the interval',
      (tester) async {
    await atNoon(() async {
      await store(tester, [
        schedule(
          scheduling: const IntervalDaysSchedule(intervalDays: 14),
          startDate: Date(year: 2026, month: 5, day: 22),
        ),
      ]);
      await tester.pumpWidget(wrap(const OverdueDosesPage()));
      await flushDb(tester);
      await tapKey(tester, 'overdueLater');
      expect(find.text('What you put off waits on Home.'), findsOneWidget);
    });
  });

  testWidgets('the page of a schedule shows what is left', (tester) async {
    await atNoon(() async {
      await store(tester, [schedule()]);
      await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
      await flushDb(tester);
      expect(find.text('What is left'), findsNothing);
      await tester.runAsync(() => supplies.add(MedicationSupplyItem(
            id: 5,
            name: 'Jar of C',
            totalDose: mg('3000'),
            dosePerUnit: mg('100'),
            molecule: _vitamin,
            administrationRoute: AdministrationRoute.oral,
            dosingBasis: DosingBasis.mass,
          )));
      await flushDb(tester);
      expect(find.text('What is left'), findsOneWidget);
      expect(find.text('Jar of C'), findsOneWidget);
    });
  });

  testWidgets('an extra dose can count later on its own page', (tester) async {
    await atNoon(() async {
      await store(tester, [schedule(startDate: _june(3))]);
      final extra = intake(id: 7, scheduleId: 1, date: null);
      await tester.runAsync(() async {
        await intakes.add(extra);
        await states.setExtraDose(extra.id, counts: false);
      });
      await tester.pumpWidget(wrap(EditIntakePage(extra)));
      await flushDb(tester);
      await tapKey(tester, 'extraDoseCounts');
      await tapKey(tester, 'editIntakeSave');
      await flushDb(tester);
      expect(states.regimenOf(schedules.schedules.single).extraDoses,
          {extra.id: true});
    });
  });

  testWidgets('a schedule that is now as needed keeps its adherence',
      (tester) async {
    await atNoon(() async {
      await store(tester, [
        schedule(startDate: Date(year: 2026, month: 5)),
        schedule(id: 2, scheduling: const AsNeededSchedule()),
      ]);
      await tester.runAsync(() async {
        await states.skip(SkippedDose(
          scheduleId: 1,
          date: Date(year: 2026, month: 5, day: 20),
          time: _eight,
        ));
        final before = schedules.getScheduleById(1)!;
        await ScheduleManager(schedules, states).change(
          states.regimenOf(before),
          schedule: before.copyWith(scheduling: const AsNeededSchedule()),
        );
      });
      await tester.pumpWidget(wrap(const SchedulePage(scheduleId: 1)));
      await flushDb(tester);
      expect(find.byType(AdherenceCard), findsOneWidget);
      expect(find.textContaining('Skipped: 1'), findsWidgets);
      await tester.pumpWidget(wrap(const SchedulePage(
        key: ValueKey(2),
        scheduleId: 2,
      )));
      await flushDb(tester);
      expect(find.byType(AdherenceCard), findsNothing);
    });
  });

  testWidgets('a dose taken on another day says so once', (tester) async {
    at412(tester);
    await atNoon(() async {
      await store(tester, [schedule(startDate: _june(2))]);
      await tester.runAsync(() => intakes.add(intake(
            id: 7,
            scheduleId: 1,
            date: _june(2),
            takenOn: _june(3),
          )));
      await tester.pumpWidget(wrap(DoseCalendarPage(date: _june(2))));
      await tester.pumpAndSettle();
      expect(find.text('Taken on Wed, Jun 3 • 100 mg'), findsOneWidget);
    });
  });

  testWidgets('month and list are easy to hit', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await atNoon(() async {
      for (final width in [320.0, 412.0]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpWidget(wrap(const DoseCalendarPage()));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byKey(const ValueKey('calendarMode'))).height,
          greaterThanOrEqualTo(48),
        );
      }
    });
  });

  testWidgets('date and time stand below each other where it is narrow',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await atNoon(() async {
      await store(tester, [schedule()]);
      for (final (width, textScale, isNarrow) in [
        (320.0, 1.0, true),
        (412.0, 1.0, false),
        (412.0, 2.0, true),
      ]) {
        tester.view.physicalSize = Size(width, 2000);
        await tester
            .pumpWidget(wrap(const OverdueDosesPage(), textScale: textScale));
        await tester.pumpAndSettle();
        final date = tester.getRect(find.byType(TextField).first);
        final time = tester.getRect(find.byType(TextField).last);
        expect(time.top >= date.bottom, isNarrow, reason: '$width $textScale');
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  testWidgets('no word breaks in the middle, German, twice the text size',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    LocaleSettings.setLocaleRawSync('de');
    await tester.runAsync(() async {
      final fonts = '${Platform.environment['FLUTTER_ROOT']}'
          '/bin/cache/artifacts/material_fonts';
      final loader = FontLoader('Roboto');
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        final bytes = await File('$fonts/Roboto-$weight.ttf').readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    });

    List<String> brokenWords() => [
          for (final text
              in tester.allRenderObjects.whereType<RenderParagraph>())
            for (final word
                in RegExp(r'[^\s-]+').allMatches(text.text.toPlainText()))
              if (text
                      .getBoxesForSelection(TextSelection(
                        baseOffset: word.start,
                        extentOffset: word.end,
                      ))
                      .map((box) => box.top.round())
                      .toSet()
                      .length >
                  1)
                word[0]!,
        ];

    await atNoon(() async {
      final daily = schedule(
        name: 'Plan 1',
        startDate: Date(year: 2026, month: 5, day: 20),
      );
      await store(tester, [daily]);
      for (final page in <Widget>[
        const Scaffold(body: HomePage()),
        const OverdueDosesPage(),
        const SchedulePage(scheduleId: 1),
        const DoseCalendarPage(),
        TakeMedicationPage(daily,
            scheduledDate: _june(3), scheduledTime: _eight),
      ]) {
        for (final width in [320.0, 412.0]) {
          tester.view.physicalSize = Size(width, 4000);
          await tester.pumpWidget(wrap(page, textScale: 2));
          await tester.pumpAndSettle();
          expect(brokenWords().toSet().difference({'Wednesday,'}), isEmpty,
              reason: '$page $width');
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  });
}
