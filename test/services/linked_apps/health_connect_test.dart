import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/health_connect.dart';
import 'package:mona/services/linked_apps/health_records.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:sqflite/sqflite.dart';

import '../../diary.dart';
import 'fake_phone.dart';

/// @agent claude-opus-5-6
void main() {
  late FakePhone phone;
  late HealthConnect app;
  late Database db;
  late FetchedDays days;
  late Map<String, String> saved;

  setUp(() async {
    phone = FakePhone();
    app = HealthConnect(phone);
    db = await AppDatabase.getInstance().database;
    days = FetchedDays(db, app.source);
    saved = app.tokensFor({...HealthValue.values});
  });

  Future<AppReport> sync({DateTime? now, List<int>? progress}) => withClock(
        Clock.fixed(now ?? DateTime(2026, 6, 3, 20)),
        () => app.sync(
          Tokens(saved, save: (renewed) async => saved.addAll(renewed)),
          days,
          onProgress: (done, total) => progress?.add(total),
        ),
      );

  Future<Map<String, double>> stored(String kind) async => {
        for (final row in await db.query('nikki_measurements',
            where: 'kind = ?', whereArgs: [kind], orderBy: 'time'))
          (row['time'] as String).substring(0, 10): row['value'] as double,
      };

  List<String> read() => [
        for (final it in phone.asked)
          if (it.startsWith('20')) it.substring(0, 21),
      ];

  group('a day', () {
    test('keeps the date Health Connect gives, in the zone of the phone',
        () async {
      phone
        ..put('2026-06-02', MeasurementKind.steps, 8000)
        ..put('2026-06-02', MeasurementKind.heartRate, 71)
        ..put('2026-06-02', MeasurementKind.systolic, 118.4)
        ..put('2026-06-02', MeasurementKind.diastolic, 76)
        ..put('2026-06-02', MeasurementKind.weight, 74.4)
        ..put('2026-06-02', MeasurementKind.energy, 1800)
        ..put('2026-06-02', MeasurementKind.fat, 0);
      expect(await sync(), (leftOut: 0, skippedDays: 0));
      final rows = (await db.measurements()).values;
      expect({
        for (final row in rows) row.kind.dbName: (row.value, row.unit)
      }, {
        'steps': (8000, ''),
        'heart_rate': (71, 'bpm'),
        'systolic': (118.4, 'mmHg'),
        'diastolic': (76, 'mmHg'),
        'weight': (74.4, 'kg'),
        'energy': (1800, 'kcal'),
        'fat': (0, 'g'),
      });
      for (final row in rows) {
        expect(row.time, DateTime(2026, 6, 2, 12));
        expect(row.source, 'health_connect');
      }
    });

    test('begins and ends on the date of the phone just after midnight',
        () async {
      await sync(now: DateTime(2026, 6, 3, 0, 30));
      expect(read().first, '2026-05-05 2026-06-04');
    });

    test('leaves out what no body or meter can show', () async {
      phone
        ..put('2026-06-01', MeasurementKind.steps, 0)
        ..put('2026-06-01', MeasurementKind.heartRate, 9000)
        ..put('2026-06-01', MeasurementKind.hrv, double.nan)
        ..put('2026-06-01', MeasurementKind.protein, 20)
        ..put('2026-06-01', MeasurementKind.carbs, 0)
        ..put('2026-06-01', MeasurementKind.water, 900);
      expect((await sync()).leftOut, 2);
      expect({for (final row in (await db.measurements()).values) row.kind},
          {MeasurementKind.protein, MeasurementKind.water});
    });
  });

  group('a night', () {
    test('across midnight belongs to the day of waking up', () async {
      phone.slept('watch', '2026-06-01T22:30:00', '2026-06-02T06:30:00',
          awake: 20);
      await sync();
      expect(await stored('sleep'), {'2026-06-02': 460});
    });

    test('that ends just after midnight does not fall on the day before',
        () async {
      phone.slept('watch', '2026-06-01T17:00:00', '2026-06-02T00:30:00');
      await sync();
      expect(await stored('sleep'), {'2026-06-02': 450});
    });

    test('has as many hours as the clock change leaves', () async {
      phone
        ..slept('watch', '2026-03-28T23:00:00', '2026-03-29T07:00:00')
        ..slept('watch', '2025-10-25T23:00:00', '2025-10-26T07:00:00');
      await sync(now: DateTime(2026, 3, 30, 9));
      expect(
          await stored('sleep'), {'2025-10-26': 9 * 60, '2026-03-29': 7 * 60});
    }, skip: DateTime(2026, 3, 29, 12).timeZoneOffset.inHours != 2);

    test('of two apps counts once, a nap is added', () async {
      phone
        ..slept('watch', '2026-06-01T23:00:00', '2026-06-02T07:00:00')
        ..slept('phone', '2026-06-01T22:50:00', '2026-06-02T06:50:00')
        ..slept('watch', '2026-06-02T14:00:00', '2026-06-02T14:30:00');
      await sync();
      expect(await stored('sleep'), {'2026-06-02': 8 * 60 + 30});
    });

    test('keeps the date of the place where it was slept', () {
      final night = Night(
        start: DateTime.utc(2026, 6, 1, 15),
        end: DateTime.utc(2026, 6, 1, 22, 30),
        offset: const Duration(hours: 9),
      );
      expect(night.wakeDay, '2026-06-02');
      expect(
          Night(start: night.start, end: night.end, offset: Duration.zero)
              .wakeDay,
          '2026-06-01');
    });

    test('between two windows is stored once', () async {
      phone
        ..slept('watch', '2026-05-04T23:00:00', '2026-05-05T07:00:00')
        ..slept('watch', '2026-05-03T23:00:00', '2026-05-04T06:00:00');
      await sync();
      expect(await stored('sleep'), {'2026-05-04': 420, '2026-05-05': 480});
    });
  });

  group('a second run', () {
    setUp(() async {
      phone
        ..put('2026-06-01', MeasurementKind.steps, 6000)
        ..put('2026-06-02', MeasurementKind.steps, 8000)
        ..put('2026-06-02', MeasurementKind.water, 1500);
      await sync();
    });

    test('stores nothing twice', () async {
      final before = await db.dump();
      await sync();
      expect(await db.dump(), before);
    });

    test('replaces what changed and removes what is gone', () async {
      phone.totals.remove('2026-06-01');
      phone.put('2026-06-02', MeasurementKind.steps, 8500);
      await sync();
      expect(await stored('steps'), {'2026-06-02': 8500});
      expect(await stored('water'), {'2026-06-02': 1500});
    });

    test('leaves a corrected and a deleted value alone', () async {
      final measurements =
          MeasurementProvider(repository: db.measurementRepository);
      await measurements.fetchMeasurements();
      Measurement total(String day) => measurements.dayTotals.singleWhere(
          (it) => it.kind == MeasurementKind.steps && it.key!.startsWith(day));
      await measurements.saveChanges(
        insert: [total('2026-06-02').copyWith(value: 9999, source: 'manual')],
        deleteIds: [total('2026-06-01').id],
      );
      phone
        ..put('2026-06-01', MeasurementKind.steps, 6100)
        ..put('2026-06-02', MeasurementKind.steps, 8500)
        ..put('2026-06-02', MeasurementKind.water, 1600);
      await sync();
      await sync(now: DateTime(2026, 6, 4, 9));
      expect(await stored('steps'), {'2026-06-02': 9999});
      expect(await stored('water'), {'2026-06-02': 1600});
    });

    test('keeps the days when Health Connect was emptied', () async {
      phone.totals.clear();
      await sync();
      expect(await stored('steps'), hasLength(2));
    });
  });

  group('a permission taken away', () {
    setUp(() async {
      phone
        ..put('2026-06-02', MeasurementKind.steps, 8000)
        ..put('2026-06-02', MeasurementKind.weight, 74.4);
      await sync();
      phone
        ..put('2026-06-02', MeasurementKind.steps, 1)
        ..put('2026-06-02', MeasurementKind.weight, 75);
    });

    test('leaves its values and reads the others', () async {
      phone.allowed.remove(HealthValue.steps);
      await sync();
      expect(await stored('steps'), {'2026-06-02': 8000});
      expect(await stored('weight'), {'2026-06-02': 75});
    });

    test('for everything is a problem and changes nothing', () async {
      final before = await db.dump();
      phone.allowed.clear();
      await expectLater(sync(), throwsA(AppProblem.notAllowed));
      phone.store = HealthStore.outdated;
      await expectLater(sync(), throwsA(AppProblem.notAllowed));
      expect(await db.dump(), before);
    });

    test('during the reading is noticed', () async {
      phone.onRead = () async => phone.allowed.clear();
      await expectLater(sync(), throwsA(AppProblem.notAllowed));
    });

    test('is not what stops the reading in the background', () async {
      phone.isInBackground = true;
      await expectLater(sync(), throwsA(AppProblem.unreachable));
    });
  });

  group('the past', () {
    test('without the permission is 30 whole days', () async {
      phone
        ..hasHistory = false
        ..put('2026-05-04', MeasurementKind.steps, 10)
        ..put('2026-05-05', MeasurementKind.steps, 5000);
      await sync();
      expect(read(), ['2026-05-05 2026-06-04']);
      expect(await stored('steps'), {'2026-05-05': 5000});
      phone.asked.clear();
      await sync(now: DateTime(2026, 9));
      expect(read(), ['2026-08-03 2026-09-02'],
          reason: 'older days may be cut off after allowing it again');
    });

    test('is read once, then only the last days', () async {
      phone
        ..put('2025-01-10', MeasurementKind.steps, 4000)
        ..put('2026-06-02', MeasurementKind.steps, 8000);
      final progress = <int>[];
      await sync(progress: progress);
      expect(await stored('steps'), {'2025-01-10': 4000, '2026-06-02': 8000});
      expect(read(), hasLength(17));
      expect(progress.toSet(), {510});

      phone.asked.clear();
      await sync(now: DateTime(2026, 6, 10));
      expect(read(), ['2026-05-12 2026-06-11']);
    });

    test('goes on where it stopped', () async {
      phone
        ..put('2025-01-10', MeasurementKind.steps, 4000)
        ..put('2026-06-02', MeasurementKind.steps, 8000)
        ..breaksAfter = 11;
      await expectLater(sync(), throwsA(AppProblem.busy));
      final before = read();
      phone
        ..breaksAfter = null
        ..asked.clear();
      await sync();
      expect(read().skip(1).first, before.last);
      expect(await stored('steps'), {'2025-01-10': 4000, '2026-06-02': 8000});
    });

    test('has no hole after a stop and some days without Nikki', () async {
      for (var day = 1; day <= 28; day++) {
        for (final month in ['02', '03', '04', '05']) {
          phone.put('2026-$month-${'$day'.padLeft(2, '0')}',
              MeasurementKind.steps, 1000 + day);
        }
      }
      saved = app.tokensFor({HealthValue.steps});
      phone.breaksAfter = 3;
      await expectLater(sync(), throwsA(AppProblem.busy));
      phone.breaksAfter = null;
      await sync(now: DateTime(2026, 6, 8, 9));
      expect(await stored('steps'), hasLength(4 * 28));
    });

    test('of months without Nikki is read when it is opened again', () async {
      await sync(now: DateTime(2026));
      phone.put('2026-02-10', MeasurementKind.steps, 4000);
      await sync();
      expect(await stored('steps'), {'2026-02-10': 4000});
    });

    test('is read again when an older diary was restored', () async {
      phone
        ..put('2025-01-10', MeasurementKind.steps, 4000)
        ..put('2026-06-02', MeasurementKind.steps, 8000);
      final before = await db.dump();
      await sync();
      final after = await db.dump();
      for (final table in after.keys) {
        await db.delete(table);
        for (final row in before[table]!) {
          await db.insert(table, row);
        }
      }
      await sync();
      expect(await db.dump(), after);
    });

    test('of a value ticked later is read for that value alone', () async {
      phone
        ..put('2026-01-10', MeasurementKind.steps, 4000)
        ..put('2026-01-10', MeasurementKind.water, 900);
      saved = app.tokensFor({HealthValue.steps});
      await sync();
      phone.asked.clear();
      saved.addAll(app.tokensFor({HealthValue.steps, HealthValue.water}));
      await sync();
      expect(await stored('steps'), {'2026-01-10': 4000});
      expect(await stored('water'), {'2026-01-10': 900});
      expect(
          phone.asked.where((it) => it.endsWith('steps water')), hasLength(1));
      expect(phone.asked.where((it) => it.endsWith(' water')),
          hasLength(greaterThan(3)));
    });
  });

  test('another person never gets the values of the phone', () async {
    final other = await db.insert('nikki_people', {'id': 5, 'name': 'Ada'});
    addTearDown(() => selectedPerson = yourself);
    selectedPerson = other;
    await db.measurementRepository.insert(Measurement(
      time: DateTime(2026, 6, 2, 12),
      kind: MeasurementKind.steps,
      value: 50,
      unit: '',
      key: '2026-06-02/steps',
    ));
    phone.put('2026-06-02', MeasurementKind.steps, 8000);
    await sync();
    expect([for (final it in await db.measurementRepository.getAll()) it.value],
        [50]);
    selectedPerson = yourself;
    expect([for (final it in await db.measurementRepository.getAll()) it.value],
        [8000]);
  });

  test('stops between two windows even when there is nothing to store',
      () async {
    phone
      ..put('2025-01-10', MeasurementKind.steps, 4000)
      ..onRead = () async {
        if (phone.asked.length == 6) days.stop();
      };
    await expectLater(sync(), throwsA(AppProblem.signedOut));
    expect(phone.asked, hasLength(lessThan(9)));
  });

  test('ten years of every value are stored in seconds', () async {
    for (var day = DateTime.utc(2016, 6, 3);
        day.isBefore(DateTime.utc(2026, 6, 3));
        day = day.add(const Duration(days: 1))) {
      for (final value in HealthValue.values) {
        for (final kind in value.kinds) {
          if (kind != MeasurementKind.sleep) {
            phone.put('$day'.substring(0, 10), kind, 60 + day.day);
          }
        }
      }
    }
    final watch = Stopwatch()..start();
    await sync();
    expect(await db.query('nikki_measurements'), hasLength(3652 * 13));
    expect(watch.elapsed, lessThan(const Duration(seconds: 15)));
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('fills only days on which no other source has the value', () async {
    phone
      ..put('2026-06-01', MeasurementKind.steps, 5000)
      ..put('2026-06-02', MeasurementKind.steps, 8000);
    await sync();
    await db.measurementRepository.insert(Measurement(
      time: DateTime(2026, 6, 2, 12),
      kind: MeasurementKind.steps,
      value: 7000,
      unit: '',
      source: 'yazio',
      key: '2026-06-02/steps',
    ));
    final rows = await db.measurementRepository.getAll();
    expect({
      for (final day in foodDays(rows, []))
        day.date: day[MeasurementKind.steps],
    }, {
      Date(year: 2026, month: 6): 5000,
      Date(year: 2026, month: 6, day: 2): 7000,
    });
  });

  test('a kind of a newer Nikki stays in the table and out of the lists',
      () async {
    await db.insert('nikki_measurements', {
      'id': 7,
      'time': '2026-06-02T12:00:00.000',
      'kind': 'something_new',
      'value': 1.0,
      'unit': '',
      'source': 'health_connect',
    });
    final measurements = MeasurementProvider();
    await measurements.fetchMeasurements();
    expect(measurements.dayTotals, isEmpty);
    expect(await db.query('nikki_measurements'), hasLength(1));
  });

  group('the phone', () {
    const channel = MethodChannel('net.ccbluex.nikki/health_connect');
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('without Health Connect has none', () async {
      expect((await const PhoneHealthRecords().access()).store,
          HealthStore.missing);
    });

    test('answers with days, nights and problems', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'access' => {
              'store': 'ready',
              'allowed': ['steps', 'unheardOf'],
              'offersHistory': true,
              'hasHistory': false,
            },
          'days' => {
              '2026-06-02': {'steps': 8000},
            },
          'nights' => [
              {'start': 0, 'end': 3600000, 'offset': 7200},
              {'start': 0, 'end': 3600000, 'offset': null},
            ],
          'minutesAsleep' => throw PlatformException(code: 'busy'),
          'ask' => throw PlatformException(code: 'restart'),
          _ => throw PlatformException(code: 'denied'),
        };
      });
      const records = PhoneHealthRecords();
      final access = await records.access();
      expect(access.allowed, {HealthValue.steps});
      expect((access.offersHistory, access.hasHistory), (true, false));
      expect(await records.days('a', 'b', {HealthValue.steps}), {
        '2026-06-02': {'steps': 8000},
      });
      expect(calls.last.arguments, {
        'from': 'a',
        'until': 'b',
        'values': ['steps'],
      });
      final [known, unknown] = await records.nights('a', 'b');
      expect((known.offset, unknown.offset), (const Duration(hours: 2), null));
      await expectLater(records.minutesAsleep(DateTime(2026), DateTime(2026)),
          throwsA(AppProblem.busy));
      await expectLater(records.openSettings(), throwsA(AppProblem.notAllowed));
      await expectLater(records.ask({HealthValue.steps}, history: false),
          throwsA(AppProblem.needsRestart));
    });
  });
}
