import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/data/data_management.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// @agent gemini-4-neon
void main() {
  const channel = MethodChannel('net.ccbluex.nikki/backup_folder');

  testWidgets('lets somebody choose the folder again when daily backup failed',
      (tester) async {
    final calls = <String>[];
    PackageInfo.setMockInitialValues(
        appName: 'Nikki',
        packageName: 'net.ccbluex.nikki',
        version: '0.2.0',
        buildNumber: '200',
        buildSignature: '');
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
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        'daily_backup_folder': 'content://folder',
        'daily_backup_folder_name': 'Cloud',
      });
      preferences = await PreferencesService.init();
      daily = DailyBackup(BackupService(preferences));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: daily),
      ],
      child: const MaterialApp(
        home: Scaffold(body: DataManagement(showDailyBackup: true)),
      ),
    ));

    expect(find.text(t.dailyBackupFailed), findsOneWidget);
    expect(find.text(t.dailyBackupFailedHint(folder: 'Cloud')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dailyBackupRetryTile')));
    await tester.pumpAndSettle();
    expect(find.text(t.dailyBackupHint), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chooseBackupFolder')));
    await tester.pumpAndSettle();
    expect(calls, ['write', 'pick']);
  });
}
