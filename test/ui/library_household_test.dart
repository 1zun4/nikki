import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/app.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/course_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/theme/app_theme_controller.dart';
import 'package:mona/ui/views/course/lesson_page.dart';
import 'package:mona/ui/views/household/people_stack.dart';
import 'package:mona/ui/views/library/compound_page.dart';
import 'package:mona/ui/views/library/library_page.dart';
import 'package:mona/ui/views/main_page.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart';

import '../library.dart';
import '../services/notification_service_test.dart'
    show FakeFlutterLocalNotificationsPlugin;

MedicationSchedule _weekly(int id, String name, String medicine) =>
    MedicationSchedule(
      id: id,
      name: name,
      dose: Decimal.one,
      molecule: Molecule(name: medicine, massUnit: 'mg'),
      administrationRoute: AdministrationRoute.injection,
      dosingBasis: DosingBasis.mass,
      scheduling: const WeeklySchedule(daysOfWeek: [1]),
    );

/// @agent claude-opus-5-6
void main() {
  late Household household;
  late int alex;
  final topics = factTopics();
  final course = nikkisCourse();

  setUpAll(loadFonts);

  setUp(() {
    initializeTimeZones();
    LocaleSettings.setLocaleRawSync('en');
    final create = NotificationService.createPlugin;
    NotificationService.createPlugin = FakeFlutterLocalNotificationsPlugin.new;
    addTearDown(() => NotificationService.createPlugin = create);
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Nikki',
      packageName: 'net.ccbluex.nikki',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Paris'});
  });

  Finder key(String name) => find.byKey(ValueKey(name));

  NavigatorState navigator(WidgetTester tester) => tester
      .state<PeopleStackState>(find.byType(PeopleStack))
      .navigatorOf(household.shown.person)!;

  Future<void> open(WidgetTester tester, Widget page) async {
    navigator(tester).push(MaterialPageRoute<void>(builder: (_) => page));
    await tester.settle();
  }

  Future<void> launch(WidgetTester tester) async {
    tester.sized(const Size(412, 4000));
    final preferences = (await tester.runAsync(() async {
      final preferences = await PreferencesService.init();
      household = await Household.open(preferences);
      await household.yours.schedules.add(_weekly(1, 'Mine', 'Semaglutide'));
      alex = await household.add('Alex');
      await household
          .diaryOf(alex)!
          .schedules
          .add(_weekly(2, 'Theirs', 'Tirzepatide'));
      await household.settled();
      return preferences;
    }))!;
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: household),
        ChangeNotifierProvider(create: (_) => ReminderNotesState()),
        ChangeNotifierProvider(
            create: (_) =>
                LinkedAppProvider(onStored: () async {}, apps: const [])),
        ChangeNotifierProvider(create: (_) => FactProvider(topics: topics)),
        ChangeNotifierProvider(create: (_) => CourseProvider(course: course)),
        ChangeNotifierProvider(create: (_) => AppThemeProvider(preferences)),
        ChangeNotifierProvider(create: (_) => LocaleProvider(preferences)),
        ChangeNotifierProvider(
            create: (_) => DailyBackup(BackupService(preferences))),
      ],
      child: const MonaApp(),
    ));
    await tester.settle();
  }

  Future<void> switchTo(WidgetTester tester, int person) async {
    household.show(person);
    await tester.settle();
  }

  testWidgets('everybody has a library and a course of their own',
      (tester) async {
    await launch(tester);
    await open(tester, const LibraryPage());
    expect(key('compound_semaglutide'), findsOneWidget);
    expect(key('compound_tirzepatide'), findsNothing);
    await tester.tapShown(key('compound_semaglutide'));
    expect(key('librarySchedule_1'), findsOneWidget);

    await switchTo(tester, alex);
    expect(find.byType(MainPage), findsOneWidget);
    expect(find.byType(CompoundPage), findsNothing);
    await open(tester, const LibraryPage());
    expect(key('compound_semaglutide'), findsNothing);
    expect(key('compound_tirzepatide'), findsOneWidget);
    await open(tester, LessonPage(course.lessons.first));
    await tester.tapShown(key('lessonMarkDone'));

    await switchTo(tester, yourself);
    expect(find.byType(CompoundPage), findsOneWidget);
    expect(key('librarySchedule_1'), findsOneWidget);
    expect(household.yours.preferences.doneLessons, isEmpty);
    expect(household.diaryOf(alex)!.preferences.doneLessons,
        {course.lessons.first.id});
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('archiving closes the open pages and keeps the progress',
      (tester) async {
    await launch(tester);
    await switchTo(tester, alex);
    await open(tester, LessonPage(course.lessons.first));
    await tester.tapShown(key('lessonMarkDone'));

    await tester.runAsync(() => household.archive(alex));
    await tester.settle();
    expect(tester.takeException(), isNull);
    expect(household.shown.person, yourself);
    expect(find.byType(LessonPage), findsNothing);

    await tester.runAsync(() => household.restore(alex));
    await switchTo(tester, alex);
    expect(find.byType(LessonPage), findsNothing);
    expect(household.shown.preferences.doneLessons, {course.lessons.first.id});
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an open library follows a restored diary', (tester) async {
    await launch(tester);
    await open(tester, const LibraryPage());
    await tester.runAsync(() async {
      await household.yours.supplies.add(MedicationSupplyItem(
        id: 11,
        name: 'Box',
        totalDose: Decimal.ten,
        dosePerUnit: Decimal.one,
        molecule: const Molecule(name: 'Retatrutide', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
      ));
      await household.reload();
      await household.settled();
    });
    await tester.settle();
    expect(key('compound_retatrutide'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('body values are offered to nobody else', (tester) async {
    await launch(tester);
    final weight = course.lessonById('weight')!;
    await open(tester, LessonPage(weight));
    expect(key('place_measurements'), findsOneWidget);
    await switchTo(tester, alex);
    await open(tester, LessonPage(weight));
    expect(key('place_measurements'), findsNothing);
    expect(find.text(weight.sections.last.question!.en), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
