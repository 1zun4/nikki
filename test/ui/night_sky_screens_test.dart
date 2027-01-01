import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/night_sky.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/default_color_schemes.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/settings/settings_page.dart';
import 'package:mona/ui/views/intakes/intakes_page.dart';
import 'package:mona/ui/views/intakes/month_sky.dart';
import 'package:mona/ui/views/intakes/night_sky_page.dart';
import 'package:mona/ui/views/intakes/recap_page.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../schedule_table.dart';

const _eight = TimeOfDay(hour: 8, minute: 0);
const _vitamin = Molecule(name: 'vitamin c', massUnit: 'mg');
const _left = PresetPlacement(PlacementPreset.leftThigh);
const _right = PresetPlacement(PlacementPreset.rightThigh);

Date _date(int month, int day) => Date(year: 2026, month: month, day: day);

MedicationSchedule _schedule(Date start, {int id = 1}) => MedicationSchedule(
      id: id,
      name: 'Morning C',
      dose: mg('100'),
      scheduling: const DailySchedule(intakeTimes: [_eight]),
      startDate: start,
      molecule: _vitamin,
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
    );

MedicationIntake _dose(
  int id,
  Date date, {
  int schedule = 1,
  List<Placement> placements = const [],
}) =>
    MedicationIntake(
      id: id,
      scheduleId: schedule,
      scheduledDate: date,
      scheduledTime: _eight,
      takenDateTime: date.toDateTimeAt(_eight).toUtc(),
      takenTimeZone: 'Europe/Paris',
      takenDose: mg('100'),
      molecule: _vitamin,
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
      placements: placements,
    );

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 6, 12, 12);

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider schedules;
  late MedicationIntakeProvider intakes;
  late SupplyItemProvider supplies;
  late BloodTestProvider bloodTests;
  late ScheduleStateProvider states;
  late SymptomProvider symptoms;
  late MeasurementProvider measurements;
  late MealProvider meals;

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
      :bloodTests,
      :measurements,
      :meals,
    ) = await db.providers(preferences);
    states = ScheduleStateProvider(db: db);
    await states.fetchStates();
    symptoms = SymptomProvider(db: db);
    await symptoms.fetchSymptoms();
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Widget wrap(
    Widget child, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool disableAnimations = false,
  }) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: schedules),
          ChangeNotifierProvider.value(value: intakes),
          ChangeNotifierProvider.value(value: supplies),
          ChangeNotifierProvider.value(value: bloodTests),
          ChangeNotifierProvider.value(value: states),
          ChangeNotifierProvider.value(value: symptoms),
          ChangeNotifierProvider.value(value: measurements),
          ChangeNotifierProvider.value(value: meals),
          ChangeNotifierProvider(create: (_) => TodayProvider()),
          ChangeNotifierProvider(
              create: (_) => DailyBackup(BackupService(preferences))),
        ],
        child: MaterialApp(
          locale: LocaleSettings.currentLocale.flutterLocale,
          supportedLocales: const [Locale('en'), Locale('de')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            colorScheme: brightness == Brightness.light
                ? DefaultColorSchemes.light
                : DefaultColorSchemes.dark,
          ),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
            ),
            child: withMaterialUiTheme(
              scheme: Theme.of(context).colorScheme,
              child: inner!,
            ),
          ),
          home: child,
        ),
      );

  void sized(WidgetTester tester, [Size size = const Size(412, 900)]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> at(DateTime time, Future<void> Function() body) =>
      withClock(Clock.fixed(time), body);

  Future<void> flushDb(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> fill(WidgetTester tester) => tester.runAsync(() async {
        await schedules.add(_schedule(_date(4, 20)));
        await intakes.addAll([
          for (var i = 0; i < 53; i++)
            if (_date(4, 20).add(Duration(days: i)) case final date
                when date != _date(6, 5) && date != _date(6, 7))
              _dose(i + 1, date, placements: [i % 3 == 0 ? _right : _left]),
        ]);
        await states.skip(SkippedDose(
          scheduleId: 1,
          date: _date(6, 7),
          time: _eight,
          reason: 'Travelling',
        ));
        await measurements.addAll([
          for (final (month, day, kg) in [
            (3, 2, 74.0),
            (5, 30, 73.2),
            (6, 2, 72.4),
            (6, 9, 72.9),
          ])
            Measurement(
              time: DateTime(2026, month, day, 7),
              kind: MeasurementKind.weight,
              value: kg,
              unit: 'kg',
            ),
        ]);
        await symptoms.add(Symptom(name: 'nausea', days: [_date(6, 3)]));
        await bloodTests.add(BloodTest(
          dateTime: DateTime.utc(2026, 6, 4, 8),
          timeZone: 'Europe/Paris',
        ));
      });

  Offset spotOf(WidgetTester tester, Date date) {
    final sky =
        tester.getRect(find.byKey(ValueKey('sky_${date.year}_${date.month}')));
    final place = placeOf(date);
    return sky.topLeft +
        Offset(place.dx * sky.width, place.dy * MonthSky.height);
  }

  testWidgets('from Intakes to the sky, a tap says day and run',
      (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(Scaffold(body: IntakesPage())));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('openNightSky')));
      await tester.pumpAndSettle();
      expect(find.text('Tap a star to see its day'), findsOneWidget);

      await tester.tapAt(spotOf(tester, _date(6, 4)));
      await tester.pumpAndSettle();
      expect(find.text('Thu, Jun 4'), findsOneWidget);
      expect(find.text('46 dose days in a row'), findsOneWidget);

      await tester.tapAt(spotOf(tester, _date(6, 8)));
      await tester.pumpAndSettle();
      expect(find.text('Mon, Jun 8'), findsOneWidget);
      expect(find.text('2 dose days in a row'), findsOneWidget);
    });
  });

  testWidgets('every star answers to its own spot', (tester) async {
    sized(tester, const Size(320, 900));
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const NightSkyPage()));
      await tester.pumpAndSettle();
      for (var day = 1; day <= 31; day++) {
        await tester.tapAt(spotOf(tester, _date(5, day)));
        await tester.pump();
        expect(find.textContaining(RegExp('May $day\$')), findsOneWidget);
      }
    });
  });

  testWidgets('an open sky follows the diary', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const NightSkyPage()));
      await tester.pumpAndSettle();
      await tester.tapAt(spotOf(tester, _date(6, 8)));
      await tester.pumpAndSettle();
      expect(find.text('2 dose days in a row'), findsOneWidget);

      await tester.runAsync(() => states.undoSkip(SkippedDose(
            scheduleId: 1,
            date: _date(6, 7),
            time: _eight,
          )));
      await tester.pumpAndSettle();
      expect(find.text('1 dose day'), findsOneWidget);
    });
  });

  testWidgets('a dose outside the plan of its schedule is no star',
      (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.runAsync(() async {
        await schedules.add(_schedule(_date(6, 1), id: 2)
            .copyWith(scheduling: const AsNeededSchedule()));
        await intakes.add(_dose(200, _date(3, 9), schedule: 2));
      });
      await tester.pumpWidget(wrap(const NightSkyPage()));
      await tester.pumpAndSettle();
      await tester.drag(
          find.byKey(const ValueKey('nightSky')), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sky_2026_4')), findsOneWidget);
      expect(find.byKey(const ValueKey('sky_2026_3')), findsNothing);
    });
  });

  testWidgets('the running month stands on top, also without a star',
      (tester) async {
    sized(tester);
    await at(DateTime(2026, 7, 2, 12), () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const NightSkyPage()));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sky_2026_7')), findsOneWidget);
    });
  });

  testWidgets('a tap far from every star changes nothing', (tester) async {
    sized(tester);
    await at(DateTime(2026, 4, 20, 12), () async {
      await tester.runAsync(() async {
        await schedules.add(_schedule(_date(4, 20)));
        await intakes.add(_dose(1, _date(4, 20)));
      });
      await tester.pumpWidget(wrap(const NightSkyPage()));
      await tester.pumpAndSettle();
      final spot = spotOf(tester, _date(4, 20));
      await tester.tapAt(spot + Offset(spot.dx > 206 ? -40 : 40, 0));
      await tester.pumpAndSettle();
      expect(find.text('Tap a star to see its day'), findsOneWidget);
      await tester.tapAt(spot + const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('1 dose day'), findsOneWidget);
    });
  });

  testWidgets('TalkBack reads months and stars and can open one',
      (tester) async {
    final semantics = tester.ensureSemantics();
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const NightSkyPage()));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('June 2026')),
        isSemantics(label: 'June 2026, 9 stars', isHeader: true),
      );

      final star = find.semantics.byLabel('Thu, Jun 4, 46 dose days in a row');
      expect(star, findsOne);
      expect(star.evaluate().single,
          isSemantics(isButton: true, hasTapAction: true));
      tester.semantics.tap(star);
      await tester.pumpAndSettle();
      expect(find.text('Thu, Jun 4'), findsOneWidget);
      expect(star.evaluate().single, isSemantics(isSelected: true));
      expect(
        find.semantics.byPredicate(
            (it) => it.flagsCollection.isLiveRegion && it.label.isNotEmpty),
        findsOne,
      );
      final read = [
        for (final it in tester.semantics.simulatedAccessibilityTraversal())
          if (RegExp(r'Jun (\d+), .*dose').firstMatch(it.label) case final it?)
            int.parse(it.group(1)!),
      ];
      expect(read, [1, 2, 3, 4, 6, 8, 9, 10, 11]);
      expect(find.semantics.byLabel(RegExp('Jun 5|Jun 7')), findsNothing);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
    semantics.dispose();
  });

  testWidgets('a diary without a star says when one appears', (tester) async {
    sized(tester);
    await at(now, () async {
      await tester.pumpWidget(wrap(const NightSkyPage()));
      await tester.pumpAndSettle();
      expect(
          find.textContaining('A star will appear here for'), findsOneWidget);
      expect(find.byKey(const ValueKey('selectedStar')), findsNothing);
    });
  });

  testWidgets('nothing moves on its own', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      for (final disableAnimations in [false, true]) {
        await tester.pumpWidget(wrap(
          const NightSkyPage(),
          disableAnimations: disableAnimations,
        ));
        await tester.pumpAndSettle();
        await tester.tapAt(spotOf(tester, _date(6, 4)));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(minutes: 5));
        expect(tester.hasRunningAnimations, isFalse);
      }
    });
  });

  testWidgets('the recap shows what was entered, season by season',
      (tester) async {
    sized(tester, const Size(412, 1400));
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(Scaffold(body: IntakesPage())));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('openRecap')));
      await tester.pumpAndSettle();

      Finder line(String tile, String text) => find.descendant(
          of: find.byKey(ValueKey(tile)), matching: find.text(text));
      expect(find.text('Jun – Aug 2026'), findsOneWidget);
      expect(
          find.text('These three months are still running.'), findsOneWidget);
      expect(line('recapDoses', '9'), findsOneWidget);
      expect(line('recapCompounds', 'Vitamin C: 9'), findsOneWidget);
      expect(line('recapRun', '46 dose days in a row\nUntil Jun 4'),
          findsOneWidget);
      expect(
          line('recapSites', 'Left thigh: 6\nRight thigh: 3'), findsOneWidget);
      expect(line('recapWeight', 'Jun 2: 72.4 kg\nJun 9: 72.9 kg'),
          findsOneWidget);
      expect(line('recapSymptoms', 'Nausea: 1'), findsOneWidget);
      expect(line('recapBloodTests', 'Jun 4'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('nextSeason')))
            .onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const ValueKey('previousSeason')));
      await tester.pumpAndSettle();
      expect(find.text('Mar – May 2026'), findsOneWidget);
      expect(find.text('These three months are still running.'), findsNothing);
      expect(line('recapDoses', '42'), findsOneWidget);
      expect(find.byKey(const ValueKey('recapSymptoms')), findsNothing);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('previousSeason')))
            .onPressed,
        isNull,
      );
    });
  });

  testWidgets('a small diary at the edges of two seasons, counted by hand',
      (tester) async {
    sized(tester, const Size(412, 1400));
    await at(DateTime(2026, 8, 20, 12), () async {
      MedicationIntake loose(int id, DateTime taken) => MedicationIntake(
            id: id,
            scheduleId: null,
            takenDateTime: taken.toUtc(),
            takenTimeZone: 'Europe/Paris',
            takenDose: mg('100'),
            molecule: _vitamin,
            administrationRoute: AdministrationRoute.oral,
            dosingBasis: DosingBasis.mass,
          );
      Measurement weight(DateTime time, double value, String unit) =>
          Measurement(
            time: time,
            kind: MeasurementKind.weight,
            value: value,
            unit: unit,
          );
      await tester.runAsync(() async {
        await intakes.addAll([
          loose(1, DateTime(2026, 6, 1, 3, 59)),
          loose(2, DateTime(2026, 6, 1, 4)),
          loose(3, DateTime(2026, 7, 9, 8)),
        ]);
        await measurements.addAll([
          weight(DateTime(2026, 5, 31, 23, 59), 74, 'kg'),
          weight(DateTime(2026, 6, 1, 0, 30), 160, 'lb'),
          weight(DateTime(2026, 7, 9, 7), 72, 'kg'),
          weight(DateTime(2026, 7, 9, 21), 73, 'kg'),
        ]);
        await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
        preferences.selectPerson(7);
        await intakes.add(loose(4, DateTime(2026, 6, 2, 8)));
        await measurements.add(weight(DateTime(2026, 6, 2, 7), 90, 'kg'));
      });
      addTearDown(() => preferences.selectPerson(yourself));

      Finder line(String tile, String text) => find.descendant(
          of: find.byKey(ValueKey(tile)), matching: find.text(text));

      await tester.pumpWidget(wrap(const RecapPage()));
      await tester.pumpAndSettle();
      expect(line('recapDoses', '1'), findsOneWidget);
      expect(line('recapWeight', 'Jun 2: 90.0 kg'), findsOneWidget);

      preferences.selectPerson(yourself);
      await tester.runAsync(() async {
        await intakes.fetchIntakes();
        await measurements.fetchMeasurements();
      });
      await tester.pumpAndSettle();
      expect(line('recapDoses', '2'), findsOneWidget);
      expect(line('recapWeight', 'Jun 1: 72.6 kg\nJul 9: 72.5 kg'),
          findsOneWidget);

      await tester.runAsync(() => preferences.setWeightUnit(WeightUnit.lb));
      await tester.pumpAndSettle();
      expect(line('recapWeight', 'Jun 1: 160.0 lb\nJul 9: 159.8 lb'),
          findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('previousSeason')));
      await tester.pumpAndSettle();
      expect(line('recapDoses', '1'), findsOneWidget);
      expect(line('recapWeight', 'May 31: 163.1 lb'), findsOneWidget);
    });
  });

  testWidgets('three months without an entry say so', (tester) async {
    sized(tester);
    await at(DateTime(2026, 9, 2, 12), () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const RecapPage()));
      await tester.pumpAndSettle();
      expect(find.text('Nothing was entered in these three months.'),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('previousSeason')));
      await tester.pumpAndSettle();
      expect(find.text('Nothing was entered in these three months.'),
          findsNothing);
    });
  });

  testWidgets('winter names both years, in German too', (tester) async {
    LocaleSettings.setLocaleRawSync('de');
    sized(tester);
    await at(DateTime(2027, 1, 5, 12), () async {
      await tester.pumpWidget(wrap(const RecapPage()));
      await tester.pumpAndSettle();
      expect(find.text('Dez. 2026 – Feb. 2027'), findsOneWidget);
    });
  });

  testWidgets('one weigh-in stands once', (tester) async {
    sized(tester);
    await at(now, () async {
      await tester.runAsync(() => measurements.add(Measurement(
            time: DateTime(2026, 6, 2, 7),
            kind: MeasurementKind.weight,
            value: 72.4,
            unit: 'kg',
          )));
      await tester.pumpWidget(wrap(const RecapPage()));
      await tester.pumpAndSettle();
      expect(find.text('Jun 2: 72.4 kg'), findsOneWidget);
    });
  });

  testWidgets('the switch in Settings hides both, for this person only',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter.baseflow.com/permissions/methods'),
            (_) async => 1);
    sized(tester, const Size(412, 3000));
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const SettingsPage()));
      await flushDb(tester);
      final toggle = find.byKey(const ValueKey('settingsNightSkySwitch'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await flushDb(tester);
      expect(preferences.showsNightSky, isFalse);
      expect(tester.widget<SwitchTile>(toggle).value, isFalse);

      await tester.pumpWidget(wrap(Scaffold(body: IntakesPage())));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('openNightSky')), findsNothing);
      expect(find.byKey(const ValueKey('openRecap')), findsNothing);

      preferences.selectPerson(7);
      expect(preferences.showsNightSky, isTrue);
      preferences.selectPerson(yourself);
      await tester.runAsync(preferences.reload);
      expect(preferences.showsNightSky, isFalse);
    });
  });

  testWidgets('a deleted schedule keeps its stars', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.runAsync(() async {
        await schedules.deleteScheduleFromId(1);
        await intakes.fetchIntakes();
        await states.fetchStates();
      });
      await tester.pumpWidget(wrap(const NightSkyPage()));
      await tester.pumpAndSettle();
      await tester.tapAt(spotOf(tester, _date(6, 4)));
      await tester.pumpAndSettle();
      expect(find.text('46 dose days in a row'), findsOneWidget);
    });
  });

  for (final height in [320.0, 360.0]) {
    testWidgets('lying down at $height dp no star is under the cutout',
        (tester) async {
      LocaleSettings.setLocaleRawSync('de');
      sized(tester, Size(640, height));
      tester.view.padding =
          const FakeViewPadding(left: 48, right: 48, top: 24, bottom: 24);
      await at(now, () async {
        await fill(tester);
        await tester.pumpWidget(wrap(const NightSkyPage(), textScale: 2));
        await tester.pumpAndSettle();
        final list = tester.getRect(find.byKey(const ValueKey('nightSky')));
        expect(list.height, greaterThan(200));
        expect(list.left, 48);
        final star = spotOf(tester, _date(6, 4));
        await tester.tapAt(star);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('46 Einnahmetage in Folge'), findsOneWidget);
        expect(
          tester.getRect(find.byKey(const ValueKey('selectedStar'))).right,
          lessThanOrEqualTo(592),
        );

        await tester.pumpWidget(wrap(const RecapPage()));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byKey(const ValueKey('previousSeason'))).left,
          greaterThanOrEqualTo(48),
        );
      });
    });
  }

  for (final language in ['en', 'de']) {
    for (final width in [320.0, 412.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('fits $width dp, text × $scale, $language', (tester) async {
          LocaleSettings.setLocaleRawSync(language);
          sized(tester, Size(width, 640));
          await at(now, () async {
            await fill(tester);
            for (final brightness in Brightness.values) {
              for (final page in [
                Scaffold(body: IntakesPage()),
                const NightSkyPage(),
                const RecapPage(),
              ]) {
                await tester.pumpWidget(wrap(
                  KeyedSubtree(key: UniqueKey(), child: page),
                  textScale: scale,
                  brightness: brightness,
                ));
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
                if (page is NightSkyPage) {
                  await tester.tapAt(spotOf(tester, _date(6, 4)));
                  await tester.pumpAndSettle();
                  expect(tester.takeException(), isNull);
                  expect(
                      tester
                          .getSize(find.byKey(const ValueKey('nightSky')))
                          .height,
                      greaterThan(120));
                } else if (page is RecapPage) {
                  await tester.scrollUntilVisible(
                      find.byKey(const ValueKey('recapBloodTests')), 200);
                  expect(tester.takeException(), isNull);
                }
              }
            }
          });
        });
      }
    }
  }

  for (final (name, scheme) in [
    ('light', DefaultColorSchemes.light),
    ('dark', DefaultColorSchemes.dark),
  ]) {
    testWidgets('the sky of an invented diary, $name', (tester) async {
      sized(tester, const Size(360, MonthSky.height * 3));
      final stars = withClock(
        Clock.fixed(now),
        () => NightSky.of([
          DoseHistory(
            Regimen(
              _schedule(_date(4, 20)),
              skippedDoses: [
                SkippedDose(scheduleId: 1, date: _date(6, 7), time: _eight),
              ],
            ),
            [
              for (var i = 0; i < 53; i++)
                if (i != 9 && i != 48)
                  _dose(i + 1, _date(4, 20).add(Duration(days: i))),
            ],
          ),
        ]).stars,
      );
      await tester.pumpWidget(Theme(
        data: ThemeData(colorScheme: scheme),
        child: Directionality(
          textDirection: ui.TextDirection.ltr,
          child: ColoredBox(
            color: SkyColors.of(scheme).night,
            child: Column(
              children: [
                for (final month in [6, 5, 4])
                  MonthSky(
                    stars: [
                      for (final star in stars)
                        if (star.date.month == month) star,
                    ],
                    selected: month == 6 ? _date(6, 4) : null,
                    labelOf: (star) => '$star',
                    onSelected: (_) {},
                  ),
              ],
            ),
          ),
        ),
      ));
      await expectLater(
        find.byType(Column),
        matchesGoldenFile('goldens/night_sky_$name.png'),
      );
    });
  }

  test('the sky is painted again for another star, selection or theme', () {
    MonthSkyPainter painter({int run = 1, Date? selected, bool dark = true}) {
      final star = Star(_date(6, 1), run);
      return MonthSkyPainter(
        stars: [star],
        places: [placeOf(star.date)],
        selected: selected,
        colors: SkyColors.of(
            dark ? DefaultColorSchemes.dark : DefaultColorSchemes.light),
        labelOf: (star) => '$star',
        onSelected: (_) {},
        textDirection: ui.TextDirection.ltr,
      );
    }

    expect(painter().shouldRepaint(painter()), isFalse);
    expect(painter(run: 2).shouldRepaint(painter()), isTrue);
    expect(painter(selected: _date(6, 1)).shouldRepaint(painter()), isTrue);
    expect(painter(dark: false).shouldRepaint(painter()), isTrue);
  });

  test('exploring by touch reads the star under the finger', () {
    for (final width in [288.0, 380.0]) {
      final size = Size(width, MonthSky.height);
      for (var month = 1; month <= 36; month++) {
        final days = Date(year: 2026, month: month + 1, day: 0).day;
        final stars = [
          for (var day = 1; day <= days; day++)
            Star(Date(year: 2026, month: month, day: day), day),
        ];
        final places = [for (final star in stars) placeOf(star.date)];
        final areas = MonthSkyPainter(
          stars: stars,
          places: places,
          selected: null,
          colors: SkyColors.of(DefaultColorSchemes.dark),
          labelOf: (star) => '$star',
          onSelected: (_) {},
          textDirection: ui.TextDirection.ltr,
        ).semanticsBuilder(size);
        for (final (i, place) in places.indexed) {
          final spot = place.scale(size.width, size.height);
          expect(
            [
              for (final area in areas)
                if (area.rect.contains(spot)) area.properties.label,
            ],
            ['${stars[i]}'],
          );
          expect(areas[i].rect.shortestSide, greaterThanOrEqualTo(36));
          expect((Offset.zero & size).expandToInclude(areas[i].rect),
              Offset.zero & size);
        }
      }
    }
  });

  test('a star stands where its date puts it, apart from its neighbours', () {
    for (var month = 1; month <= 36; month++) {
      final spots = [
        for (var day = 1;
            day <= Date(year: 2026, month: month + 1, day: 0).day;
            day++)
          placeOf(Date(year: 2026, month: month, day: day))
              .scale(288, MonthSky.height),
      ];
      for (final (i, spot) in spots.indexed) {
        expect(const Rect.fromLTWH(5, 5, 278, 166).contains(spot), isTrue);
        for (final other in spots.skip(i + 1)) {
          expect((spot - other).distance, greaterThan(12));
        }
      }
    }
  });

  testWidgets('three years of three daily doses open and scroll in time',
      (tester) async {
    sized(tester);
    await at(now, () async {
      final start = _date(6, 12).addMonths(-36);
      final days = _date(6, 12).daysSince(start) + 1;
      await tester.runAsync(() async {
        for (var id = 1; id <= 3; id++) {
          await schedules.add(_schedule(start, id: id));
        }
        await intakes.addAll([
          for (var id = 1; id <= 3; id++)
            for (var i = 0; i < days; i++)
              if (i % 50 != id)
                _dose(id * 10000 + i, start.add(Duration(days: i)),
                    schedule: id),
        ]);
      });

      int milliseconds(void Function() body) {
        final watch = Stopwatch()..start();
        body();
        return watch.elapsedMilliseconds;
      }

      late NightSky sky;
      final calculation = [
        for (var i = 0; i < 5; i++)
          milliseconds(() => sky = NightSky.of([
                for (final schedule in schedules.schedules)
                  DoseHistory(states.regimenOf(schedule),
                      intakes.getTakenIntakesDescForSchedule(schedule.id)),
              ])),
      ];
      expect(sky.stars.length, greaterThan(1000));

      final year = [
        for (final star in sky.stars.reversed.take(365)) star,
      ];
      final frame = [
        for (var i = 0; i < 5; i++)
          milliseconds(() {
            final recorder = ui.PictureRecorder();
            MonthSkyPainter(
              stars: year,
              places: [for (final star in year) placeOf(star.date)],
              selected: null,
              colors: SkyColors.of(DefaultColorSchemes.dark),
              labelOf: (star) => '$star',
              onSelected: (_) {},
              textDirection: ui.TextDirection.ltr,
            ).paint(Canvas(recorder), const Size(412, MonthSky.height));
            recorder.endRecording().dispose();
          }),
      ];

      final opening = Stopwatch()..start();
      await tester.pumpWidget(wrap(const NightSkyPage()));
      opening.stop();
      await tester.pumpAndSettle();
      final scrolling = Stopwatch()..start();
      await tester.drag(
          find.byKey(const ValueKey('nightSky')), const Offset(0, -600));
      await tester.pump();
      scrolling.stop();
      debugPrint('calculation $calculation ms, a year of stars $frame ms, '
          'opening ${opening.elapsedMilliseconds} ms, '
          'scrolling by a screen ${scrolling.elapsedMilliseconds} ms');
      expect(calculation.last, lessThan(500));
      expect(frame.last, lessThan(16));

      await tester.scrollUntilVisible(
        find.byKey(ValueKey('sky_${start.year}_${start.month}')),
        2000,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
