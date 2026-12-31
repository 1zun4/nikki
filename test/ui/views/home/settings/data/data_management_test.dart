import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/providers/account_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/data/data_management.dart';
import 'package:mona/ui/views/home/settings/settings_page.dart';
import 'package:mona/ui/widgets/backup_folder_dialog.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../diary.dart';
import '../../../../../fixtures.dart';

/// @agent gemini-4-neon
void main() {
  const channel = MethodChannel('net.ccbluex.nikki/backup_folder');

  setUp(() {
    PackageInfo.setMockInitialValues(
        appName: 'Nikki',
        packageName: 'net.ccbluex.nikki',
        version: '0.2.0',
        buildNumber: '200',
        buildSignature: '');
  });

  testWidgets(
      'lets somebody choose the folder again when daily backup failed even with a prior backup',
      (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      if (call.method == 'write') {
        throw PlatformException(code: 'backup_folder');
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    late PreferencesService preferences;
    late DailyBackup daily;
    late MeasurementProvider measurements;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        'daily_backup_folder': 'content://folder',
        'daily_backup_folder_name': 'Cloud',
        'daily_backup_last':
            DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      });
      preferences = await PreferencesService.init();
      final db = await AppDatabase.getInstance().database;
      await db.insert(
          'medication_schedules', aMedicationSchedule(id: 1).toMap());
      measurements = (await db.providers(preferences)).measurements;
      daily = DailyBackup(BackupService(preferences));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: daily),
        ChangeNotifierProvider.value(value: measurements),
      ],
      child: const MaterialApp(
        home: Scaffold(body: DataManagement(showDailyBackup: true)),
      ),
    ));

    expect(daily.last, isNotNull);
    expect(daily.hasFailed, isTrue);
    expect(find.text(t.dailyBackupFailed), findsOneWidget);
    expect(find.text(t.dailyBackupFailedHint(folder: 'Cloud')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dailyBackupRetryTile')));
    await tester.pumpAndSettle();
    expect(find.text(t.dailyBackupHint), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chooseBackupFolder')));
    await tester.pumpAndSettle();
    expect(calls, ['write', 'pick']);
  });

  testWidgets('shows neutral saving state while first backup is writing',
      (tester) async {
    final writeGate = Completer<String>();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      if (call.method == 'write') return writeGate.future;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    late PreferencesService preferences;
    late DailyBackup daily;
    late MeasurementProvider measurements;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        'daily_backup_folder': 'content://folder',
        'daily_backup_folder_name': 'Cloud',
      });
      preferences = await PreferencesService.init();
      final db = await AppDatabase.getInstance().database;
      await db.insert(
          'medication_schedules', aMedicationSchedule(id: 1).toMap());
      measurements = (await db.providers(preferences)).measurements;
      daily = DailyBackup(BackupService(preferences));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: daily),
        ChangeNotifierProvider.value(value: measurements),
      ],
      child: const MaterialApp(
        home: Scaffold(body: DataManagement(showDailyBackup: true)),
      ),
    ));

    expect(find.text(t.dailyBackupSaving(folder: 'Cloud')), findsOneWidget);
    expect(find.text(t.dailyBackupFailed), findsNothing);
    expect(find.byKey(const ValueKey('dailyBackupRetryTile')), findsNothing);

    await tester.runAsync(() async {
      writeGate.complete('content://file');
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('In “Cloud”, last on'), findsOneWidget);
  });

  testWidgets(
      'cancel in folder dialog does not open picker and errors show snackbar',
      (tester) async {
    final calls = <String>[];
    var pickThrows = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      if (call.method == 'pick' && pickThrows) {
        throw PlatformException(code: 'backup_folder');
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    late PreferencesService preferences;
    late DailyBackup daily;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await PreferencesService.init();
      daily = DailyBackup(BackupService(preferences));
    });

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: daily),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showBackupFolderDialog(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.cancel));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);

    pickThrows = true;
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chooseBackupFolder')));
    await tester.pumpAndSettle();
    expect(calls, ['pick']);
    expect(find.text(t.dailyBackupFailed), findsOneWidget);
  });

  testWidgets('both dialogs scroll cleanly in landscape at 200% text',
      (tester) async {
    await initializeDateFormatting('de');
    tester.view.physicalSize = const Size(568, 320);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    LocaleSettings.setLocaleRawSync('de');
    addTearDown(() => LocaleSettings.setLocaleRawSync('en'));

    late PreferencesService preferences;
    late DailyBackup daily;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await PreferencesService.init();
      daily = DailyBackup(BackupService(preferences));
    });

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: daily),
      ],
      child: MaterialApp(
        darkTheme: ThemeData.dark(),
        themeMode: ThemeMode.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2.0)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => showBackupFolderDialog(context),
                  child: const Text('folder'),
                ),
                TextButton(
                  onPressed: () => Dialogs.confirmDeleteDialog(
                    context: context,
                    title: t.restoreQuestion,
                    content: t.restoreWarning(
                      date: DateFormat.yMMMd('de')
                          .add_jm()
                          .format(DateTime.utc(2026, 1, 5, 23, 30).toLocal()),
                    ),
                    confirm: t.restore,
                  ),
                  child: const Text('restore'),
                ),
              ],
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('folder'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(t.cancel));
    await tester.pumpAndSettle();

    await tester.tap(find.text('restore'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage switches reflect restored device settings',
      (tester) async {
    late PreferencesService preferences;
    late DailyBackup daily;
    late MedicationScheduleProvider schedules;
    late MeasurementProvider measurements;
    await tester.runAsync(() async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({'notifications_enabled': false});
      preferences = await PreferencesService.init();
      final db = await AppDatabase.getInstance().database;
      final lists = await db.providers(preferences);
      schedules = lists.schedules;
      measurements = lists.measurements;
      daily = DailyBackup(BackupService(preferences));
    });

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: daily),
        ChangeNotifierProvider.value(value: schedules),
        ChangeNotifierProvider.value(value: measurements),
        ChangeNotifierProvider(create: (_) => AccountProvider(preferences)),
      ],
      child: const MaterialApp(home: SettingsPage()),
    ));
    await tester.pumpAndSettle();

    SwitchListTile notificationSwitch() =>
        tester.widgetList<SwitchListTile>(find.byType(SwitchListTile)).first;
    expect(notificationSwitch().value, isFalse);

    await tester.runAsync(
        () => preferences.setDeviceSettings({'notifications_enabled': true}));
    await tester.pumpAndSettle();

    expect(notificationSwitch().value, isTrue);
  });
}
