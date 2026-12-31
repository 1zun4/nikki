import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('net.ccbluex.nikki/backup_folder');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Set<String> accessible;
  late Map<String, String> folder;
  late Map<String, String> byUri;
  late List<String> calls;
  late bool isReachable;
  late bool deleteFails;
  late int written;
  Completer<void>? writeStarted;
  Completer<void>? writeGate;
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
    final db = await AppDatabase.getInstance().database;
    await db.insert('medication_schedules', aMedicationSchedule(id: 1).toMap());
    folder = {'nikki_daily_of_another_phone.zip': '{}'};
    byUri = {};
    calls = [];
    accessible = {};
    isReachable = true;
    deleteFails = false;
    written = 0;
    writeStarted = null;
    writeGate = null;
    choice = {'uri': 'content://cloud/nikki', 'name': 'Nikki'};
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'pick':
          if (choice case {'uri': final uri}) accessible.add(uri);
          return choice;
        case 'release':
          if (!isReachable) throw PlatformException(code: 'backup_folder');
          accessible.remove(call.arguments);
        case 'write':
          if (writeStarted case final started? when !started.isCompleted) {
            started.complete();
          }
          if (writeGate case final gate?) await gate.future;
          final file = call.arguments as Map;
          if (!isReachable || !accessible.contains(file['folder'])) {
            throw PlatformException(code: 'backup_folder');
          }
          final name = file['name'] as String;
          final uri = 'content://cloud/nikki/${++written}/$name';
          folder[name] = utf8.decode(ZipDecoder()
              .decodeBytes(File(file['path'] as String).readAsBytesSync())
              .find('nikki.json')!
              .content);
          byUri[uri] = name;
          return uri;
        case 'delete':
          if (deleteFails) throw PlatformException(code: 'backup_folder');
          final name = byUri.remove(call.arguments);
          return name != null && folder.remove(name) != null;
      }
      return true;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<DailyBackup> open(int day, {int hour = 8}) =>
      withClock(Clock.fixed(DateTime(2026, 1, day, hour)), () async {
        final daily = DailyBackup(BackupService(preferences));
        await daily.running;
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
    final backup = jsonDecode(folder['nikki_daily_2026-01-01T09-00-00.zip']!);
    expect(backup['metadata']['app'], 'nikki');
  });

  test('leaves no copy in the cache, also when it failed', () async {
    Future<Iterable<File>> copies() async => (await getTemporaryDirectory())
        .listSync(recursive: true)
        .whereType<File>();

    await chooseFolder(1);
    expect(await copies(), isEmpty);
    isReachable = false;
    expect((await open(2)).hasFailed, isTrue);
    expect(await copies(), isEmpty);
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
    expect(written, 2);
  });

  test('also when Nikki was only in the background', () async {
    final daily = await chooseFolder(1);

    await withClock(Clock.fixed(DateTime(2026, 1, 2, 7)), () async {
      daily.didChangeAppLifecycleState(AppLifecycleState.resumed);
      daily.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await daily.running;
    });

    expect(folder, hasLength(3));
    expect(written, 2);
  });

  test('does not push out good backups when the diary is empty', () async {
    await chooseFolder(1);
    for (var day = 2; day <= 7; day++) {
      await open(day);
    }
    final before = Map<String, String>.from(folder);
    final db = await AppDatabase.getInstance().database;
    await db.delete('medication_schedules');

    for (var day = 8; day <= 14; day++) {
      final daily = await open(day);
      expect(daily.hasFailed, isFalse);
    }

    expect(folder, before);
  });

  test('writes a backup when only an invented diary table has entries',
      () async {
    final db = await AppDatabase.getInstance().database;
    await db.delete('medication_schedules');
    await db.execute(
        'CREATE TABLE nikki_weights(id INTEGER PRIMARY KEY, kg REAL NOT NULL)');
    await db.insert('nikki_weights', {'id': 1, 'kg': 62.5});

    final daily = await chooseFolder(1);

    expect(daily.isOn, isTrue);
    expect(daily.last, DateTime(2026, 1, 1, 9));
    expect(folder, contains('nikki_daily_2026-01-01T09-00-00.zip'));
  });

  test('does not fail or stall when an old backup cannot be deleted', () async {
    await chooseFolder(1);
    for (var day = 2; day <= 7; day++) {
      await open(day);
    }
    deleteFails = true;

    final day8 = await open(8);
    expect(day8.hasFailed, isFalse);
    expect(day8.last, DateTime(2026, 1, 8, 8));

    deleteFails = false;
    final day9 = await open(9);
    expect(day9.hasFailed, isFalse);
    expect(day9.last, DateTime(2026, 1, 9, 8));
  });

  test('choosing the same folder again keeps the list of backups', () async {
    await chooseFolder(1);
    for (var day = 2; day <= 7; day++) {
      await open(day);
    }

    await chooseFolder(8);

    expect(folder, hasLength(8));
  });

  test('waits for an in-flight write before giving up the folder', () async {
    final daily = await chooseFolder(1);
    writeStarted = Completer<void>();
    writeGate = Completer<void>();

    await withClock(Clock.fixed(DateTime(2026, 1, 2, 8)), () async {
      daily.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await writeStarted!.future;
      expect(daily.isWriting, isTrue);

      final stopping = daily.stop();
      await pumpEventQueue(times: 50);
      expect(calls, isNot(contains('release')));

      writeGate!.complete();
      await stopping;
    });

    expect(calls.last, 'release');
    expect(daily.isOn, isFalse);
  });

  test('disposing while a write runs does not throw', () async {
    final daily = await chooseFolder(1);
    writeStarted = Completer<void>();
    writeGate = Completer<void>();

    await withClock(Clock.fixed(DateTime(2026, 1, 2, 8)), () async {
      daily.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await writeStarted!.future;
      daily.dispose();
      writeGate!.complete();
      await daily.running;
    });
  });

  test('keeps the last seven of this phone', () async {
    await chooseFolder(1);
    for (var day = 2; day <= 9; day++) {
      await open(day);
    }

    expect(folder.keys, [
      'nikki_daily_of_another_phone.zip',
      for (var day = 3; day <= 9; day++)
        'nikki_daily_2026-01-0${day}T08-00-00.zip',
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
      await daily.running;
    });

    expect(daily.hasFailed, isFalse);
    expect(notified, isTrue);
    expect(folder, contains('nikki_daily_2026-01-02T09-00-00.zip'));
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

      await daily.running;

      expect(daily.isOn, isTrue);
      expect(notified, isTrue);
    });
  });
}
