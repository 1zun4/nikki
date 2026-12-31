import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/services/linked_apps/mi_fit.dart';
import 'package:mona/services/linked_apps/yazio.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../diary.dart';
import '../../services/linked_apps/fake_apps.dart';

/// @agent claude-opus-5-6
class _BrokenStorage extends Fake implements FlutterSecureStorage {
  final bool canWrite;
  final deleted = <String>[];
  final written = <String, String?>{};

  _BrokenStorage({required this.canWrite});

  @override
  Future<String?> read(
          {required String key,
          AppleOptions? iOptions,
          AndroidOptions? aOptions,
          LinuxOptions? lOptions,
          WebOptions? webOptions,
          AppleOptions? mOptions,
          WindowsOptions? wOptions}) async =>
      throw PlatformException(code: 'BadPaddingException');

  @override
  Future<void> write(
      {required String key,
      required String? value,
      AppleOptions? iOptions,
      AndroidOptions? aOptions,
      LinuxOptions? lOptions,
      WebOptions? webOptions,
      AppleOptions? mOptions,
      WindowsOptions? wOptions}) async {
    if (!canWrite) throw PlatformException(code: 'BadPaddingException');
    written[key] = value;
  }

  @override
  Future<void> delete(
          {required String key,
          AppleOptions? iOptions,
          AndroidOptions? aOptions,
          LinuxOptions? lOptions,
          WebOptions? webOptions,
          AppleOptions? mOptions,
          WindowsOptions? wOptions}) async =>
      deleted.add(key);
}

/// @agent claude-opus-5-6
void main() {
  late FakeApps fake;
  late Database db;
  late PreferencesService preferences;
  var now = DateTime(2026, 6, 3, 20);
  var stored = 0;

  setUp(() async {
    now = DateTime(2026, 6, 3, 20);
    stored = 0;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
        appName: 'Nikki',
        packageName: 'net.ccbluex.nikki',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '');
    fake = await FakeApps.start();
    addTearDown(fake.stop);
    fake
      ..weighIns = [weighIn(DateTime(2026, 6, 2, 7), 74.4)]
      ..eaten = [eatenDay('2026-06-02', 1800)]
      ..diary = {
        '2026-06-02': {
          'products': [eatenProduct('b', 'oats', 60)],
        },
      };
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
  });

  Future<T> at<T>(Future<T> Function() run) => withClock(Clock(() => now), run);

  LinkedAppProvider open({FlutterSecureStorage storage = secureStorage}) {
    final provider = LinkedAppProvider(
      onStored: () async => stored++,
      storage: storage,
      apps: [
        MiFit(account: fake.address, login: fake.address, data: fake.address),
        Yazio(address: fake.address),
      ],
    );
    addTearDown(provider.dispose);
    return provider;
  }

  Future<bool> signIn(LinkedAppProvider provider, AppLink link,
          {String user = 'me@example.org'}) =>
      provider.signIn(link, user, fake.password,
          askCode: (_, {required again}) async => fake.codeWanted);

  Future<LinkedAppProvider> signedIn() async {
    final provider = open();
    for (final link in provider.links) {
      await signIn(provider, link);
      await provider.sync(link);
    }
    return provider;
  }

  test('no token and no password is in diary, preferences, backup or log',
      () async {
    final log = StringBuffer();
    fake.codeWanted = '987123';
    await runZoned(
      () => at(() async {
        final provider = await signedIn();
        fake.rejectTokens();
        await provider.syncAll();
        fake
          ..rejectTokens()
          ..knowsXiaomiPass = false
          ..knowsRefresh = false;
        await provider.syncAll();
        expect([for (final link in provider.links) link.problem],
            [AppProblem.signedOut, AppProblem.signedOut]);
      }),
      zoneSpecification:
          ZoneSpecification(print: (_, __, ___, line) => log.writeln(line)),
    );
    expect(await db.measurements(), hasLength(6));

    final saved = await secureStorage.readAll();
    expect('$saved', contains('pass-token-secret'));
    expect('$saved', isNot(contains(fake.password)));

    final prefs = await SharedPreferences.getInstance();
    final places = {
      'diary': jsonEncode(await db.dump()),
      'preferences':
          [for (final key in prefs.getKeys()) prefs.get(key)].join('\n'),
      'backup': await BackupService(preferences).backupJson(),
      'log': '$log',
    };
    expect(fake.secrets, hasLength(greaterThan(8)));
    for (final MapEntry(key: place, value: text) in places.entries) {
      for (final secret in {...fake.secrets, 'me@example.org', '987123'}) {
        expect(text, isNot(contains(secret)), reason: '$secret in $place');
      }
    }
  });

  test(
      'opening syncs at most every four hours',
      () => at(() async {
            await signedIn();
            fake.asked.clear();

            now = DateTime(2026, 6, 3, 23, 59);
            await open().syncIfDue();
            expect(fake.asked, isEmpty);

            now = DateTime(2026, 6, 4, 0, 1);
            final provider = open();
            await provider.syncIfDue();
            expect(fake.count('weightRecords'), 1);
            expect(fake.count('nutrients-daily'), 1);
            expect(provider.links.first.user, 'me@example.org');
            expect(provider.links.first.lastSync, now);
          }));

  test(
      'without a connection the next opening tries again',
      () => at(() async {
            await signedIn();
            now = DateTime(2026, 6, 4, 9);
            await fake.stop();
            final provider = open();
            await provider.syncIfDue();
            expect(provider.links.first.problem, AppProblem.unreachable);
            expect(provider.links.first.lastSync, DateTime(2026, 6, 3, 20));
            expect(await db.measurements(), hasLength(6));
            final again = open();
            await again.syncIfDue();
            expect(again.links.first.problem, AppProblem.unreachable);
          }));

  test(
      'syncing at the same time is one sync',
      () => at(() async {
            final provider = await signedIn();
            fake.asked.clear();
            await Future.wait([
              provider.syncAll(),
              provider.syncAll(),
              provider.sync(provider.links.first),
            ]);
            expect(fake.count('weightRecords'), 1);
            expect(fake.count('nutrients-daily'), 1);
          }));

  test(
      'signing out keeps or deletes, and typed values always stay',
      () => at(() async {
            final provider = await signedIn();
            final weight = (await db.measurements())
                .values
                .firstWhere((m) => m.source == 'scale');
            await db.measurementRepository.update(
                weight.copyWith(value: 74, source: 'manual'), weight.id);

            await provider.signOut(provider.links.last, withData: false);
            expect(await db.measurements(), hasLength(6));
            expect(await secureStorage.read(key: 'yazio'), isNull);
            expect(provider.links.last.isSignedIn, isFalse);

            await signIn(provider, provider.links.last);
            await provider.sync(provider.links.last);
            await provider.signOut(provider.links.last, withData: true);
            await provider.signOut(provider.links.first, withData: true);
            expect((await db.measurements()).values.single.value, 74);
            expect(await db.query('nikki_meals'), isEmpty);
            expect(await secureStorage.readAll(), isEmpty);
          }));

  test(
      'signing out in the middle of a sync stores nothing afterwards',
      () => at(() async {
            final provider = await signedIn();
            final yazio = provider.links.last;
            fake.eaten = [
              for (var day = 1; day < 9; day++) eatenDay('2026-05-0$day', 1900),
            ];
            final reached = Completer<void>();
            final goOn = Completer<void>();
            fake.onRequest = (path) async {
              if (!path.contains('consumed-items?')) return;
              if (!reached.isCompleted) reached.complete();
              await goOn.future;
            };
            final running = provider.sync(yazio);
            await reached.future;
            final signedOut = provider.signOut(yazio, withData: true);
            goOn.complete();
            await Future.wait([running, signedOut]);
            expect(fake.count('consumed-items?date=2026-05'), 0);
            expect(await db.query('nikki_meals'), isEmpty);
            expect(await secureStorage.read(key: 'yazio'), isNull);
          }));

  test(
      'signing out does not wait for the pages Mi Fit still has',
      () => at(() async {
            final provider = await signedIn();
            final miFit = provider.links.first;
            fake
              ..pageSize = 1
              ..weighIns = [
                for (var day = 9; day > 0; day--)
                  weighIn(DateTime(2026, 5, day), 70 + day),
              ]
              ..asked.clear();
            final reached = Completer<void>();
            final goOn = Completer<void>();
            fake.onRequest = (_) async {
              if (!reached.isCompleted) reached.complete();
              await goOn.future;
            };
            final running = provider.sync(miFit);
            await reached.future;
            final signedOut = provider.signOut(miFit, withData: true);
            expect(miFit.isSigningOut, isTrue);
            goOn.complete();
            await Future.wait([running, signedOut]);
            expect(fake.count('weightRecords'), 1);
            expect((miFit.isSigningOut, miFit.isSignedIn), (false, false));
          }));

  test(
      'a sync started while signing out stores nothing',
      () => at(() async {
            final provider = await signedIn();
            final miFit = provider.links.first;
            fake.weighIns.insert(0, weighIn(DateTime(2026, 6, 3, 7), 74));
            final signedOut = provider.signOut(miFit, withData: true);
            await Future.microtask(() {});
            await provider.sync(miFit);
            await signedOut;
            expect(
                (await db.measurements())
                    .values
                    .where((m) => m.source == 'scale'),
                isEmpty);
            expect(await secureStorage.read(key: 'mi_fit'), isNull);
            final again = open();
            await again.syncIfDue();
            expect(again.links.first.needsSignIn, isFalse);
          }));

  test(
      'signing in again ends the sync that still runs',
      () => at(() async {
            final provider = await signedIn();
            final miFit = provider.links.first;
            fake
              ..rejectTokens()
              ..knowsXiaomiPass = false;
            await provider.sync(miFit);
            expect(miFit.needsSignIn, isTrue);
            final reached = Completer<void>();
            final goOn = Completer<void>();
            fake.onRequest = (path) async {
              if (!path.contains('weightRecords') || reached.isCompleted) {
                return;
              }
              reached.complete();
              await goOn.future;
            };
            final running = provider.sync(miFit);
            await reached.future;
            final again = signIn(provider, miFit, user: 'other@example.org');
            await Future<void>.delayed(const Duration(milliseconds: 300));
            goOn.complete();
            await Future.wait([running, again]);
            await provider.syncIfDue();
            expect((miFit.user, miFit.problem), ('other@example.org', null));
            expect(await secureStorage.read(key: 'mi_fit'),
                isNot(contains('signedOut')));
          }));

  test(
      'a sync of the previous account stores nothing after another sign-in',
      () => at(() async {
            final provider = await signedIn();
            final miFit = provider.links.first;
            fake.weighIns = [weighIn(DateTime(2026, 6, 3, 7), 99)];
            final reached = Completer<void>();
            final goOn = Completer<void>();
            fake.onRequest = (path) async {
              if (!path.contains('weightRecords') || reached.isCompleted) {
                return;
              }
              reached.complete();
              await goOn.future;
            };
            final running = provider.sync(miFit);
            await reached.future;
            final again = signIn(provider, miFit, user: 'other@example.org');
            await Future<void>.delayed(const Duration(milliseconds: 300));
            goOn.complete();
            await running;
            await again;
            expect((await db.measurements()).values.map((m) => m.value),
                isNot(contains(99)));
          }));

  test(
      'a sign-in nobody waits for any more is not kept',
      () => at(() async {
            final provider = open();
            final link = provider.links.last;
            expect(
                await provider.signIn(link, 'me@example.org', fake.password,
                    askCode: (_, {required again}) async => null,
                    isWanted: () => false),
                isFalse);
            expect(link.isSignedIn, isFalse);
            expect(await secureStorage.readAll(), isEmpty);
          }));

  test(
      'a problem stays until a sync worked, also after closing the app',
      () => at(() async {
            var provider = await signedIn();
            fake.breakWith('weightRecords', '<html>');
            await provider.sync(provider.links.first);

            fake.asked.clear();
            provider = open();
            await provider.syncIfDue();
            final miFit = provider.links.first;
            expect(fake.asked, isEmpty);
            expect(miFit.problem, AppProblem.nonsense);

            fake.broken.clear();
            final seen = <AppProblem?>[];
            provider.addListener(() => seen.add(miFit.problem));
            await provider.sync(miFit);
            expect(seen.first, AppProblem.nonsense);
            expect(miFit.problem, isNull);
          }));

  test(
      'another account replaces only the days it has',
      () => at(() async {
            final provider = await signedIn();
            final miFit = provider.links.first;
            fake.weighIns = [
              weighIn(DateTime(2026, 6, 3, 7), 61),
              weighIn(DateTime(2026, 6, 1, 7), 60),
            ];
            await signIn(provider, miFit, user: 'other@example.org');
            await provider.sync(miFit);
            expect([
              for (final m in (await db.measurements()).values)
                if (m.source == 'scale') m.value,
            ], unorderedEquals([60, 74.4, 61]));
          }));

  test(
      'a sign-in that cannot be read is not deleted, only replaced',
      () => at(() async {
            final storage = _BrokenStorage(canWrite: true);
            final provider = open(storage: storage);
            await provider.syncIfDue();
            expect(provider.links.every((link) => link.needsSignIn), isTrue);
            expect(storage.deleted, isEmpty);
            await signIn(provider, provider.links.first);
            expect(storage.deleted, ['mi_fit']);
            expect(storage.written.keys, ['mi_fit']);
            await provider.sync(provider.links.first);
          }));

  test(
      'a sign-in that cannot be saved says so',
      () => at(() async {
            final provider = open(storage: _BrokenStorage(canWrite: false));
            await provider.syncIfDue();
            await expectLater(signIn(provider, provider.links.first),
                throwsA(AppProblem.notStored));
            expect(provider.links.first.isSignedIn, isFalse);
          }));
}
