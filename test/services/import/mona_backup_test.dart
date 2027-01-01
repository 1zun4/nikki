import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/import/source.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'mona_backups.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  tzdata.initializeTimeZones();

  Future<Incoming?> read(Uint8List file) =>
      const MonaBackup().read(file, dayStart: 240);

  Matcher saying(String message) => throwsA(isA<FormatException>().having(
      (error) => error.message,
      'message',
      allOf(startsWith(message), isNot(contains('\n')),
          isNot(contains('INSERT')))));

  test('says when and by which version it was saved', () async {
    final incoming = (await read(asFile(monaBackup(27))))!;

    expect(incoming.appVersion, '1.27.0');
    expect(incoming.savedAt, DateTime(2026, 1, 20, 18, 30));
    expect(incoming.unknownParts, isEmpty);
  });

  group('leaves files of other apps alone:', () {
    for (final (name, content) in [
      ('a picture', [0xFF, 0xD8, 0xFF, 0xE0]),
      ('a text', utf8.encode('date;weight\n2026-01-01;61.2')),
      ('a list', utf8.encode('[1, 2]')),
      ('other JSON', utf8.encode('{"format_version": 9}')),
      ('no version', utf8.encode('{"metadata": {}, "data": {}}')),
      ('no data', utf8.encode('{"metadata": {"database_version": 27}}')),
      ('nothing', <int>[]),
    ]) {
      test(name, () async {
        expect(await read(Uint8List.fromList(content)), isNull);
      });
    }
  });

  group('refuses', () {
    test('a backup from a newer Mona', () {
      final backup = monaBackup(currentDatabaseVersion);
      (backup['metadata'] as Map)['database_version'] =
          currentDatabaseVersion + 1;

      expect(read(asFile(backup)), saying(t.importNewerMona));
    });

    test('a backup from before Mona could restore one', () {
      final backup = monaBackup(4);
      (backup['metadata'] as Map)['database_version'] = 3;

      expect(read(asFile(backup)), saying(t.importOlderMona));
    });

    test("Nikki's own backup", () {
      final backup = monaBackup(27);
      (backup['metadata'] as Map)['app'] = 'nikki';

      expect(read(asFile(backup)), saying(t.importIsNikkiBackup));
    });

    for (final (name, breakIt) in <(String, void Function(Map))>[
      ('a section that is no list', (data) => data['blood_tests'] = {'a': 1}),
      ('a row that is no object', (data) => data['blood_tests'] = [7]),
      (
        'a row without an id',
        (data) => data['blood_tests'][0].remove('id'),
      ),
      (
        'two rows with one id',
        (data) => data['blood_tests'].add(data['blood_tests'][0]),
      ),
      (
        'a schedule without a name',
        (data) => data['medication_schedules'][0].remove('name'),
      ),
      (
        'a molecule that is no JSON',
        (data) => data['medication_schedules'][0]['molecule'] = '{"name":',
      ),
      (
        'a route nobody knows',
        (data) => data['medication_intakes'][0]['administrationRoute'] = 'eye',
      ),
      (
        'a dose that is no number',
        (data) => data['medication_intakes'][0]['takenDose'] = 'four',
      ),
      (
        'a time without a time zone',
        (data) => data['medication_intakes'][0]['takenDateTime'] =
            '2026-01-01T19:00:00.000',
      ),
      (
        'a supply without a kind',
        (data) => data['supply_items'][1]['type'] = 'elixir',
      ),
      (
        'a list where a text belongs',
        (data) => data['supply_items'][0]['name'] = ['Vial'],
      ),
      (
        'consumables that are no list',
        (data) =>
            data['medication_intakes'][0]['consumableSupplyItemIds'] = '7',
      ),
      (
        'a supply with zero totalDose',
        (data) => data['supply_items'][0]['totalDose'] = '0',
      ),
      (
        'a supply with negative totalDose',
        (data) => data['supply_items'][0]['totalDose'] = '-10',
      ),
      (
        'a supply with zero dosePerUnit',
        (data) => data['supply_items'][0]['dosePerUnit'] = '0',
      ),
    ]) {
      test('$name in a damaged file', () {
        final backup = monaBackup(27);
        breakIt(backup['data'] as Map);

        expect(
          read(asFile(backup)),
          saying(t.backupDamaged(error: '')),
        );
      });
    }
  });

  test('names everything it does not know', () async {
    final backup = monaBackup(26);
    backup['photos'] = ['front.jpg'];
    backup['preferences'] = {'theme': 'dark'};
    (backup['metadata'] as Map)['device'] = 'Pixel';
    (backup['data'] as Map)
      ..['cycles'] = [
        {'id': 1},
        {'id': 2},
      ]
      ..['extra_meta'] = {'foo': 'bar'}
      ..['empty'] = null;
    rowOf(backup, 'medication_intakes', firstDose)['mood'] = 'good';
    rowOf(backup, 'medication_intakes', lateDose)['mood'] = null;
    rowOf(backup, 'medication_intakes', pill)['mood'] = ['fine', 'calm'];

    expect((await read(asFile(backup)))!.unknownParts, {
      'photos': 1,
      'preferences': 1,
      'metadata.device': 1,
      'cycles': 2,
      'extra_meta': 1,
      'empty': 0,
      'medication_intakes.mood': 2,
    });
  });

  test('drops links to rows the file does not have', () async {
    final backup = monaBackup(27);
    rowOf(backup, 'medication_intakes', firstDose)
      ..['scheduleId'] = 5
      ..['medicationSupplyItemId'] = 6
      ..['consumableSupplyItemIds'] = '[3]';

    final row = (await read(asFile(backup)))!
        .rows
        .singleWhere((row) => row.id == firstDose);

    expect(row.values['scheduleId'], isNull);
    expect(row.values['medicationSupplyItemId'], isNull);
    expect(row.values['consumableSupplyItemIds'], isEmpty);
  });

  test('a schedule takes the kind of injection of its last dose', () async {
    final backup = monaBackup(27);
    rowOf(backup, 'medication_intakes', firstDose)['injectionType'] =
        'intramuscular';
    rowOf(backup, 'medication_intakes', lateDose)
      ..['scheduleId'] = injections
      ..['injectionType'] = 'subcutaneous';

    Future<List<IncomingRow>> states() async => [
          for (final row in (await read(asFile(backup)))!.rows)
            if (row.table == 'nikki_schedule_states') row,
        ];
    final state = (await states()).single;
    expect(
        state.describes, const RowLink('medication_schedules', '$injections'));
    expect(state.values, {'injectionType': 'subcutaneous'});

    rowOf(backup, 'medication_intakes', lateDose)['injectionType'] = null;
    rowOf(backup, 'medication_intakes', firstDose)['scheduleId'] = injections;
    expect((await states()).single.values, {'injectionType': 'intramuscular'});

    for (final row in rowsOf(backup, 'medication_intakes')) {
      row['injectionType'] = null;
    }
    expect(await states(), isEmpty);
  });

  test('lists a row after the rows it links to', () async {
    final seen = <RowLink>{};
    for (final row in (await read(asFile(monaBackup(27))))!.rows) {
      for (final value in row.values.values) {
        for (final link in value is List ? value : [value]) {
          if (link is RowLink) expect(seen, contains(link));
        }
      }
      seen.add(row.link);
    }
    expect(seen, hasLength(9));
  });
}
