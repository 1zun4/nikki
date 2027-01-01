import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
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
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/home_page.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/views/symptoms/edit_symptom_page.dart';
import 'package:mona/ui/views/symptoms/symptom_page.dart';
import 'package:mona/ui/views/symptoms/symptoms_page.dart';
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
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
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

  Future<void> tapTwice(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    final spot = tester.getCenter(finder);
    await tester.tapAt(spot);
    await tester.tapAt(spot);
    await flushDb(tester);
    await tester.pumpAndSettle();
  }

  void sized(WidgetTester tester, [Size size = const Size(412, 2400)]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> at(DateTime time, Future<void> Function() body) =>
      withClock(Clock.fixed(time), body);

  MedicationIntake intake(
    int id,
    DateTime taken, {
    Molecule molecule = _vitamin,
    AdministrationRoute route = AdministrationRoute.oral,
    Ester? ester,
    String dose = '100',
  }) =>
      MedicationIntake(
        id: id,
        takenDateTime: taken.toUtc(),
        takenTimeZone: 'Europe/Paris',
        takenDose: mg(dose),
        molecule: molecule,
        ester: ester,
        administrationRoute: route,
        dosingBasis: DosingBasis.mass,
      );

  Future<void> fill(WidgetTester tester) => tester.runAsync(() async {
        await intakes.addAll([
          intake(1, DateTime(2026, 6, 1, 8)),
          intake(2, DateTime(2026, 6, 10, 9, 15)),
          intake(
            3,
            DateTime(2026, 6, 8, 8),
            molecule: KnownMolecules.estradiol,
            route: AdministrationRoute.injection,
            ester: Ester.enanthate,
            dose: '5',
          ),
        ]);
        await schedules.add(MedicationSchedule(
          id: 1,
          name: 'Morning C',
          dose: mg('100'),
          scheduling: const DailySchedule(intakeTimes: [_eight]),
          startDate: _june(9),
          molecule: _vitamin,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        ));
        await states.skip(SkippedDose(
          scheduleId: 1,
          date: _june(9),
          time: _eight,
          reason: 'Travelling',
        ));
      });

  testWidgets('"Felt fine" answers the question once', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pumpAndSettle();
      expect(find.text('From Jun 5 to Jun 12'), findsOneWidget);

      await tapTwice(tester, 'feltFine');

      expect(symptoms.checks.single.feltFine, isTrue);
      expect(symptoms.checks.single.firstDay, _june(5));
      expect(find.text('Did you notice anything?'), findsNothing);
      expect(find.text('Felt fine • From Jun 5 to Jun 12'), findsOneWidget);
    });
  });

  testWidgets('a symptom answers the question and is saved once',
      (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pumpAndSettle();

      await tapKey(tester, 'noticedSomething');
      await tapKey(tester, 'word_nausea');
      await tapKey(tester, 'saveSymptom');
      expect(symptoms.isEmpty, isTrue);

      await tapKey(tester, 'pickDay_6_9');
      await tapKey(tester, 'pickDay_6_10');
      await tapKey(tester, 'pickDay_6_11');
      await tapKey(tester, 'pickDay_6_11');
      await tapKey(tester, 'pickDay_6_13');
      await tapKey(tester, 'beganEarlier');
      await tapKey(tester, 'impact_gotInTheWay');
      await tester.enterText(
          find.byKey(const ValueKey('symptomNote')), ' mornings ');
      await tapTwice(tester, 'saveSymptom');

      final symptom = symptoms.symptoms.single;
      expect(symptom.name, 'nausea');
      expect(symptom.days, [_june(9), _june(10)]);
      expect(symptom.beganEarlier, isTrue);
      expect(symptom.impact, SymptomImpact.gotInTheWay);
      expect(symptom.note, 'mornings');
      expect(symptom.checkId, symptoms.checks.single.id);
      expect(symptoms.checks.single.feltFine, isFalse);
      expect(find.byType(SymptomsPage), findsOneWidget);
      expect(find.text('Got in the way • Jun 9 – Jun 10 • Began earlier'),
          findsOneWidget);
    });
  });

  testWidgets('leaving the form leaves the question open', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pumpAndSettle();
      await tapKey(tester, 'noticedSomething');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(symptoms.isEmpty, isTrue);
      expect(find.text('Did you notice anything?'), findsOneWidget);
    });
  });

  testWidgets('the question comes while Home stays open', (tester) async {
    sized(tester);
    var time = DateTime(2026, 6, 13, 3, 59);
    await withClock(Clock(() => time), () async {
      await tester.runAsync(() => symptoms.answerFeltFine(SymptomCheck(
          person: yourself,
          firstDay: _june(1),
          lastDay: _june(6),
          feltFine: true)));
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pumpAndSettle();
      expect(find.text('Did you notice anything?'), findsNothing);

      time = DateTime(2026, 6, 13, 4, 1);
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();
      expect(find.text('From Jun 6 to Jun 13'), findsOneWidget);
    });
  });

  testWidgets('the question can be switched off', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const SymptomsPage()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'asksForSymptoms');
      await flushDb(tester);
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pumpAndSettle();

      expect(find.text('Did you notice anything?'), findsNothing);
      expect(find.byKey(const ValueKey('openSymptoms')), findsOneWidget);
    });
  });

  testWidgets('at two in the morning it is still the day before',
      (tester) async {
    sized(tester);
    await at(DateTime(2026, 6, 13, 2), () async {
      await tester.pumpWidget(wrap(const EditSymptomPage()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'word_headache');
      await tapKey(tester, 'pickDay_6_13');
      await tapKey(tester, 'pickDay_6_12');
      await tapTwice(tester, 'saveSymptom');

      expect(symptoms.symptoms.single.days, [_june(12)]);
    });
  });

  testWidgets('own words, any day, a guess', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const EditSymptomPage()));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('suspectedCompound')), findsNothing);

      await tapKey(tester, 'word_headache');
      await tester.enterText(
          find.byKey(const ValueKey('symptomOwnWords')), 'Cold hands ');
      await tapKey(tester, 'pickDay_6_8');
      await tapKey(tester, 'previousMonth');
      await tapKey(tester, 'pickDay_5_31');
      await tapKey(tester, 'suspectedCompound');
      await tester.tap(find.text('Estradiol').last);
      await tester.pumpAndSettle();
      await tapTwice(tester, 'saveSymptom');

      final symptom = symptoms.symptoms.single;
      expect(symptom.name, 'Cold hands');
      expect(symptom.days, [Date(year: 2026, month: 5, day: 31), _june(8)]);
      expect(symptom.compound, 'estradiol');
      expect(symptoms.checks, isEmpty);
    });
  });

  testWidgets('saving an untouched form changes nothing', (tester) async {
    sized(tester);
    final rows = [
      {
        'id': 1,
        'name': ' Cold hands ',
        'days': jsonEncode(['${_june(4)}', '${_june(3)}']),
        'beganEarlier': 1,
        'impact': 'noticed',
        'note': ' as written \n',
        'compound': 'something old',
        'checkId': null,
        'enteredAt': '2026-06-05T08:00:00.000Z',
      },
      {
        'id': 2,
        'name': 'Nausea',
        'days': '[]',
        'beganEarlier': 0,
        'impact': null,
        'note': '',
        'compound': null,
        'checkId': null,
        'enteredAt': '2026-06-05T08:00:00Z',
      },
    ];
    await at(now, () async {
      await tester.runAsync(() async {
        for (final row in rows) {
          await db.insert('nikki_symptoms', row);
        }
        await symptoms.fetchSymptoms();
      });
      for (final id in [1, 2]) {
        await tester.pumpWidget(
            wrap(EditSymptomPage(symptom: symptoms.symptomById(id))));
        await tester.pumpAndSettle();
        await tapTwice(tester, 'saveSymptom');
        await tester.pumpWidget(const SizedBox());
      }
      expect(
        await tester.runAsync(() => db.query('nikki_symptoms', orderBy: 'id')),
        rows,
      );
    });
  });

  testWidgets('a symptom shows what happened on its days', (tester) async {
    sized(tester);
    final handle = tester.ensureSemantics();
    await at(now, () async {
      await fill(tester);
      await tester.runAsync(() async {
        await ScheduleManager(schedules, states).change(
          states.regimenOf(schedules.schedules.single),
          status: RegimenStatus.paused,
          symptoms: 'Tired',
        );
        await symptoms.add(Symptom(
          id: 1,
          name: 'nausea',
          days: [_june(3), _june(9), _june(10), _june(12)],
          note: 'After breakfast',
          compound: 'vitamin c',
        ));
      });
      await tester.pumpWidget(wrap(const SymptomsPage()));
      await tester.pumpAndSettle();
      expect(find.text('Jun 12 • Entered with a change of Morning C'),
          findsOneWidget);
      await tapKey(tester, 'symptom_1');

      expect(
          find.textContaining('It says nothing about a cause.',
              findRichText: true),
          findsOneWidget);
      expect(find.textContaining('Your guess: Vitamin C'), findsOneWidget);
      expect(find.text('After breakfast'), findsOneWidget);
      expect(find.text('Nothing else entered for this day.'), findsOneWidget);
      expect(find.textContaining('Skipped • Travelling'), findsOneWidget);
      expect(find.text('9:15 AM'), findsOneWidget);
      expect(find.byKey(const ValueKey('taken_1')), findsNothing);
      expect(find.byKey(const ValueKey('taken_3')), findsNothing);
      expect(find.text('Tired'), findsOneWidget);
      expect(
        [
          for (final tile in tester.widgetList<Text>(
              find.textContaining(RegExp(r'^Estradiol: \d+ to \d+ pg/mL$'))))
            tile.data,
        ],
        hasLength(3),
      );
      await tester.tap(find.byKey(const ValueKey('estradiolOfDay')).first);
      await tester.pumpAndSettle();
      expect(find.byType(CurveNote), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tapKey(tester, 'editSymptom');
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tapKey(tester, 'deleteSymptom');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      await flushDb(tester);
      await tester.pumpAndSettle();
      expect(symptoms.symptoms, isEmpty);
      expect(find.byType(SymptomPage), findsNothing);
      expect(find.byType(SymptomsPage), findsOneWidget);
      expect(find.text('Tired'), findsOneWidget);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
    handle.dispose();
  });

  testWidgets('a wrong "Felt fine" can be taken back', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      final check = SymptomCheck(
          person: yourself,
          firstDay: _june(5),
          lastDay: _june(12),
          feltFine: true);
      await tester.runAsync(() => symptoms.answerFeltFine(check));
      await tester.pumpWidget(wrap(const SymptomsPage()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'check_${check.id}');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      await flushDb(tester);

      expect(symptoms.checks, isEmpty);
    });
  });

  testWidgets('a day says its date and whether it is chosen', (tester) async {
    sized(tester);
    final handle = tester.ensureSemantics();
    await at(now, () async {
      await tester.pumpWidget(wrap(const EditSymptomPage()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'pickDay_6_9');

      expect(
        tester.getSemantics(find.byKey(const ValueKey('pickDay_6_9'))),
        matchesSemantics(
          label: 'Tue, Jun 9',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('pickDay_6_13')))
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isFalse,
      );
    });
    handle.dispose();
  });

  testWidgets('words and impacts say whether they are chosen, by shape too',
      (tester) async {
    sized(tester);
    final handle = tester.ensureSemantics();
    await at(now, () async {
      await tester.pumpWidget(wrap(const EditSymptomPage()));
      await tester.pumpAndSettle();
      await tapKey(tester, 'word_nausea');
      await tapKey(tester, 'impact_gotInTheWay');

      for (final (key, label, isSelected) in [
        ('word_nausea', 'Nausea', true),
        ('word_vomiting', 'Vomiting', false),
        ('impact_gotInTheWay', 'Got in the way', true),
        ('impact_noticed', 'Noticed it', false),
      ]) {
        final chip = find.byKey(ValueKey(key));
        expect(
          tester.getSemantics(chip),
          matchesSemantics(
            label: label,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasSelectedState: true,
            isSelected: isSelected,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
          reason: key,
        );
        if (isSelected) {
          expect(tester.widget<ChoiceChip>(chip).showCheckmark, isNot(false));
          expect(find.descendant(of: chip, matching: find.byType(Icon)),
              findsNothing);
        }
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });
    handle.dispose();
  });

  testWidgets('a guess shows the new name of a renamed compound',
      (tester) async {
    sized(tester);
    await at(now, () async {
      await tester.runAsync(() async {
        final compound = Compound.fromMolecule(
            const Molecule(name: 'Evening mix', massUnit: 'mg'));
        await preferences.saveCompound(compound);
        await symptoms.add(Symptom(
          id: 1,
          name: 'nausea',
          days: [_june(9)],
          compound: compound.key,
        ));
        await preferences.saveCompound(compound.copyWith(name: 'Night mix'));
      });
      await tester.pumpWidget(wrap(const SymptomPage(1)));
      await tester.pumpAndSettle();

      expect(find.textContaining('Your guess: Night mix'), findsOneWidget);
    });
  });

  testWidgets('Home shows the newest entry, without any schedule too',
      (tester) async {
    sized(tester);
    await at(now, () async {
      await tester.runAsync(() => symptoms
          .add(Symptom(id: 1, name: 'nausea', days: [_june(3), _june(4)])));
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pumpAndSettle();
      expect(find.text('Nausea • Jun 4'), findsOneWidget);

      await tester.runAsync(() => symptoms.answerFeltFine(SymptomCheck(
          person: yourself,
          firstDay: _june(3),
          lastDay: _june(10),
          feltFine: true)));
      await tester.pumpAndSettle();
      expect(find.text('Felt fine • From Jun 3 to Jun 10'), findsOneWidget);

      await tester.runAsync(() =>
          symptoms.add(Symptom(id: 2, name: 'itching', days: [_june(10)])));
      await tester.pumpAndSettle();
      expect(find.text('Itching • Jun 10'), findsOneWidget);
    });
  });

  testWidgets('a restored diary brings its symptoms along', (tester) async {
    sized(tester);
    await at(now, () async {
      await fill(tester);
      await tester.pumpWidget(wrap(const Scaffold(body: HomePage())));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(HomePage));
      await tester.runAsync(() => context.reloadDiary(
            after: () => db.insert('nikki_symptoms',
                Symptom(name: 'nausea', days: [_june(4)]).toMap()),
          ));
      await tester.pumpAndSettle();

      expect(find.text('Nausea • Jun 4'), findsOneWidget);
    });
  });

  testWidgets('the estimate follows the blood tests, as on Levels',
      (tester) async {
    sized(tester);
    String estimate() => tester
        .widget<Text>(find.textContaining(RegExp(r'^Estradiol: \d+ to')))
        .data!;
    await at(now, () async {
      await fill(tester);
      await tester.runAsync(() =>
          symptoms.add(Symptom(id: 1, name: 'nausea', days: [_june(10)])));
      await tester.pumpWidget(wrap(const SymptomPage(1)));
      await tester.pumpAndSettle();
      final before = estimate();

      await tester.runAsync(() async {
        await preferences.setCalibrationEnabled(true);
        await bloodTests.add(BloodTest(
          dateTime: DateTime(2026, 6, 10, 9).toUtc(),
          timeZone: 'Europe/Paris',
          estradiolLevels:
              UnitValue(Decimal.fromInt(1000), EstradiolUnit.pg_mL),
        ));
      });
      await tester.pumpAndSettle();
      expect(estimate(), isNot(before));
    });
  });

  testWidgets('a day of another year says its year', (tester) async {
    sized(tester);
    await at(now, () async {
      await tester.runAsync(() => symptoms.add(Symptom(
            id: 1,
            name: 'nausea',
            days: [Date(year: 2025, month: 6, day: 9), _june(9)],
          )));
      await tester.pumpWidget(wrap(const SymptomPage(1)));
      await tester.pumpAndSettle();

      expect(find.text('Mon, Jun 9, 2025'), findsOneWidget);
      expect(find.text('Tue, Jun 9'), findsOneWidget);
    });
  });

  for (final (language, brightness) in [
    ('de', Brightness.light),
    ('de', Brightness.dark),
    ('en', Brightness.light),
    ('en', Brightness.dark),
  ]) {
    testWidgets(
        'everything fits in $language, ${brightness.name}, small, twice the '
        'text size', (tester) async {
      LocaleSettings.setLocaleRawSync(language);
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

      Set<String> brokenWords() => {
            for (final text
                in tester.allRenderObjects.whereType<RenderParagraph>())
              for (final word
                  in RegExp(r'[^\s/-]+').allMatches(text.text.toPlainText()))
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
          };

      final broken = <String>{};
      await at(now, () async {
        await fill(tester);
        await tester.runAsync(() => symptoms.add(Symptom(
              id: 1,
              name: 'moodSwings',
              days: [_june(3), _june(9), _june(10)],
              beganEarlier: true,
              impact: SymptomImpact.stoppedTheDay,
              compound: 'vitamin c',
              note: 'Nach dem Frühstück auf der langen Reise',
            )));
        final pages = <Widget>[
          const Scaffold(body: HomePage()),
          const SymptomsPage(),
          const SymptomPage(1),
          const EditSymptomPage(),
          EditSymptomPage(symptom: symptoms.symptoms.single),
        ];
        for (final page in pages) {
          for (final (width, textScale) in [
            (320.0, 1.0),
            (320.0, 2.0),
            (412.0, 2.0),
          ]) {
            sized(tester, Size(width, 6000));
            await tester.pumpWidget(wrap(
              page,
              textScale: textScale,
              brightness: brightness,
            ));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull,
                reason: '$page $width $textScale');
            broken.addAll([
              for (final word in brokenWords())
                '$word: ${page.runtimeType} $width $textScale',
            ]);
            await tester.pumpWidget(const SizedBox());
          }
        }
      });
      expect(broken, isEmpty);
    });
  }
}
