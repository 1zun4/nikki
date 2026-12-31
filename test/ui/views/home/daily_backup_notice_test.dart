import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/home_page.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../../diary.dart';
import '../../../fixtures.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  tzdata.initializeTimeZones();
  const channel = MethodChannel('net.ccbluex.nikki/backup_folder');
  late DailyBackup daily;
  late List<String> calls;

  Future<void> open(
    WidgetTester tester, {
    required bool isReachable,
    String folderName = 'Cloud',
    Size? size,
    double textScale = 1.0,
    AppLocale locale = AppLocale.en,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    calls = [];
    await initializeDateFormatting(locale.languageTag);
    LocaleSettings.setLocaleRawSync(locale.languageTag);
    addTearDown(() => LocaleSettings.setLocaleRawSync('en'));
    if (size != null) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }
    PackageInfo.setMockInitialValues(
        appName: 'Nikki',
        packageName: 'net.ccbluex.nikki',
        version: '0.2.0',
        buildNumber: '200',
        buildSignature: '');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      if (call.method == 'write' && !isReachable) {
        throw PlatformException(code: 'backup_folder');
      }
      return call.method == 'write' ? 'content://file' : null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    late PreferencesService preferences;
    late MedicationScheduleProvider schedules;
    late MedicationIntakeProvider intakes;
    late SupplyItemProvider supplies;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        'daily_backup_folder': 'content://folder',
        'daily_backup_folder_name': folderName,
      });
      preferences = await PreferencesService.init();
      final db = await AppDatabase.getInstance().database;
      await db.insert(
          'medication_schedules', aMedicationSchedule(id: 1).toMap());
      final lists = await db.providers(preferences);
      schedules = lists.schedules;
      intakes = lists.intakes;
      supplies = lists.supplies;
      daily = DailyBackup(BackupService(preferences));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: daily),
        ChangeNotifierProvider.value(value: schedules),
        ChangeNotifierProvider.value(value: intakes),
        ChangeNotifierProvider.value(value: supplies),
        ChangeNotifierProvider(create: (_) => TodayProvider()),
        ChangeNotifierProvider(create: (_) => IntakeTimeProvider(schedules)),
      ],
      child: MaterialApp(
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: themeMode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: HomePage()),
      ),
    ));
  }

  testWidgets('stays silent as long as the backup works', (tester) async {
    await open(tester, isReachable: true);

    expect(calls, ['write']);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(t.dailyBackupFailed), findsNothing);
  });

  testWidgets('names the folder and lets somebody choose it again',
      (tester) async {
    await open(tester, isReachable: false);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(t.dailyBackupFailedHint(folder: 'Cloud')), findsOneWidget);

    await tester.tap(find.text(t.dailyBackupFailed));
    await tester.pumpAndSettle();
    expect(find.text(t.dailyBackupHint), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chooseBackupFolder')));
    await tester.pumpAndSettle();
    expect(calls, ['write', 'pick']);
  });

  testWidgets('scrolls cleanly in landscape at 200% text in German dark mode',
      (tester) async {
    await open(
      tester,
      isReachable: false,
      folderName:
          'Nextcloud_Very_Long_Folder_Name_For_Daily_Diary_Backups_2026',
      size: const Size(568, 320),
      textScale: 2.0,
      locale: AppLocale.de,
      themeMode: ThemeMode.dark,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(HomePage)).height, greaterThan(0));
    expect(find.text(t.dailyBackupFailed), findsOneWidget);
  });
}
