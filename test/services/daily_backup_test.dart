import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('net.ccbluex.nikki/backup_folder');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Set<String> accessible;
  late Map<String, String> folder;
  late List<String> calls;
  late bool isReachable;
  late Map<String, String>? choice;
  late PreferencesService preferences;

  setUp(() async {
    PackageInfo.setMockInitialValues(
        appName: 'Nikki',
        packageName: 'net.ccbluex.nikki',
        version: '0.2.0',
        buildNumber: '200',
        buildSignature: '');
    SharedPreferences.setMockInitialValues({});
    preferences = await PreferencesService.init();
    folder = {'nikki_daily_of_another_phone.json': '{}'};
    calls = [];
    accessible = {};
    isReachable = true;
    choice = {'uri': 'content://cloud/nikki', 'name': 'Nikki'};
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'pick':
          if (choice case {'uri': final uri}) accessible.add(uri);
          return choice;
        case 'release':
          accessible.remove(call.arguments);
        case 'write':
          final file = call.arguments as Map;
          if (!isReachable || !accessible.contains(file['folder'])) {
            throw PlatformException(code: 'backup_folder');
          }
          folder[file['name'] as String] = file['content'] as String;
          return file['name'];
        case 'delete':
          return folder.remove(call.arguments) != null;
      }
      return true;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<DailyBackup> open(int day, {int hour = 8}) =>
      withClock(Clock.fixed(DateTime(2026, 1, day, hour)), () async {
        final daily = DailyBackup(BackupService(preferences));
        await pumpEventQueue(times: 200);
        return daily;
      });

  Future<DailyBackup> chooseFolder(int day) async {
    final daily = await open(day);
    await withClock(Clock.fixed(DateTime(2026, 1, day, 9)), daily.chooseFolder);
    return daily;
  }

  test('does nothing until a folder is chosen', () async {
    final daily = await open(1);

    expect(daily.isOn, isFalse);
    expect(calls, isEmpty);
  });

  test('writes the first backup as soon as the folder is chosen', () async {
    final daily = await chooseFolder(1);

    expect(daily.isOn, isTrue);
    expect(daily.folderName, 'Nikki');
    expect(daily.last, DateTime(2026, 1, 1, 9));
    final backup = jsonDecode(folder['nikki_daily_2026-01-01T09-00-00.json']!);
    expect(backup['metadata']['app'], 'nikki');
  });

  test('changes nothing when the choice is cancelled', () async {
    await chooseFolder(1);
    choice = null;

    final daily = await chooseFolder(1);

    expect(daily.isOn, isTrue);
    expect(folder, hasLength(2));
  });

  test('writes once a day', () async {
    await chooseFolder(1);
    await open(1, hour: 23);
    expect(folder, hasLength(2));

    await open(2, hour: 7);
    expect(folder, hasLength(3));
  });

  test('also when Nikki was only in the background', () async {
    final daily = await chooseFolder(1);

    await withClock(Clock.fixed(DateTime(2026, 1, 2, 7)), () async {
      daily.didChangeAppLifecycleState(AppLifecycleState.resumed);
      daily.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await pumpEventQueue(times: 200);
    });

    expect(folder, hasLength(3));
  });

  test('keeps the last seven of this phone', () async {
    await chooseFolder(1);
    for (var day = 2; day <= 9; day++) {
      await open(day);
    }

    expect(folder.keys, [
      'nikki_daily_of_another_phone.json',
      for (var day = 3; day <= 9; day++)
        'nikki_daily_2026-01-0${day}T08-00-00.json',
    ]);
  });

  test('goes on when somebody deleted a backup', () async {
    await chooseFolder(1);
    folder.clear();
    for (var day = 2; day <= 9; day++) {
      expect((await open(day)).hasFailed, isFalse);
    }

    expect(folder, hasLength(7));
  });

  test('says when it failed and tries again', () async {
    await chooseFolder(1);
    isReachable = false;

    final daily = await open(2);
    expect(daily.hasFailed, isTrue);
    expect(daily.last, DateTime(2026, 1, 1, 9));

    isReachable = true;
    var notified = false;
    daily.addListener(() => notified = true);
    await withClock(Clock.fixed(DateTime(2026, 1, 2, 9)), () async {
      daily.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await pumpEventQueue(times: 200);
    });

    expect(daily.hasFailed, isFalse);
    expect(notified, isTrue);
    expect(folder, contains('nikki_daily_2026-01-02T09-00-00.json'));
  });

  test('works again when the same folder is chosen again', () async {
    await chooseFolder(1);
    isReachable = false;
    expect((await open(2)).hasFailed, isTrue);

    isReachable = true;
    final daily = await chooseFolder(2);

    expect(daily.hasFailed, isFalse);
    expect(daily.last, DateTime(2026, 1, 2, 9));
    expect(calls, isNot(contains('release')));
  });

  test('gives up the old folder for another one', () async {
    await chooseFolder(1);
    choice = {'uri': 'content://phone/backups', 'name': 'Backups'};

    final daily = await chooseFolder(2);

    expect(daily.folderName, 'Backups');
    expect(accessible, {'content://phone/backups'});
  });

  test('can be switched off, and the backups stay', () async {
    final daily = await chooseFolder(1);

    await daily.stop();

    expect(calls.last, 'release');
    expect(daily.isOn, isFalse);
    expect((await open(2)).isOn, isFalse);
    expect(folder, hasLength(2));
  });

  test('can be switched off when the folder is gone', () async {
    final daily = await chooseFolder(1);
    isReachable = false;

    await daily.stop();

    expect(daily.isOn, isFalse);
  });

  test('notifies listeners after loading when already backed up today',
      () async {
    await chooseFolder(1);

    await withClock(Clock.fixed(DateTime(2026, 1, 1, 20)), () async {
      final daily = DailyBackup(BackupService(preferences));
      var notified = false;
      daily.addListener(() => notified = true);
      expect(daily.isOn, isFalse);

      await pumpEventQueue(times: 200);

      expect(daily.isOn, isTrue);
      expect(notified, isTrue);
    });
  });
}
