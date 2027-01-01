import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/levels/levels_page/levels_page.dart';
import 'package:mona/ui/views/levels/overview_page/overview_page.dart';
import 'package:mona/ui/views/levels/overview_page/overview_rows_page.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../overview_diary.dart';

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 12, 12, 12);

  late Database db;
  late PreferencesService preferences;
  late List<SingleChildWidget> providers;
  late List<FactTopic> topics;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final fonts = '$flutter/bin/cache/artifacts/material_fonts';
    await (FontLoader('Roboto')
          ..addFont(File('$fonts/Roboto-Regular.ttf')
              .readAsBytes()
              .then(ByteData.sublistView)))
        .load();
    final icons = Platform.environment['ICON_FONT'];
    if (icons != null) {
      await (FontLoader(
              'packages/material_symbols_icons/MaterialSymbolsRounded')
            ..addFont(File(icons).readAsBytes().then(ByteData.sublistView)))
          .load();
    }
    topics = [
      for (final name in ['semaglutide', 'biotin'])
        FactTopicMapper.fromJson(
            File('assets/facts/$name.json').readAsStringSync()),
    ];
  });

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Paris'});
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Future<void> load() async {
    final lists = await db.providers(preferences);
    final states = ScheduleStateProvider(db: db);
    await states.fetchStates();
    final symptoms = SymptomProvider(db: db);
    await symptoms.fetchSymptoms();
    providers = [
      ChangeNotifierProvider<PreferencesService>.value(value: preferences),
      ChangeNotifierProvider<MedicationScheduleProvider>.value(
          value: lists.schedules),
      ChangeNotifierProvider<MedicationIntakeProvider>.value(
          value: lists.intakes),
      ChangeNotifierProvider<SupplyItemProvider>.value(value: lists.supplies),
      ChangeNotifierProvider<BloodTestProvider>.value(value: lists.bloodTests),
      ChangeNotifierProvider<MeasurementProvider>.value(
          value: lists.measurements),
      ChangeNotifierProvider<MealProvider>.value(value: lists.meals),
      ChangeNotifierProvider<ScheduleStateProvider>.value(value: states),
      ChangeNotifierProvider<SymptomProvider>.value(value: symptoms),
      ChangeNotifierProvider(create: (_) => FactProvider(topics: topics)),
      ChangeNotifierProvider(create: (_) => TodayProvider()),
    ];
  }

  Widget wrap(
    Widget child, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Locale locale = const Locale('en'),
  }) =>
      MultiProvider(
        key: UniqueKey(),
        providers: providers,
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

  void sized(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('draws every screen in both themes and languages',
      (tester) async {
    await withClock(Clock.fixed(now), () async {
      await tester.runAsync(() async {
        await fillDiary(db, now);
        await load();
      });
      final folder = Platform.environment['PICTURES'];
      for (final (name, language, brightness, size, textScale) in const [
        ('light_en_412', 'en', Brightness.light, Size(412, 1500), 1.0),
        ('dark_de_412', 'de', Brightness.dark, Size(412, 1500), 1.0),
        ('light_de_320', 'de', Brightness.light, Size(320, 1500), 1.0),
        ('dark_en_320_2', 'en', Brightness.dark, Size(320, 1800), 2.0),
        ('light_de_412_2', 'de', Brightness.light, Size(412, 1800), 2.0),
      ]) {
        LocaleSettings.setLocaleRawSync(language);
        sized(tester, size);
        for (final (screen, page) in <(String, Widget)>[
          ('overview', const OverviewPage()),
          ('rows', const OverviewRowsPage()),
          ('day', DayPage(Date(year: 2026, month: 12, day: 6))),
          ('levels', const Scaffold(body: LevelsPage())),
        ]) {
          final view = GlobalKey();
          await tester.pumpWidget(RepaintBoundary(
            key: view,
            child: wrap(
              page,
              textScale: textScale,
              brightness: brightness,
              locale: Locale(language),
            ),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$screen $name');
          if (folder == null) continue;
          await tester.runAsync(() async {
            final image = await (view.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: folder.endsWith('small') ? 1 : 2);
            final data = await image.toByteData(format: ImageByteFormat.png);
            await File('$folder/${screen}_$name.png')
                .writeAsBytes(data!.buffer.asUint8List());
          });
        }
      }
    });
  });
}
