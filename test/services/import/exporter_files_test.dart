import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/exporter_files.dart';
import 'package:mona/services/import/measurements_csv.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/services/linked_apps/mi_fit.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../diary.dart';
import '../linked_apps/fake_apps.dart';

const _readings = 'time,weight_kg,fat_pct,muscle,water_pct,visceral_fat,'
    'height_cm,bmi,bone_kg,metabolism,protein_pct,muscle_age,body_score,'
    'impedance\n'
    '2026-06-01T22:30:00Z,74.4,24.1,53.2,,7,172,25.1,2.9,,,,,\n'
    '2026-06-03T05:00:00Z,74.1,,,,,,,,,,,,\n';
const _totals = 'date,energy_kcal,energy_goal_kcal,carbs_g,protein_g,fat_g,'
    'steps,activity_energy_kcal,water_ml,iron_mg\n'
    '2026-06-01,1500,2100,180.5,70,0,,,,3.4\n'
    '2026-06-02,0,2100,0,0,0,0,0,0,\n';
const _log = 'date,logged_at,meal,entry_id,source_id,product,producer,type,'
    'amount,serving,serving_quantity,ai_generated,energy_kcal,iron_mg\n'
    '2026-06-01,2026-06-01 08:00:00,breakfast,a,oats,"Oats, rolled",Mill,'
    'product,50,gram,50,,185,2\n'
    '2026-06-01,2026-06-01 12:00:00,lunch,b,soup,Soup,,recipe_portion,1.5,'
    'portion,1.5,,315,\n';
const _meals = 'date,meal,entry_count,energy_kcal\n'
    '2026-06-01,breakfast,1,185\n'
    '2026-05-31,dinner,2,700\n';

/// @agent claude-opus-5-6
void main() {
  late Database db;
  late PreferencesService preferences;
  const source = ExporterFiles();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    preferences.selectPerson(yourself);
  });

  Uint8List bytes(String text) => utf8.encode(text);

  Uint8List zip(Map<String, String> files) {
    final archive = Archive();
    for (final MapEntry(key: name, value: text) in files.entries) {
      archive.addFile(ArchiveFile.bytes('export/$name', bytes(text)));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  Future<Incoming?> read(Uint8List file) => withClock(
      Clock.fixed(DateTime(2026, 6, 4)),
      () => source.read(file, dayStart: 240));

  Future<Merge> import(Uint8List file) async {
    final incoming = (await read(file))!;
    final merge = await Merge.prepare(db, source.id, incoming.rows,
        onlyMissingDays: incoming.onlyMissingDays);
    await merge.apply(const {}, preferences);
    return merge;
  }

  Future<List<(String, String, double, String)>> measured() async => [
        for (final m in (await db.measurements()).values.toList()
          ..sort((a, b) => '${a.time}${a.kind.index + 10}'
              .compareTo('${b.time}${b.kind.index + 10}')))
          ('${m.time}'.substring(0, 16), m.kind.dbName, m.value, m.source),
      ];

  test('a zip gives weigh-ins, totals and meals, nothing missing as zero',
      () async {
    final incoming = await read(zip({
      'readings.csv': _readings,
      'scale.csv': 'date,weight_kg\n2026-06-01,74.4\n',
      'daily_summary.csv': _totals,
      'nutrition_log.csv': _log,
      'meal_summary.csv': _meals,
      'weight.csv': 'date,logged_at,weight_kg\n',
    }));
    expect(incoming!.skippedLines, isEmpty);
    expect(incoming.unknownParts, {'height_cm': 1, 'bmi': 1, 'scale.csv': 1});

    final merge = await Merge.prepare(db, source.id, incoming.rows,
        onlyMissingDays: true);
    await merge.apply(const {}, preferences);
    expect(await measured(), [
      ('2026-06-01 12:00', 'energy', 1500, 'yazio'),
      ('2026-06-01 12:00', 'energy_goal', 2100, 'yazio'),
      ('2026-06-01 12:00', 'carbs', 180.5, 'yazio'),
      ('2026-06-01 12:00', 'protein', 70, 'yazio'),
      ('2026-06-01 12:00', 'fat', 0, 'yazio'),
      ('2026-06-02 00:30', 'weight', 74.4, 'scale'),
      ('2026-06-02 00:30', 'fat_pct', 24.1, 'scale'),
      ('2026-06-02 00:30', 'muscle', 53.2, 'scale'),
      ('2026-06-02 00:30', 'visceral_fat', 7, 'scale'),
      ('2026-06-02 00:30', 'bone', 2.9, 'scale'),
      ('2026-06-02 12:00', 'energy_goal', 2100, 'yazio'),
      ('2026-06-03 07:00', 'weight', 74.1, 'scale'),
    ]);
    expect([
      for (final row in await db.query('nikki_meals', orderBy: 'day, key'))
        (
          row['day'],
          row['daytime'],
          row['name'],
          row['food'],
          row['nutrients']
        ),
    ], [
      ('2026-05-31', 'dinner', null, null, '{"energy_kcal":700.0}'),
      (
        '2026-06-01',
        'breakfast',
        'Oats, rolled',
        'oats',
        '{"energy_kcal":185.0,"iron_mg":2.0}'
      ),
      ('2026-06-01', 'lunch', 'Soup', 'recipe/soup', '{"energy_kcal":315.0}'),
    ]);
  });

  test('single files work, in any order, and twice changes nothing', () async {
    for (final file in [_totals, _log, _readings, _meals]) {
      await import(bytes(file));
    }
    final before = await db.dump();
    expect(before['nikki_meals'], hasLength(3));
    for (final file in [_meals, _readings, _totals, _log]) {
      final merge = await import(bytes(file));
      expect(merge.rows.where((it) => it.state != MergeState.present), isEmpty);
    }
    expect(await db.dump(), before);
  });

  test('fills only missing days, and a sync replaces them', () async {
    final fake = await FakeApps.start();
    addTearDown(fake.stop);
    final miFit =
        MiFit(account: fake.address, login: fake.address, data: fake.address);
    final tokens = Tokens((await miFit.signIn('me', fake.password,
        askCode: (_, {required again}) async => null))!);
    Future<void> sync() => withClock(Clock.fixed(DateTime(2026, 6, 4)),
        () => miFit.sync(tokens, FetchedDays(db, 'scale')));

    fake.weighIns = [weighIn(DateTime.utc(2026, 6, 3, 5), 74.1)];
    await sync();
    final merge = await import(bytes(_readings));
    expect(merge.alreadyFilled, 1);
    expect((await measured()).where((it) => it.$2 == 'weight'), [
      ('2026-06-02 00:30', 'weight', 74.4, 'scale'),
      ('2026-06-03 07:00', 'weight', 74.1, 'scale'),
    ]);

    fake.weighIns.add(weighIn(DateTime.utc(2026, 6, 1, 22, 30), 74.5));
    await sync();
    expect(await measured(), [
      ('2026-06-02 00:30', 'weight', 74.5, 'scale'),
      ('2026-06-03 07:00', 'weight', 74.1, 'scale'),
    ]);
    final again = await import(bytes(_readings));
    expect(again.rows, isEmpty);
    expect(await measured(), hasLength(2));
  });

  test('reads what a spreadsheet saved with decimal commas', () async {
    await import(bytes('date;energy_kcal;energy_goal_kcal;carbs_g\r\n'
        '2026-06-01;1500,5;2100;180,25\r\n'));
    expect([for (final it in await measured()) it.$3], [1500.5, 2100, 180.25]);
  });

  test('skips and names lines that make no sense', () async {
    final incoming = await read(bytes('$_readings'
        'yesterday,74,,,,,,,,,,,,\n'
        '2026-06-02T05:00:00Z,-4,,,,,,,,,,,,\n'
        '2026-06-02T06:00:00Z,74,240,,,,,,,,,,,\n'));
    expect(incoming!.skippedLines, [4, 5, 6]);
    expect(incoming.rows, hasLength(7));
  });

  test('leaves other files to the other sources', () async {
    for (final file in [
      bytes(''),
      bytes('date,weight_kg\n2026-06-01,74.5\n'),
      bytes('{"metadata":{}}'),
      zip({'notes.csv': 'a,b\n1,2\n'}),
    ]) {
      expect(await read(file), isNull);
    }
    final archive = zip({'notes.csv': 'a,b\n1,2\n'});
    expect(await const MonaBackup().read(archive, dayStart: 240), isNull);
    expect(await const MeasurementsCsv().read(archive, dayStart: 240), isNull);
  });
}
