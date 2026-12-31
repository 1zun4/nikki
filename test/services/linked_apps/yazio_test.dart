import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/services/linked_apps/yazio.dart';
import 'package:sqflite/sqflite.dart';

import '../../diary.dart';
import 'fake_apps.dart';

/// @agent claude-opus-5-6
void main() {
  late FakeApps fake;
  late Yazio yazio;
  late Database db;
  late FetchedDays days;

  setUp(() async {
    fake = await FakeApps.start();
    addTearDown(fake.stop);
    yazio = Yazio(address: fake.address);
    db = await AppDatabase.getInstance().database;
    days = FetchedDays(db, yazio.source);
    fake
      ..eaten = [eatenDay('2026-06-01', 1500), eatenDay('2026-06-02', 1800)]
      ..moved = [
        {'date': '2026-06-02', 'steps': 8000, 'energy': 300},
        {'date': '2026-06-01', 'steps': 0, 'energy': 0},
      ]
      ..weights = [
        {'date': '2026-06-02 07:00:00', 'value': 74.4},
      ]
      ..products = {
        'oats': {
          'name': 'Oats',
          'producer': 'Mill',
          'base_unit': 'g',
          'nutrients': {
            'energy.energy': 3.7,
            'nutrient.fat': 0,
            'mineral.iron': 0.00004,
            'unheard.of': 1,
          },
        },
      }
      ..recipes = {
        'soup': {
          'name': 'Soup',
          'nutrients': {'energy.energy': 210},
        },
      }
      ..diary = {
        '2026-06-01': {
          'products': [
            eatenProduct('a', 'oats', 50, date: '2026-06-01 08:00:00'),
          ],
        },
        '2026-06-02': {
          'products': [eatenProduct('b', 'oats', 60)],
          'recipe_portions': [
            {
              'id': 'c',
              'recipe_id': 'soup',
              'date': '2026-06-02 12:30:00',
              'daytime': 'lunch',
              'portion_count': 1.5,
            },
          ],
          'simple_products': [
            {
              'id': 'd',
              'date': '2026-06-02 23:50:00',
              'daytime': 'snack',
              'name': 'Chocolate',
              'nutrients': {'energy.energy': '90'},
            },
          ],
        },
      }
      ..water = {'2026-06-02': 1500};
  });

  Future<Tokens> signedIn({List<Map<String, String>>? saved}) async => Tokens(
        (await yazio.signIn('me@example.org', fake.password,
            askCode: (_, {required again}) async => null))!,
        save: (tokens) async => saved?.add(tokens),
      );

  Future<AppReport> sync(Tokens tokens, {DateTime? now}) => withClock(
      Clock.fixed(now ?? DateTime(2026, 6, 3, 20)),
      () => yazio.sync(tokens, days));

  Future<Map<String, double>> measured(String day) async => {
        for (final m in (await db.measurements()).values)
          if ('${m.time}'.startsWith(day)) m.kind.dbName: m.value,
      };

  Future<List<Map<String, Object?>>> meals(String day) =>
      db.query('nikki_meals',
          where: 'day = ?', whereArgs: [day], orderBy: 'time');

  test('stores totals, meals, foods and water, and nothing as zero', () async {
    final report = await sync(await signedIn());
    expect(report, (leftOut: 0, skippedDays: 0));
    expect(await measured('2026-06-02'), {
      'energy': 1800,
      'energy_goal': 2100,
      'carbs': 210.5,
      'protein': 80,
      'fat': 60,
      'water': 1500,
      'steps': 8000,
      'active_energy': 300,
      'weight': 74.4,
    });
    expect((await measured('2026-06-01')).keys,
        unorderedEquals(['energy', 'energy_goal', 'carbs', 'protein', 'fat']),
        reason: 'no steps and no water were recorded');

    final [oats, soup, chocolate] = await meals('2026-06-02');
    expect((oats['name'], oats['producer'], oats['amount'], oats['unit']),
        ('Oats', 'Mill', 60.0, 'g'));
    expect(jsonDecode(oats['nutrients'] as String),
        {'energy_kcal': 222.0, 'fat_g': 0.0, 'iron_mg': 2.4});
    expect((soup['name'], soup['daytime']), ('Soup', 'lunch'));
    expect(jsonDecode(soup['nutrients'] as String), {'energy_kcal': 315.0});
    expect((chocolate['day'], chocolate['time']),
        ('2026-06-02', '2026-06-02T23:50:00.000'));
    expect(await db.query('nikki_foods'), hasLength(2));
  });

  test('asks again only for days that changed, and for each food once',
      () async {
    final tokens = await signedIn();
    await sync(tokens);
    expect(fake.count('/products/oats'), 1);
    final before = await db.dump();
    fake.asked.clear();
    await sync(tokens);
    expect(await db.dump(), before);
    expect([
      for (final it in fake.asked)
        if (it.contains('date=')) it
    ], [
      'GET /v9/user/consumed-items?date=2026-06-03',
      'GET /v9/user/water-intake?date=2026-06-03',
    ]);

    fake
      ..asked.clear()
      ..eaten[0] = eatenDay('2026-06-01', 1300)
      ..moved[0] = {'date': '2026-06-02', 'steps': 9000, 'energy': 330}
      ..diary['2026-06-01'] = {
        'products': [eatenProduct('z', 'oats', 10)],
      };
    await sync(tokens);
    expect(fake.count('consumed-items?date=2026-06-02'), 0);
    expect(fake.count('consumed-items?date=2026-06-01'), 1);
    expect((await meals('2026-06-01')).single['amount'], 10);
    expect((await measured('2026-06-01'))['energy'], 1300);
    expect(await measured('2026-06-02'),
        allOf(containsPair('steps', 9000), containsPair('water', 1500)));
    expect(await meals('2026-06-02'), hasLength(3));
  });

  test('a day imported from a file keeps what YAZIO no longer lists', () async {
    await db.insert('nikki_measurements', {
      'id': 1,
      'time': '2026-05-20T12:00:00.000',
      'kind': 'energy',
      'value': 1700.0,
      'unit': 'kcal',
      'source': 'yazio',
      'key': '2026-05-20/energy',
    });
    fake.moved.add({'date': '2026-05-20', 'steps': 5000, 'energy': 200});
    await sync(await signedIn());
    expect(await measured('2026-05-20'),
        {'energy': 1700, 'steps': 5000, 'active_energy': 200});
  });

  test('a day YAZIO does not list keeps its totals while it has meals',
      () async {
    final tokens = await signedIn();
    await sync(tokens);
    final (first, second) =
        (await measured('2026-06-01'), await measured('2026-06-02'));
    final (eaten, moved) = (fake.eaten, fake.moved);
    fake
      ..eaten = [eaten[0]]
      ..moved = [moved[1]]
      ..weights = [];
    await sync(tokens, now: DateTime(2026, 6, 1, 20));
    expect(await measured('2026-06-02'), second, reason: 'clock set back');
    expect(await meals('2026-06-02'), hasLength(3));

    fake.eaten = [eaten[1]];
    await sync(tokens);
    expect(await measured('2026-06-01'), first);
    expect(await measured('2026-06-02'), second);
    expect(await meals('2026-06-01'), hasLength(1));
  });

  test('a weight deleted by hand stays away when the steps go on', () async {
    fake
      ..weights = [
        {'date': '2026-06-03 07:00:00', 'value': 74.4},
        {'date': '2026-06-03 07:00:00', 'value': 74.4},
      ]
      ..moved = [
        {'date': '2026-06-03', 'steps': 100, 'energy': 5},
      ];
    final tokens = await signedIn();
    await sync(tokens);
    final weight = (await db.measurements())
        .values
        .singleWhere((m) => m.kind.dbName == 'weight');
    await db.measurementRepository.delete(weight.id);
    for (final steps in [100, 4000, 5000]) {
      fake.moved = [
        {'date': '2026-06-03', 'steps': steps, 'energy': 5},
      ];
      await sync(tokens);
      expect(
          await measured('2026-06-03'), {'steps': steps, 'active_energy': 5});
    }
  });

  test('a new goal replaces the old one on a day without food', () async {
    final tokens = await signedIn();
    fake.eaten = [
      {'date': '2026-05-20', 'energy': 0, 'energy_goal': 2100},
    ];
    await sync(tokens);
    fake.eaten = [
      {'date': '2026-05-20', 'energy': 0, 'energy_goal': 1900},
    ];
    await sync(tokens);
    expect(await measured('2026-05-20'), {'energy_goal': 1900});
  });

  test('water drunk after the last look at a day is caught the day after',
      () async {
    final tokens = await signedIn();
    fake.water['2026-06-02'] = 500;
    await sync(tokens, now: DateTime(2026, 6, 2, 18));
    fake.water['2026-06-02'] = 1500;
    await sync(tokens);
    expect((await measured('2026-06-02'))['water'], 1500);
  });

  test('a day emptied in YAZIO is emptied here, an empty list is not trusted',
      () async {
    final tokens = await signedIn();
    await sync(tokens);
    final before = await db.dump();
    final all = fake.eaten;
    fake
      ..eaten = []
      ..moved = []
      ..weights = [];
    await sync(tokens);
    expect((await db.dump())['nikki_meals'], before['nikki_meals']);
    expect(await measured('2026-06-02'), hasLength(9));

    fake
      ..eaten = [all[1]]
      ..diary.remove('2026-06-01');
    await sync(tokens);
    expect(await meals('2026-06-01'), isEmpty);
    expect(await measured('2026-06-01'), isEmpty);
    expect(await meals('2026-06-02'), hasLength(3));
  });

  test('stopped in the middle keeps whole days and goes on later', () async {
    final tokens = await signedIn();
    fake.breakWith('consumed-items?date=2026-06-01', '', status: 429);
    await expectLater(sync(tokens), throwsA(AppProblem.busy));
    expect(await meals('2026-06-02'), hasLength(3));
    expect(await measured('2026-06-02'), hasLength(9));
    expect(await measured('2026-06-01'), isEmpty);
    fake
      ..broken.clear()
      ..asked.clear();
    await sync(tokens);
    expect(await meals('2026-06-01'), hasLength(1));
    expect(fake.count('consumed-items?date=2026-06-02'), 0);
  });

  test('one unreadable day is skipped, stays and is tried again', () async {
    final tokens = await signedIn();
    await sync(tokens);
    fake
      ..eaten = [eatenDay('2026-06-01', 1300), eatenDay('2026-06-02', 1900)]
      ..breakWith('consumed-items?date=2026-06-02', '{"error":true}');
    expect((await sync(tokens)).skippedDays, 1);
    expect((await measured('2026-06-02'))['energy'], 1800);
    expect(await meals('2026-06-02'), hasLength(3));
    expect((await measured('2026-06-01'))['energy'], 1300);
    fake.broken.clear();
    expect((await sync(tokens)).skippedDays, 0);
    expect((await measured('2026-06-02'))['energy'], 1900);
  });

  test('three unreadable days in a row end the sync', () async {
    fake
      ..eaten.addAll([
        eatenDay('2026-05-30', 1500),
        eatenDay('2026-05-31', 1500),
      ])
      ..breakWith('consumed-items?', '{"error":true}');
    await expectLater(sync(await signedIn()), throwsA(AppProblem.nonsense));
    expect(fake.count('consumed-items?'), 3);
  });

  test('an answer that is no food is not kept as one', () async {
    final tokens = await signedIn();
    fake.breakWith('/products/oats', '{"error":"maintenance"}');
    expect((await sync(tokens)).skippedDays, 2);
    fake.broken.clear();
    expect((await sync(tokens)).skippedDays, 0);
    final oats = (await meals('2026-06-01')).single;
    expect(oats['name'], 'Oats');
    expect(jsonDecode(oats['nutrients'] as String),
        containsPair('energy_kcal', 185.0));
  });

  test('leaves out and counts what makes no sense', () async {
    fake
      ..eaten.addAll([
        eatenDay('1980-01-01', 1000),
        eatenDay('2031-01-01', 1000),
        eatenDay('2026-02-31', 1000),
        {...eatenDay('2026-05-30', 1000), 'carb': -4, 'fat': 'lots'},
        null,
      ])
      ..weights.addAll([
        {'date': '2026-06-01 07:00:00', 'value': -70},
        {'date': 5, 'value': 70},
      ]);
    expect((await sync(await signedIn())).leftOut, 8);
    expect((await measured('2026-05-30')).keys,
        unorderedEquals(['energy', 'energy_goal', 'protein']));
  });

  test('a food YAZIO no longer knows keeps its amount without nutrients',
      () async {
    fake.products.clear();
    await sync(await signedIn());
    final gone = (await meals('2026-06-01')).single;
    expect(
        (gone['name'], gone['amount'], gone['nutrients']), (null, 50.0, '{}'));
  });

  test('several requests at once renew a rejected token once', () async {
    final saved = <Map<String, String>>[];
    final tokens = await signedIn(saved: saved);
    fake.onRequest = (path) async {
      if (path.contains('date=2026-06-02') && saved.isEmpty) {
        fake.accessToken = 'access-token-secret-2';
      }
    };
    await sync(tokens);
    expect(saved.single['access'], 'access-token-secret-2');
    expect(await meals('2026-06-01'), hasLength(1));
  });

  test('a wrong password and a rejected renewal are told apart', () async {
    await expectLater(
        yazio.signIn('me@example.org', 'wrong',
            askCode: (_, {required again}) async => null),
        throwsA(AppProblem.wrongPassword));
    final tokens = await signedIn();
    fake
      ..rejectTokens()
      ..knowsRefresh = false;
    await expectLater(sync(tokens), throwsA(AppProblem.signedOut));
  });

  test('forgets its days, and its data only when asked', () async {
    await sync(await signedIn());
    await days.forget(withData: false);
    expect(await db.query('nikki_imported_rows'), isEmpty);
    expect(await db.query('nikki_meals'), hasLength(4));
    await sync(await signedIn());
    expect(await db.query('nikki_meals'), hasLength(4));
    await days.forget(withData: true);
    for (final table in ['nikki_meals', 'nikki_foods', 'nikki_measurements']) {
      expect(await db.query(table), isEmpty, reason: table);
    }
  });
}
