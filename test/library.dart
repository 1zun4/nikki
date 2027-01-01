import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/course.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/course_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'diary.dart';

/// @agent claude-opus-5-6
List<FactTopic> factTopics() => [
      for (final file in Directory('assets/facts')
          .listSync()
          .whereType<File>()
          .sortedBy((it) => it.path))
        if (file.path.endsWith('.json'))
          FactTopicMapper.fromJson(file.readAsStringSync()),
    ];

/// @agent claude-opus-5-6
Course nikkisCourse() =>
    CourseMapper.fromJson(File(CourseProvider.asset).readAsStringSync());

/// @agent claude-opus-5-6
Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('en');
  await initializeDateFormatting('de');
  final flutter = Platform.environment['FLUTTER_ROOT'];
  Future<ByteData> read(String path) =>
      File(path).readAsBytes().then(ByteData.sublistView);
  await (FontLoader('Roboto')
        ..addFont(read(
            '$flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf')))
      .load();
  await (FontLoader('packages/material_symbols_icons/MaterialSymbolsRounded')
        ..addFont(rootBundle.load('packages/material_symbols_icons/lib/fonts/'
            'MaterialSymbolsRounded.ttf')))
      .load();
}

/// @agent claude-opus-5-6
class ReadersDiary {
  final Database db;
  final PreferencesService preferences;
  final MedicationScheduleProvider schedules;
  final MedicationIntakeProvider intakes;
  final SupplyItemProvider supplies;
  final BloodTestProvider bloodTests;
  final MeasurementProvider measurements;
  final MealProvider meals;
  final ScheduleStateProvider states;
  final FactProvider facts;

  ReadersDiary._(
      this.db,
      this.preferences,
      this.schedules,
      this.intakes,
      this.supplies,
      this.bloodTests,
      this.measurements,
      this.meals,
      this.states,
      this.facts);

  static Future<ReadersDiary> open(List<FactTopic> topics) async {
    tzdata.initializeTimeZones();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Paris'});
    SharedPreferences.setMockInitialValues({});
    final db = await AppDatabase.getInstance().database;
    final preferences = await PreferencesService.init();
    final lists = await db.providers(preferences);
    final states = ScheduleStateProvider(db: db);
    await states.fetchStates();
    return ReadersDiary._(
      db,
      preferences,
      lists.schedules,
      lists.intakes,
      lists.supplies,
      lists.bloodTests,
      lists.measurements,
      lists.meals,
      states,
      FactProvider(topics: topics),
    );
  }

  Future<void> schedule(int id, Molecule molecule) => schedules.add(
        MedicationSchedule(
          id: id,
          name: 'Plan $id',
          dose: Decimal.one,
          molecule: molecule,
          administrationRoute: AdministrationRoute.injection,
          dosingBasis: DosingBasis.mass,
          scheduling: const WeeklySchedule(daysOfWeek: [1]),
        ),
      );

  Future<void> supply(int id, Molecule molecule) => supplies.add(
        MedicationSupplyItem(
          id: id,
          name: 'Box $id',
          totalDose: Decimal.ten,
          dosePerUnit: Decimal.one,
          molecule: molecule,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        ),
      );

  Future<void> intake(int id, Molecule molecule, {Ester? ester}) => intakes.add(
        MedicationIntake(
          id: id,
          takenDateTime:
              DateTime.now().toUtc().subtract(const Duration(days: 1)),
          takenTimeZone: 'Europe/Paris',
          takenDose: Decimal.one,
          molecule: molecule,
          ester: ester,
          administrationRoute: AdministrationRoute.injection,
          dosingBasis: DosingBasis.mass,
        ),
      );

  Widget wrap(
    Widget child, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Locale locale = const Locale('en'),
    Course? course,
    PreferencesService? preferences,
    List<SingleChildWidget> more = const [],
  }) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences ?? this.preferences),
          ChangeNotifierProvider.value(value: schedules),
          ChangeNotifierProvider.value(value: intakes),
          ChangeNotifierProvider.value(value: supplies),
          ChangeNotifierProvider.value(value: bloodTests),
          ChangeNotifierProvider.value(value: states),
          ChangeNotifierProvider.value(value: facts),
          ChangeNotifierProvider(
              create: (_) => CourseProvider(course: course ?? nikkisCourse())),
          ChangeNotifierProvider(create: (_) => TodayProvider()),
          ...more,
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            fontFamily: 'Roboto',
            colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.pink, brightness: brightness),
          ),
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
}

/// @agent claude-opus-5-6
extension Reading on WidgetTester {
  void sized([Size size = const Size(412, 2600)]) {
    view.physicalSize = size;
    view.devicePixelRatio = 1;
    addTearDown(view.reset);
  }

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await pump(const Duration(milliseconds: 100));
    }
    await pumpAndSettle();
  }

  Future<void> tapShown(Finder finder) async {
    await ensureVisible(finder.last);
    await pumpAndSettle();
    await tap(finder.last);
    await settle();
  }

  Future<void> takePicture(GlobalKey screen, String name) async {
    final folder = Platform.environment['PICTURES'];
    if (folder == null) return;
    await runAsync(() async {
      final image = await (screen.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage();
      final png = await image.toByteData(format: ImageByteFormat.png);
      File('$folder/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }
}
