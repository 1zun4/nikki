import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/daily_backup_notice.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// @agent claude-opus-5-6
void main() {
  const channel = MethodChannel('net.ccbluex.nikki/backup_folder');
  late DailyBackup daily;
  late List<String> calls;

  Future<void> open(WidgetTester tester, {required bool isReachable}) async {
    calls = [];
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

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        'daily_backup_folder': 'content://folder',
        'daily_backup_folder_name': 'Cloud',
      });
      daily = DailyBackup(BackupService(await PreferencesService.init()));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: daily,
      child: const MaterialApp(
        home: Scaffold(body: DailyBackupNotice(child: Text('Home'))),
      ),
    ));
  }

  testWidgets('stays silent as long as the backup works', (tester) async {
    await open(tester, isReachable: true);

    expect(calls, ['write']);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text(t.dailyBackupFailed), findsNothing);
  });

  testWidgets('names the folder and lets somebody choose it again',
      (tester) async {
    await open(tester, isReachable: false);

    expect(find.text('Home'), findsOneWidget);
    expect(find.text(t.dailyBackupFailedHint(folder: 'Cloud')), findsOneWidget);

    await tester.tap(find.text(t.dailyBackupFailed));
    await tester.pumpAndSettle();
    expect(find.text(t.dailyBackupHint), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chooseBackupFolder')));
    await tester.pumpAndSettle();
    expect(calls, ['write', 'pick']);
  });
}
