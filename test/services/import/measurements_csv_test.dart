import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/measurements_csv.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// @agent gemini-4-neon
void main() {
  tzdata.initializeTimeZones();
  late Database db;
  late PreferencesService preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
  });

  Uint8List csvBytes(String content) =>
      Uint8List.fromList(utf8.encode(content));

  test('imports CSV once, and the second time changes nothing', () async {
    final csv = csvBytes('''
date,weight_kg,fat_pct,water_pct,muscle_kg,visceral_fat,bone_kg,waist_navel_cm,waist_narrowest_cm,waist_who_cm,hip_cm,neck_cm
2026-06-01,75.4,24.2,53.1,54.0,7,2.8,82,72,76,98,34
2026-06-02 00:30,75.1,24.0,,,,,,,,,
''');

    final source = const MeasurementsCsv();
    final first = await source.read(csv, dayStart: 240);
    expect(first, isNotNull);
    expect(first!.rows, hasLength(13));
    expect(first.unknownParts, isEmpty);

    final merge1 = await Merge.prepare(db, source.id, first.rows);
    expect(merge1.rows.every((r) => r.state == MergeState.added), isTrue);
    await merge1.apply({}, preferences);

    final stored = await db.query('nikki_measurements');
    expect(stored, hasLength(13));

    final second = await source.read(csv, dayStart: 240);
    final merge2 = await Merge.prepare(db, source.id, second!.rows);
    expect(merge2.rows.every((r) => r.state == MergeState.present), isTrue);
    await merge2.apply({}, preferences);
    expect(await db.query('nikki_measurements'), hasLength(13));
  });

  test('reports changed values on re-import and updates only when ticked',
      () async {
    const source = MeasurementsCsv();
    final v1 = csvBytes('date,weight_kg\n2026-06-01,75.4\n2026-06-02,75.1\n');
    final v2 = csvBytes('date,weight_kg\n2026-06-01,76.0\n2026-06-02,74.9\n');

    final m1 = await Merge.prepare(
        db, source.id, (await source.read(v1, dayStart: 240))!.rows);
    await m1.apply({}, preferences);

    final m2 = await Merge.prepare(
        db, source.id, (await source.read(v2, dayStart: 240))!.rows);
    final changed =
        m2.rows.where((r) => r.state == MergeState.changed).toList();
    expect(changed, hasLength(2));

    await m2.apply({changed.first}, preferences);
    final rows = [
      for (final row in await db.query('nikki_measurements', orderBy: 'time'))
        Measurement.fromMap(row),
    ];
    expect(rows[0].value, 76.0);
    expect(rows[1].value, 75.1);
  });

  test('lists unknown columns and ambiguous plain waist in unknownParts',
      () async {
    final csv = csvBytes('''
date,weight_lb,waist,mood
2026-06-01,165.5,78,calm
''');
    final incoming = await const MeasurementsCsv().read(csv, dayStart: 240);
    expect(incoming, isNotNull);
    expect(incoming!.rows, hasLength(1));
    expect(incoming.rows.single.values['unit'], 'lb');
    expect(incoming.unknownParts, {'waist': 1, 'mood': 1});
  });

  test('returns null for JSON or unrecognized files', () async {
    const source = MeasurementsCsv();
    expect(
        await source.read(csvBytes('{"metadata":{}}'), dayStart: 240), isNull);
    expect(await source.read(csvBytes('hello,world\n1,2\n'), dayStart: 240),
        isNull);
    expect(
        await source.read(Uint8List.fromList([0xFF, 0xFE, 0x00]),
            dayStart: 240),
        isNull);
  });

  test('exports and re-imports measurements without losing values', () async {
    final items = [
      Measurement(
        time: DateTime(2026, 6, 1, 8, 15),
        kind: MeasurementKind.weight,
        value: 74.5,
        unit: 'kg',
      ),
      Measurement(
        time: DateTime(2026, 6, 1, 8, 15),
        kind: MeasurementKind.fatPct,
        value: 22.3,
        unit: '%',
      ),
      Measurement(
        time: DateTime(2026, 6, 2, 12, 0),
        kind: MeasurementKind.waistWho,
        value: 76.5,
        unit: 'cm',
      ),
      Measurement(
        time: DateTime(2026, 6, 2, 12, 0),
        kind: MeasurementKind.hip,
        value: 38.5,
        unit: 'in',
      ),
    ];

    final exported = formatMeasurementsCsv(items);
    final incoming =
        await const MeasurementsCsv().read(csvBytes(exported), dayStart: 240);
    expect(incoming, isNotNull);
    expect(incoming!.rows, hasLength(4));

    final merge = await Merge.prepare(db, 'measurements_csv', incoming.rows);
    await merge.apply({}, preferences);
    final stored = [
      for (final row
          in await db.query('nikki_measurements', orderBy: 'time, kind'))
        Measurement.fromMap(row),
    ];
    expect(stored.map((m) => (m.kind, m.value, m.unit)).toSet(), {
      (MeasurementKind.weight, 74.5, 'kg'),
      (MeasurementKind.fatPct, 22.3, '%'),
      (MeasurementKind.waistWho, 76.5, 'cm'),
      (MeasurementKind.hip, 38.5, 'in'),
    });
  });
}
