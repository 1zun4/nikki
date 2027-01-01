import 'dart:async';
import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/locale_provider.dart';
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
import '../../../../../photos.dart';

/// @agent claude-opus-5-6
class _Picker extends FileSelectorPlatform {
  final String path;

  _Picker(this.path);

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async =>
      XFile(path);
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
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
      await daily.running;
    });

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: daily),
        ChangeNotifierProvider.value(value: measurements),
      ],
      child: const MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: DataManagement(showDailyBackup: true))),
      ),
    ));

    expect(daily.last, isNotNull);
    expect(daily.hasFailed, isTrue);
    expect(find.text(t.dailyBackupFailed), findsOneWidget);
    expect(find.text(t.dailyBackupFailedHint(folder: 'Cloud')), findsOneWidget);

    await tester
        .ensureVisible(find.byKey(const ValueKey('dailyBackupRetryTile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dailyBackupRetryTile')));
    await tester.pumpAndSettle();
    expect(find.text(t.dailyBackupHint), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chooseBackupFolder')));
    await tester.pumpAndSettle();
    expect(calls, ['write', 'pick']);
  });

  testWidgets('shows neutral saving state while first backup is writing',
      (tester) async {
    late Completer<void> isWriting;
    late Completer<String> writeGate;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      if (call.method != 'write') return null;
      isWriting.complete();
      return writeGate.future;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    late PreferencesService preferences;
    late DailyBackup daily;
    late MeasurementProvider measurements;
    await tester.runAsync(() async {
      isWriting = Completer();
      writeGate = Completer();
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
      await isWriting.future;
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
      await daily.running;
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

  for (final choice in [
    'chooseBesides',
    'restoreWithoutFiles',
    'daily',
    'switched off',
  ]) {
    final isOff = choice == 'switched off';
    testWidgets('photos beside a backup are looked for: $choice',
        (tester) async {
      final folder = Directory.systemTemp.createTempSync('chosen');
      addTearDown(() => folder.deleteSync(recursive: true));
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'pick':
            return {'uri': folder.path, 'name': 'Cloud'};
          case 'write':
            final file = call.arguments as Map;
            final to = '${folder.path}/${file['name']}';
            File(file['path'] as String).copySync(to);
            return to;
          case 'list':
            return [
              for (final file in folder.listSync())
                {'uri': file.path, 'name': file.uri.pathSegments.last},
            ];
          case 'read':
            final file = call.arguments as Map;
            File(file['uri'] as String).copySync(file['path'] as String);
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      await initializeDateFormatting('en');

      late PreferencesService preferences;
      late DailyBackup daily;
      late PhotoProvider photos;
      late MeasurementProvider measurements;
      late dynamic lists;
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        preferences = await PreferencesService.init();
        final db = await AppDatabase.getInstance().database;
        await db.insert(
            'medication_schedules', aMedicationSchedule(id: 1).toMap());
        lists = await db.providers(preferences);
        measurements = lists.measurements as MeasurementProvider;
        photos = PhotoProvider(db: db);
        await photos.fetchPhotos();
        await preferences.setPhotosInBackups(!isOff);
        await photos.add(aPhoto(1, 3), path: aPickedPhoto().path);
        daily = DailyBackup(BackupService(preferences));
        await daily.running;
        await daily.chooseFolder();
        if (choice != 'daily') await daily.stop();
        if (!isOff) await photos.deleteAll();
      });
      calls.clear();
      final backup =
          folder.listSync().firstWhere((it) => it.path.endsWith('.zip')).path;
      FileSelectorPlatform.instance = _Picker(backup);

      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: daily),
          ChangeNotifierProvider.value(value: photos),
          ChangeNotifierProvider.value(value: measurements),
          ChangeNotifierProvider.value(
              value: lists.schedules as MedicationScheduleProvider),
          ChangeNotifierProvider.value(
              value: lists.intakes as MedicationIntakeProvider),
          ChangeNotifierProvider.value(
              value: lists.supplies as SupplyItemProvider),
          ChangeNotifierProvider.value(
              value: lists.bloodTests as BloodTestProvider),
          ChangeNotifierProvider.value(value: lists.meals as MealProvider),
          ChangeNotifierProvider(create: (_) => LocaleProvider(preferences)),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DataManagement(showDailyBackup: true)),
        ),
      ));
      Future<void> flush(Finder shows) async {
        for (var i = 0; i < 400 && !tester.any(shows); i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 5)));
          await tester.pump(const Duration(milliseconds: 20));
        }
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
      }

      final confirm = find.byKey(const ValueKey('confirmDeleteConfirmButton'));
      await tester.tap(find.byKey(const ValueKey('restoreTile')));
      await flush(confirm);
      expect(find.textContaining(t.restoreKeepsPhotos),
          isOff ? findsOneWidget : findsNothing);
      await tester.tap(confirm);
      if (choice != 'daily' && !isOff) {
        await flush(find.byKey(ValueKey(choice)));
        expect(find.text(t.besidesHint(count: 1)), findsOneWidget);
        await tester.tap(find.byKey(ValueKey(choice)));
      }
      await flush(find.byType(SnackBar));

      final comesBack = choice != 'restoreWithoutFiles';
      expect(photos.photos, hasLength(1));
      expect(photos.fileOf(photos.photos.single)?.existsSync() ?? false,
          comesBack);
      expect(
          find.text(comesBack ? t.restoreDone : t.filesNotRestored(count: 1)),
          findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(calls.contains('release'), choice == 'chooseBesides');
      expect(File(backup).existsSync(), isTrue);
    });
  }

  testWidgets('SettingsPage switches reflect restored device settings',
      (tester) async {
    late PreferencesService preferences;
    late DailyBackup daily;
    late MedicationScheduleProvider schedules;
    late MeasurementProvider measurements;
    await tester.runAsync(() async {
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
