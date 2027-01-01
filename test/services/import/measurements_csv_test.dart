import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/i18n/helpers/merge_row_l10n.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/import/measurements_csv.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../diary.dart';

/// @agent gemini-4-neon
void main() {
  late Database db;
  late PreferencesService preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    preferences = preferences.select(yourself);
  });

  Uint8List bytesOf(String s) => Uint8List.fromList(utf8.encode(s));

  test('imports CSV once, and the second time changes nothing', () async {
    const csv = '\uFEFFdate,weight_kg,fat_pct,waist_who_cm,hip_cm\n'
        '2026-06-01,74.5,24.1,76.0,98.0\n'
        '2026-06-02,74.2,23.9,,\n';
    const source = MeasurementsCsv();

    final incoming1 = await source.read(bytesOf(csv), dayStart: 240);
    expect(incoming1, isNotNull);
    expect(incoming1!.rows, hasLength(6));
    expect(incoming1.unknownParts, isEmpty);
    expect(incoming1.skippedLines, isEmpty);

    final merge1 = await Merge.prepare(db, source.id, incoming1.rows);
    expect(merge1.rows.every((r) => r.state == MergeState.added), isTrue);
    await merge1.apply(const {}, preferences);

    final stored = await db.query('nikki_measurements');
    expect(stored, hasLength(6));

    final incoming2 = await source.read(bytesOf(csv), dayStart: 240);
    final merge2 = await Merge.prepare(db, source.id, incoming2!.rows);
    expect(merge2.rows.every((r) => r.state == MergeState.present), isTrue);
  });

  test('reports changed values on re-import and updates only when ticked',
      () async {
    const csv1 = 'date,weight_kg\n2026-06-01,75.0\n2026-06-02,74.5\n';
    const csv2 = 'date,weight_kg\n2026-06-01,75.4\n2026-06-02,74.5\n';
    const source = MeasurementsCsv();

    final m1 = await Merge.prepare(
      db,
      source.id,
      (await source.read(bytesOf(csv1), dayStart: 240))!.rows,
    );
    await m1.apply(const {}, preferences);

    final m2 = await Merge.prepare(
      db,
      source.id,
      (await source.read(bytesOf(csv2), dayStart: 240))!.rows,
    );
    final changed =
        m2.rows.where((r) => r.state == MergeState.changed).toList();
    expect(changed, hasLength(1));
    expect(changed.single.differences, ['value']);

    await m2.apply(const {}, preferences);
    var rows = await db.query('nikki_measurements', orderBy: 'time');
    expect(rows.first['value'], 75.0);

    final m3 = await Merge.prepare(
      db,
      source.id,
      (await source.read(bytesOf(csv2), dayStart: 240))!.rows,
    );
    await m3.apply(
      m3.rows.where((r) => r.state == MergeState.changed).toSet(),
      preferences,
    );
    rows = await db.query('nikki_measurements', orderBy: 'time');
    expect(rows.first['value'], 75.4);
  });

  test(
      're-importing own export with manual, scale and csv entries adds nothing and detects single change',
      () async {
    await db.measurementRepository.insert(Measurement(
      time: DateTime(2026, 6, 1, 8, 15),
      kind: MeasurementKind.weight,
      value: 74.5,
      unit: 'kg',
      source: 'manual',
    ));
    await db.measurementRepository.insert(Measurement(
      time: DateTime(2026, 6, 1, 8, 15),
      kind: MeasurementKind.fatPct,
      value: 23.1,
      unit: '%',
      source: 'manual',
    ));
    await db.measurementRepository.insert(Measurement(
      time: DateTime(2026, 6, 2, 7, 0),
      kind: MeasurementKind.weight,
      value: 74.1,
      unit: 'kg',
      source: 'scale',
    ));
    const source = MeasurementsCsv();
    final fromCsv = await source.read(
      bytesOf('date,weight_kg\n2026-06-03,73.9\n'),
      dayStart: 240,
    );
    await (await Merge.prepare(db, source.id, fromCsv!.rows))
        .apply(const {}, preferences);

    final exported = formatMeasurementsCsv(
      (await db.measurements()).values.toList(),
    );
    expect(exported.split('\n').first, contains('source'));
    expect(exported, contains('74.5'));
    expect(exported, contains('scale'));
    expect(exported, contains('manual'));

    final reIncoming = await source.read(bytesOf(exported), dayStart: 240);
    final reMerge = await Merge.prepare(db, source.id, reIncoming!.rows);
    expect(reMerge.rows, hasLength(4));
    expect(reMerge.rows.every((r) => r.state == MergeState.present), isTrue);
    await reMerge.apply(const {}, preferences);
    expect((await db.query('nikki_measurements')), hasLength(4));

    final editedCsv = exported.replaceFirst('74.5', '74.8');
    final editedIncoming = await source.read(bytesOf(editedCsv), dayStart: 240);
    final editedMerge =
        await Merge.prepare(db, source.id, editedIncoming!.rows);
    final changed =
        editedMerge.rows.where((r) => r.state == MergeState.changed).toList();
    expect(changed, hasLength(1));
    expect(changed.single.differences, ['value']);
    await editedMerge.apply(changed.toSet(), preferences);
    expect((await db.query('nikki_measurements')), hasLength(4));
  });

  test('preserves wall time for explicit offsets and keys on raw timestamp',
      () async {
    const csv = 'time,weight_kg\n'
        '2026-06-15T23:30:00+02:00,74.2\n'
        '2026-06-16T00:30:00-05:00,74.0\n'
        '2026-06-17T08:00:00Z,73.8\n';
    const source = MeasurementsCsv();

    final incoming = await source.read(bytesOf(csv), dayStart: 240);
    expect(incoming, isNotNull);
    expect(incoming!.rows, hasLength(3));
    expect(incoming.rows[0].key, '2026-06-15T23:30:00+02:00/weight/kg');
    expect(incoming.rows[0].values['time'], '2026-06-15T23:30:00.000');
    expect(incoming.rows[1].key, '2026-06-16T00:30:00-05:00/weight/kg');
    expect(incoming.rows[1].values['time'], '2026-06-16T00:30:00.000');
    expect(incoming.rows[2].key, '2026-06-17T08:00:00Z/weight/kg');

    final m1 = await Merge.prepare(db, source.id, incoming.rows);
    await m1.apply(const {}, preferences);

    final simulatedTravel = [
      IncomingRow(
        table: 'nikki_measurements',
        key: '2026-06-17T08:00:00Z/weight/kg',
        values: {
          'time': '2026-06-17T04:00:00.000',
          'kind': 'weight',
          'value': 73.8,
          'unit': 'kg',
          'source': 'csv',
          'key': '2026-06-17T08:00:00Z/weight/kg',
        },
      ),
    ];
    final m2 = await Merge.prepare(db, source.id, simulatedTravel);
    expect(m2.rows.single.state, MergeState.present);
  });

  test(
      'handles semicolons, quoted commas, CR-only, German dates, thousands, and reports skipped lines',
      () async {
    const semiQuoted = '\uFEFF"Date";"Weight, kg";"Fat %"\r'
        '15.06.2026;74,5;23,4\r'
        '16.06.2026 08:30;1.023,5;24,0\r'
        '2026-02-30T08:00:00;74,0;23,0\r'
        '17.06.2026;73,9;150\r'
        '18.06.2026;0;22,0\r'
        '19.06.2026;-5;22,0\r'
        '20.06.2026;73,5;22,5;extra\r';
    const source = MeasurementsCsv();

    final incoming = await source.read(bytesOf(semiQuoted), dayStart: 240);
    expect(incoming, isNotNull);
    expect(
      incoming!.rows
          .map((r) => (r.values['time'], r.values['kind'], r.values['value'])),
      containsAll([
        ('2026-06-15T00:00:00.000', 'weight', 74.5),
        ('2026-06-15T00:00:00.000', 'fat_pct', 23.4),
        ('2026-06-16T08:30:00.000', 'weight', 1023.5),
        ('2026-06-16T08:30:00.000', 'fat_pct', 24.0),
        ('2026-06-17T00:00:00.000', 'weight', 73.9),
      ]),
    );
    expect(
      incoming.rows.any((r) => r.values['value'] == 150.0),
      isFalse,
    );
    expect(
      incoming.rows.any((r) => r.values['time'] == '2026-03-02T08:00:00.000'),
      isFalse,
    );
    expect(incoming.skippedLines, [4, 5, 6, 7, 8]);
  });

  test('parses quoted fields with escaped quotes and embedded newlines',
      () async {
    const csv = 'date,source,weight_kg,notes\n'
        '2026-06-01,"home ""smart""\nscale",74.5,"line 1\nline 2"\n';
    const source = MeasurementsCsv();

    final incoming = await source.read(bytesOf(csv), dayStart: 240);
    expect(incoming, isNotNull);
    expect(incoming!.rows, hasLength(1));
    expect(incoming.rows.single.values['source'], 'home "smart"\nscale');
    expect(incoming.unknownParts, {'notes': 1});
  });

  test('lists unknown columns and ambiguous plain waist in unknownParts',
      () async {
    const csv = 'date;weight;waist;steps\n'
        '2026-06-01;74,5;80;9500\n'
        '2026-06-02;74,3;;8200\n';
    const source = MeasurementsCsv();

    final incoming = await source.read(bytesOf(csv), dayStart: 240);
    expect(incoming, isNotNull);
    expect(incoming!.rows, hasLength(2));
    expect(incoming.rows.first.values['value'], 74.5);
    expect(incoming.unknownParts, {'waist': 1, 'steps': 2});
  });

  test('isolates imports per person and keeps two entries on one day',
      () async {
    await db.insert('nikki_people', {'id': 7, 'name': 'Alex'});
    const csv = 'date,weight_kg\n2026-06-01,75.0\n2026-06-01,75.4\n';
    const source = MeasurementsCsv();

    preferences = preferences.select(yourself);
    final mSelf = await Merge.prepare(
      db,
      source.id,
      (await source.read(bytesOf(csv), dayStart: 240))!.rows,
    );
    await mSelf.apply(const {}, preferences);

    preferences = preferences.select(7);
    final mOther = await Merge.prepare(
      db,
      source.id,
      (await source.read(bytesOf(csv), dayStart: 240))!.rows,
      person: 7,
    );
    expect(mOther.rows.every((r) => r.state == MergeState.added), isTrue);
    await mOther.apply(const {}, preferences);

    final otherRows = await db.query(
      'nikki_measurements',
      where: visibleRows('nikki_measurements', person: 7),
    );
    expect(otherRows, hasLength(2));

    preferences = preferences.select(yourself);
    final selfRows = await db.query(
      'nikki_measurements',
      where: visibleRows('nikki_measurements', person: yourself),
    );
    expect(selfRows, hasLength(2));
  });

  test(
      'formats preview numbers in active locale and includes time on time diff',
      () async {
    await initializeDateFormatting('de');
    const source = MeasurementsCsv();
    await (await Merge.prepare(
      db,
      source.id,
      (await source.read(
        bytesOf('date,weight_kg\n2026-06-01,74.5\n'),
        dayStart: 240,
      ))!
          .rows,
    ))
        .apply(const {}, preferences);
    final m2 = await Merge.prepare(
      db,
      source.id,
      (await source.read(
        bytesOf('date,weight_kg\n2026-06-01,74.8\n'),
        dayStart: 240,
      ))!
          .rows,
    );
    final deFormat = DateFormat.yMMMd('de');
    final row = m2.rows.single;
    expect(row.title(deFormat), contains('74,8 kg'));
    expect(row.localizedChange(deFormat), contains('74,5 kg → 74,8 kg'));

    final spec = mergeTableFor('nikki_measurements')!;
    final t1 = spec.formatValue(
      'time',
      {'time': '2026-06-01T08:00:00.000'},
      deFormat,
    );
    final t2 = spec.formatValue(
      'time',
      {'time': '2026-06-01T19:00:00.000'},
      deFormat,
    );
    expect(t1, isNot(t2));
  });

  test('finds each value of its own export again, whatever shares its time',
      () async {
    final time = DateTime(2026, 6, 1, 8, 15, 12, 123, 456);
    for (final (kind, value, unit, source) in [
      (MeasurementKind.weight, 75.0, 'kg', 'scale'),
      (MeasurementKind.weight, 74.0, 'kg', 'manual'),
      (MeasurementKind.weight, 165.4, 'lb', 'manual'),
      (MeasurementKind.muscle, 71.0, '%', 'scale'),
      (MeasurementKind.muscle, 53.0, 'kg', 'scale'),
    ]) {
      await db.measurementRepository.insert(Measurement(
        time: time,
        kind: kind,
        value: value,
        unit: unit,
        source: source,
      ));
    }
    const source = MeasurementsCsv();
    final exported =
        formatMeasurementsCsv((await db.measurements()).values.toList());

    for (var i = 0; i < 2; i++) {
      final incoming = await source.read(bytesOf(exported), dayStart: 240);
      final merge = await Merge.prepare(db, source.id, incoming!.rows);
      expect(merge.rows, hasLength(5));
      for (final row in merge.rows) {
        expect(row.state, MergeState.present);
        expect((row.current!['value'], row.current!['unit']),
            (row.values['value'], row.values['unit']));
      }
      await merge.apply(const {}, preferences);
      expect(await db.query('nikki_measurements'), hasLength(5));
    }
  });

  test('keeps a value and a time that were corrected in Nikki', () async {
    const source = MeasurementsCsv();
    final file = bytesOf('date,weight_kg\n2026-06-03,73.9\n');
    final first = await source.read(file, dayStart: 240);
    await (await Merge.prepare(db, source.id, first!.rows))
        .apply(const {}, preferences);
    await db.update('nikki_measurements',
        {'value': 73.4, 'time': '2026-06-03T07:30:00.000'});

    final again = await source.read(file, dayStart: 240);
    final merge = await Merge.prepare(db, source.id, again!.rows);
    expect(merge.rows.single.state, MergeState.present);
  });

  test('reads a file that begins with empty lines', () async {
    final incoming = await const MeasurementsCsv().read(
      bytesOf('\n\ndate;weight_kg\n2026-06-03;73,9\nx;74\n'),
      dayStart: 240,
    );
    expect(incoming!.rows.single.values['value'], 73.9);
    expect(incoming.skippedLines, [5]);
  });

  test('returns null for JSON or unrecognized files', () async {
    const source = MeasurementsCsv();
    expect(
      await source.read(bytesOf('{"metadata": {}}'), dayStart: 240),
      isNull,
    );
    expect(
      await source.read(bytesOf('foo,bar\n1,2\n'), dayStart: 240),
      isNull,
    );
  });
}
