import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/services/linked_apps/mi_fit.dart';
import 'package:sqflite/sqflite.dart';

import '../../diary.dart';
import 'fake_apps.dart';

/// @agent claude-opus-5-6
void main() {
  late FakeApps fake;
  late MiFit miFit;
  late Database db;
  late FetchedDays days;

  setUp(() async {
    fake = await FakeApps.start();
    addTearDown(fake.stop);
    miFit =
        MiFit(account: fake.address, login: fake.address, data: fake.address);
    db = await AppDatabase.getInstance().database;
    days = FetchedDays(db, miFit.source);
  });

  Future<String?> noCode(String sentTo, {required bool again}) =>
      fail('no code was asked for');

  Future<Tokens> signedIn({List<Map<String, String>>? saved}) async => Tokens(
        (await miFit.signIn('me@example.org', fake.password, askCode: noCode))!,
        save: (tokens) async => saved?.add(tokens),
      );

  Future<AppReport> sync(Tokens tokens, {DateTime? now}) => withClock(
      Clock.fixed(now ?? DateTime(2026, 6, 3, 20)),
      () => miFit.sync(tokens, days));

  Future<List<(String, String, double)>> stored() async => [
        for (final m in (await db.measurements()).values.toList()
          ..sort((a, b) =>
              '${a.time}${a.kind.index}'.compareTo('${b.time}${b.kind.index}')))
          ('${m.time}'.substring(0, 16), m.kind.dbName, m.value),
      ];

  group('signs in', () {
    test('without a code', () async {
      final tokens =
          await miFit.signIn('me@example.org', fake.password, askCode: noCode);
      expect(tokens, containsPair('app', fake.appToken));
      expect(tokens, containsPair('host', 'api-mifit-de2.zepp.com'));
      expect('$tokens', isNot(contains(fake.password)));
    });

    test('with a code, asking again when it was wrong', () async {
      fake.codeWanted = '123456';
      final asked = <(String, bool)>[];
      final tokens = await miFit.signIn('me@example.org', fake.password,
          askCode: (sentTo, {required again}) async {
        asked.add((sentTo, again));
        return again ? ' 123456 ' : '000000';
      });
      expect(asked, [('m***@example.org', false), ('m***@example.org', true)]);
      expect(tokens, containsPair('app', fake.appToken));
      expect(fake.count('sendEmailTicket'), 1);
    });

    test('at the real addresses and at no other', () async {
      fake
        ..codeWanted = '123456'
        ..weighIns = [weighIn(DateTime(2026, 6, 2, 7), 74.4)];
      await HttpOverrides.runWithHttpOverrides(() async {
        miFit = MiFit();
        final tokens = await miFit.signIn('me@example.org', fake.password,
            askCode: (_, {required again}) async => '123456');
        await sync(Tokens(tokens!));
      }, RoutedToFake(fake));
      expect(await stored(), hasLength(1));
      expect(fake.hosts, {
        'account.xiaomi.com',
        'account.zepp.com',
        'api-mifit-de2.zepp.com',
      });
    });

    test('not when the code is cancelled', () async {
      fake.codeWanted = '123456';
      expect(
        await miFit.signIn('me@example.org', fake.password,
            askCode: (_, {required again}) async => null),
        isNull,
      );
    });

    test('not with a wrong password or behind a picture puzzle', () async {
      await expectLater(
          miFit.signIn('me@example.org', 'wrong', askCode: noCode),
          throwsA(AppProblem.wrongPassword));
      fake.wantsPuzzle = true;
      await expectLater(
          miFit.signIn('me@example.org', fake.password, askCode: noCode),
          throwsA(AppProblem.needsBrowser));
    });

    test('and never sends its cookies or the code to another host', () async {
      fake.breakWith('/oauth2/authorize',
          '{"data":{"oauthLoginUrl":"https://evil.example.org/login"}}');
      await expectLater(
          miFit.signIn('me@example.org', fake.password, askCode: noCode),
          throwsA(AppProblem.nonsense));
    });
  });

  test('a password with umlauts is hashed as UTF-8', () async {
    fake.password = 'Süßkram für Zoë';
    expect(await signedIn(), isNotNull);
  });

  test('cookies stay with Xiaomi when it sends the phone elsewhere', () async {
    final cookies = <String?>[];
    final other = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => other.close(force: true));
    other.listen((request) {
      cookies.add(request.headers.value('cookie'));
      request.response
        ..statusCode = 302
        ..headers.add('set-cookie', 'passToken=planted')
        ..headers.add('location',
            'https://api-mifit-cn.huami.com/huami.health.loginview.do?code=c')
        ..close();
    });
    fake.redirect = 'http://localhost:${other.port}/elsewhere';
    final tokens = await signedIn();
    expect(cookies, [null]);
    expect(tokens['xiaomiPass'], 'pass-token-secret');
  });

  test('stores every page of weigh-ins on its local day', () async {
    fake
      ..pageSize = 2
      ..weighIns = [
        weighIn(DateTime.utc(2026, 6, 2, 22, 30), 74.004,
            {'fatRate': 24.1, 'muscleRate': 53.2, 'bodyWaterRate': 0}),
        weighIn(DateTime(2026, 6, 2, 7), 74.4, {'boneMass': '2.9'}),
        weighIn(DateTime(2026, 6, 2, 6), '75'),
        {...weighIn(DateTime(2026, 6, 1, 12), 999), 'weightType': 3},
        weighIn(DateTime(2026, 6, 1, 6), 75.2),
      ];
    final report = await sync(await signedIn());
    expect(report, (leftOut: 0, skippedDays: 0));
    expect(fake.count('weightRecords'), 3);
    expect(await stored(), [
      ('2026-06-01 06:00', 'weight', 75.2),
      ('2026-06-02 06:00', 'weight', 75.0),
      ('2026-06-02 07:00', 'weight', 74.4),
      ('2026-06-02 07:00', 'bone', 2.9),
      ('2026-06-03 00:30', 'weight', 74.0),
      ('2026-06-03 00:30', 'fat_pct', 24.1),
      ('2026-06-03 00:30', 'muscle', 53.2),
    ]);
  });

  test('leaves out and counts what makes no sense', () async {
    final items = [
      weighIn(DateTime(2026, 6, 2, 7), 74.4,
          {'fatRate': 140, 'muscleRate': 'much', 'visceralFat': null}),
      weighIn(DateTime(2026, 6, 2, 8), -3),
      weighIn(DateTime(2026, 6, 2, 9), null),
      weighIn(DateTime(2030), 70),
      weighIn(DateTime(1999), 70),
      {'weightType': 0, 'generatedTime': 'soon', 'summary': <String, Object>{}},
      'text',
      null,
    ];
    fake.breakWith('weightRecords', jsonEncode({'items': items}));
    expect((await sync(await signedIn())).leftOut, 9);
    expect(await stored(), [('2026-06-02 07:00', 'weight', 74.4)]);
  });

  test('stops where the pages end, and when they never do', () async {
    fake.weighIns = [weighIn(DateTime(2026, 6, 2, 7), 74.4)];
    final tokens = await signedIn();
    for (final next in [(int until) => -1, (int until) => until]) {
      fake
        ..asked.clear()
        ..next = next;
      expect((await sync(tokens)).leftOut, 0);
      expect(fake.count('weightRecords'), 1);
    }
    fake
      ..asked.clear()
      ..next = (until) => until - 1;
    await expectLater(sync(tokens), throwsA(AppProblem.nonsense));
    expect(fake.count('weightRecords'), 500);
  });

  test('a clock set back deletes nothing', () async {
    fake.weighIns = [
      weighIn(DateTime(2026, 6, 2, 7), 74.4),
      weighIn(DateTime(2026, 4, 2, 7), 76),
    ];
    final tokens = await signedIn();
    await sync(tokens);
    await sync(tokens, now: DateTime(2026, 4, 20));
    expect(await stored(), hasLength(2));
  });

  test('twice in a row and at the same time doubles nothing', () async {
    fake.weighIns = [weighIn(DateTime(2026, 6, 2, 7), 74.4)];
    final tokens = await signedIn();
    await Future.wait([sync(tokens), sync(tokens)]);
    final before = await db.dump();
    await sync(tokens);
    expect(await db.dump(), before);
    expect(await stored(), hasLength(1));
  });

  test('a day that changed or went away in Mi Fit follows', () async {
    fake.weighIns = [
      weighIn(DateTime(2026, 6, 3, 7), 74.0),
      weighIn(DateTime(2026, 6, 2, 8), 74.2),
      weighIn(DateTime(2026, 6, 2, 7), 74.4),
      weighIn(DateTime(2026, 6, 1, 7), 74.6),
    ];
    final tokens = await signedIn();
    await sync(tokens);
    fake.weighIns
      ..removeAt(1)
      ..removeAt(0)
      ..insert(0, weighIn(DateTime(2026, 6, 3, 9), 73.8));
    await sync(tokens);
    expect(await stored(), [
      ('2026-06-01 07:00', 'weight', 74.6),
      ('2026-06-02 07:00', 'weight', 74.4),
      ('2026-06-03 09:00', 'weight', 73.8),
    ]);

    fake.weighIns = [weighIn(DateTime(2026, 6, 3, 9), 73.8)];
    await sync(tokens);
    expect(await stored(), hasLength(3),
        reason: 'an answer that ends earlier removes nothing');
    fake.weighIns = [];
    await sync(tokens);
    expect(await stored(), hasLength(3));
  });

  test('a corrected value stays, a deleted one stays away', () async {
    fake.weighIns = [
      weighIn(DateTime(2026, 6, 2, 7), 174.4),
      weighIn(DateTime(2026, 6, 1, 7), 30),
    ];
    final tokens = await signedIn();
    await sync(tokens);
    final all = await db.measurements();
    final wrong = all.values.firstWhere((m) => m.value == 174.4);
    await db.measurementRepository
        .update(wrong.copyWith(value: 74.4, source: 'manual'), wrong.id);
    await db.measurementRepository
        .delete(all.values.firstWhere((m) => m.value == 30).id);
    await sync(tokens);
    fake.weighIns.insert(0, weighIn(DateTime(2026, 6, 2, 9), 74.3));
    await sync(tokens);
    expect(await stored(), [
      ('2026-06-02 07:00', 'weight', 74.4),
      ('2026-06-02 09:00', 'weight', 74.3),
    ]);
    for (final hour in [8, 9]) {
      fake.weighIns.insert(2, weighIn(DateTime(2026, 6, 1, hour), 74.6));
      await sync(tokens);
    }
    expect((await stored()).where((it) => it.$1.startsWith('2026-06-01')), [
      ('2026-06-01 08:00', 'weight', 74.6),
      ('2026-06-01 09:00', 'weight', 74.6),
    ]);
  });

  test('a known weigh-in keeps its day when the phone travels', () async {
    fake.weighIns = [
      weighIn(DateTime(2026, 6, 2, 7), 74.4),
      weighIn(DateTime(2026, 5, 30, 7), 75),
    ];
    final tokens = await signedIn();
    await sync(tokens);
    await db.update('nikki_measurements', {'time': '2026-06-01T22:00:00.000'},
        where: 'value = 74.4');
    await db.update('nikki_imported_rows', {'key': '2026-06-01'},
        where: "key = '2026-06-02'");
    await sync(tokens);
    expect(await stored(), [
      ('2026-05-30 07:00', 'weight', 75),
      ('2026-06-01 22:00', 'weight', 74.4),
    ]);
  });

  for (final isDeleted in [true, false]) {
    test(
        'a weigh-in with a ${isDeleted ? 'deleted' : 'corrected'} weight '
        'stays whole when the phone travels', () async {
      fake.weighIns = [
        weighIn(DateTime(2026, 6, 2, 7), 74.4, {'fatRate': 20}),
        weighIn(DateTime(2026, 5, 30, 7), 75),
      ];
      final tokens = await signedIn();
      await sync(tokens);
      final weight =
          (await db.measurements()).values.firstWhere((m) => m.value == 74.4);
      if (isDeleted) {
        await db.measurementRepository.delete(weight.id);
      } else {
        await db.measurementRepository
            .update(weight.copyWith(value: 70, source: 'manual'), weight.id);
      }
      await db.update('nikki_measurements', {'time': '2026-06-01T22:00:00.000'},
          where: "time LIKE '2026-06-02%'");
      await db.update('nikki_imported_rows', {'key': '2026-06-01'},
          where: "key = '2026-06-02'");
      await sync(tokens);
      expect(await stored(), [
        ('2026-05-30 07:00', 'weight', 75),
        if (!isDeleted) ('2026-06-01 22:00', 'weight', 70),
        ('2026-06-01 22:00', 'fat_pct', 20),
      ]);
    });
  }

  test('a weigh-in deleted as a whole stays away when the phone travels',
      () async {
    fake.weighIns = [
      weighIn(DateTime(2026, 6, 2, 7), 74.4),
      weighIn(DateTime(2026, 5, 30, 7), 75),
    ];
    final tokens = await signedIn();
    await sync(tokens);
    final weight =
        (await db.measurements()).values.firstWhere((m) => m.value == 74.4);
    await db.measurementRepository.delete(weight.id);
    await db.update('nikki_imported_rows', {'key': '2026-06-01'},
        where: "key = '2026-06-02'");
    await sync(tokens);
    expect(await stored(), [('2026-05-30 07:00', 'weight', 75)]);
  });

  test('the values belong to the owner, whoever is selected', () async {
    await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
    selectedPerson = 7;
    await db.measurementRepository.insert(Measurement(
      time: DateTime(2026, 6, 2, 6),
      kind: MeasurementKind.weight,
      value: 60,
      unit: 'kg',
      source: 'scale',
    ));
    fake.weighIns = [weighIn(DateTime(2026, 6, 2, 7), 74.4)];
    await sync(await signedIn());
    expect((await db.measurementRepository.getAll()).single.value, 60);
    selectedPerson = yourself;
    expect((await db.measurementRepository.getAll()).single.value, 74.4);
    await days.forget(withData: true);
    expect((await stored()).single.$3, 60);
  });

  group('a rejected token', () {
    test('is renewed once and saved', () async {
      final saved = <Map<String, String>>[];
      final tokens = await signedIn(saved: saved);
      fake
        ..rejectTokens()
        ..weighIns = [weighIn(DateTime(2026, 6, 2, 7), 74.4)];
      await sync(tokens);
      expect(await stored(), hasLength(1));
      expect(saved.single['app'], fake.appToken);
      expect(saved.single['xiaomiPass'], 'pass-token-secret');
    });

    test('that cannot be renewed asks to sign in again', () async {
      final tokens = await signedIn();
      fake
        ..rejectTokens()
        ..knowsXiaomiPass = false;
      await expectLater(sync(tokens), throwsA(AppProblem.signedOut));
    });
  });

  for (final (body, status, problem) in [
    ('', 200, AppProblem.nonsense),
    ('<html>', 200, AppProblem.nonsense),
    ('[]', 200, AppProblem.nonsense),
    ('{"items":{}}', 200, AppProblem.nonsense),
    ('{"items":[],"more":"${'x' * 11000000}"}', 200, AppProblem.nonsense),
    ('', 500, AppProblem.failed),
    ('', 429, AppProblem.busy),
  ]) {
    test(
        'an answer of ${body.length} bytes "${body.substring(0, body.length.clamp(0, 12))}" '
        'with $status is $problem and changes nothing', () async {
      fake.weighIns = [weighIn(DateTime(2026, 6, 2, 7), 74.4)];
      final tokens = await signedIn();
      await sync(tokens);
      final before = await db.dump();
      fake.breakWith('weightRecords', body, status: status);
      await expectLater(sync(tokens), throwsA(problem));
      expect(await db.dump(), before);
    });
  }

  test('no server at all is unreachable', () async {
    final tokens = await signedIn();
    await fake.stop();
    await expectLater(sync(tokens), throwsA(AppProblem.unreachable));
  });
}
