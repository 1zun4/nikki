import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/hormone.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/levels/level_calibration.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';
import 'import/mona_backups.dart';

BloodTest _test(int id, int day, {String? estradiol, String? testosterone}) =>
    BloodTest(
      id: id,
      dateTime: DateTime.utc(2026, 3, day, 8),
      timeZone: 'Europe/Berlin',
      estradiolLevels: estradiol == null
          ? null
          : UnitValue(Decimal.parse(estradiol), EstradiolUnit.pg_mL),
      testosteroneLevels: testosterone == null
          ? null
          : UnitValue(Decimal.parse(testosterone), TestosteroneUnit.ng_dL),
    );

LabResult _result(
  String marker,
  String value, {
  String unit = 'mg/dL',
  LabBound bound = LabBound.exact,
  String? referenceRange,
}) =>
    LabResult(
      marker: marker,
      value: value,
      unit: unit,
      bound: bound,
      referenceRange: referenceRange,
    );

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  late Database db;
  late BloodTestProvider bloodTests;
  late SupplyItemProvider supplies;
  late PreferencesService preferences;
  late BackupService backups;
  late Directory folder;

  setUp(() async {
    PackageInfo.setMockInitialValues(
      appName: 'Nikki',
      packageName: 'net.ccbluex.nikki',
      version: '1.28.0',
      buildNumber: '1',
      buildSignature: '',
    );
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    final lists = await db.providers(preferences);
    bloodTests = lists.bloodTests;
    supplies = lists.supplies;
    backups = BackupService(preferences);
    folder = (await FileStore.open(db)).folder;
  });

  Future<StoredFile> attach(int bloodTestId) async {
    final source = File('${folder.parent.path}/picked')
      ..writeAsStringSync('%PDF-1.4 invented');
    return (await supplies.addFile(FileHolder.bloodTest, bloodTestId,
        path: source.path, name: 'report.pdf'))!;
  }

  List<String> stored() => folder.existsSync()
      ? [for (final file in folder.listSync()) file.uri.pathSegments.last]
      : const [];

  Future<List<Object?>> values() async => [
        for (final row
            in await db.query('nikki_lab_results', orderBy: 'position'))
          row['value'],
      ];

  test('a report with ten markers keeps their order and every field', () async {
    final results = [
      for (var i = 0; i < 10; i++)
        _result(
          i.isEven ? 'Marker ${9 - i}' : 'glucose',
          '$i.0',
          bound: LabBound.values[i % 3],
          referenceRange: i == 4 ? null : '$i - 9',
        ),
    ];
    await bloodTests.add(_test(1, 1), labResults: results);

    final test = bloodTests.bloodTestsSortedDesc.single;
    expect(bloodTests.labResultsOf(test), results);
    expect(bloodTests.labEntriesSortedDesc.keys, [
      'glucose',
      'marker 1',
      'marker 3',
      'marker 5',
      'marker 7',
      'marker 9',
    ]);
    expect(bloodTests.labEntriesSortedDesc['glucose'], hasLength(5));
  });

  test('typed names differing in case and spaces are one marker, newest first',
      () async {
    await bloodTests.add(_test(1, 1), labResults: [_result('Anti  TPO', '1')]);
    await bloodTests.add(_test(2, 9), labResults: [_result('anti tpo', '2')]);

    final entries = bloodTests.labEntriesSortedDesc['anti tpo']!;
    expect([for (final it in entries) it.result.value], ['2', '1']);
  });

  test('changing a blood test changes, adds and removes values', () async {
    final glucose = _result('glucose', '90');
    final ferritin = _result('ferritin', '31');
    final test = _test(1, 1);
    await bloodTests.add(test, labResults: [glucose, ferritin]);

    await bloodTests.updateBloodTest(test.copyWith(notes: 'Fasting'));
    expect(await values(), ['90', '31']);

    await bloodTests
        .updateBloodTest(test, labResults: [ferritin, _result('zinc', '80')]);
    expect(await values(), ['31', '80']);

    await bloodTests.updateBloodTest(test, labResults: []);
    expect(await values(), isEmpty);
  });

  test('a value that cannot be written leaves the blood test as it was',
      () async {
    final test = _test(1, 1);
    final glucose = _result('glucose', '90');
    await bloodTests.add(test, labResults: [glucose]);

    await expectLater(
      bloodTests.updateBloodTest(
        test.copyWith(notes: 'Fasting'),
        labResults: [glucose, glucose],
      ),
      throwsA(isA<DatabaseException>()),
    );

    expect(await values(), ['90']);
    expect((await db.bloodTests())[1]!.notes, isNull);
  });

  test('deleting a blood test deletes its values and its report', () async {
    await bloodTests.add(_test(1, 1), labResults: [_result('glucose', '90')]);
    await bloodTests.add(_test(2, 2), labResults: [_result('glucose', '95')]);
    await attach(1);
    final kept = await attach(2);
    expect(supplies.filesOf(FileHolder.bloodTest, 1), hasLength(1));
    expect(supplies.filesOf(FileHolder.vial, 1), isEmpty);
    expect(stored(), hasLength(2));

    await bloodTests.deleteBloodTest(_test(1, 1));

    expect(await values(), ['95']);
    expect(stored(), [kept.fileName]);
    expect((await db.query('nikki_files')).single['bloodTestId'], 2);
  });

  test('values belong to the person of their blood test', () async {
    await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
    await bloodTests.add(_test(1, 1), labResults: [_result('glucose', '90')]);

    selectedPerson = 7;
    bloodTests = BloodTestProvider(repository: db.bloodTestRepository);
    await bloodTests.fetchBloodTests();
    expect(bloodTests.labEntriesSortedDesc, isEmpty);
    await bloodTests.add(_test(2, 2), labResults: [_result('glucose', '95')]);
    expect(
        bloodTests.labEntriesSortedDesc['glucose']!.single.result.value, '95');
    expect(bloodTests.labResultsOf(_test(1, 1)), isEmpty);

    selectedPerson = yourself;
    bloodTests = BloodTestProvider(repository: db.bloodTestRepository);
    await bloodTests.fetchBloodTests();
    expect(
        bloodTests.labEntriesSortedDesc['glucose']!.single.result.value, '90');
  });

  test("other markers change nothing for Mona's two values and calibration",
      () async {
    final now = DateTime.utc(2026, 3, 20, 8);
    final intakes = [
      anInjection(id: 1, takenDateTime: now.subtract(const Duration(days: 14))),
      anInjection(id: 2, takenDateTime: now.subtract(const Duration(days: 7))),
    ];
    double factor() => calculateFactor(
          bloodTests.estradiolTestsSortedDesc,
          intakes,
          true,
        );
    await bloodTests.add(_test(1, 18, estradiol: '400'));
    final before = factor();
    expect(before, isNot(1.0));

    await bloodTests.add(_test(2, 19), labResults: [
      _result('igf1', '100', unit: 'ng/mL'),
      _result('estradiol metabolite', '9000', unit: 'pg/mL'),
    ]);

    expect(factor(), before);
    expect(
      calculateFactor(bloodTests.bloodTestsSortedDesc, intakes, true),
      before,
    );
    expect(bloodTests.latestEstradiolLevel(EstradiolUnit.pg_mL)!.value,
        Decimal.fromInt(400));
    expect(bloodTests.latestTestosteroneLevel(TestosteroneUnit.ng_dL), isNull);
    expect(
      bloodTests.levelEntries(
          Hormone.estradiol, EstradiolUnit.pg_mL, TestosteroneUnit.ng_dL),
      hasLength(1),
    );
  });

  test("each of Mona's two values counts once, with or without the other",
      () async {
    final tests = [
      _test(1, 1, estradiol: '100', testosterone: '20'),
      _test(2, 2, estradiol: '110'),
      _test(3, 3, testosterone: '30'),
      _test(4, 4),
    ];
    for (final test in tests) {
      await bloodTests.add(test, labResults: [_result('Estradiol', '999')]);
    }
    List<String> levels(Hormone hormone) => [
          for (final entry in bloodTests.levelEntries(
              hormone, EstradiolUnit.pg_mL, TestosteroneUnit.ng_dL))
            '${entry.value.value}',
        ];
    void expectAll() {
      expect(bloodTests.bloodTestsSortedDesc, tests.reversed);
      expect(levels(Hormone.estradiol), ['110', '100']);
      expect(levels(Hormone.testosterone), ['30', '20']);
      expect(bloodTests.labEntriesSortedDesc['estradiol'], hasLength(4));
    }

    expectAll();
    final backup = await (await backups.writeBackup('backup')).readAsBytes();
    await backups.restore(BackupService.restorable(backup));
    await bloodTests.fetchBloodTests();
    expectAll();
  });

  test('a backup brings values and report back', () async {
    await bloodTests.add(_test(1, 1), labResults: [
      _result('crp', '0.60', bound: LabBound.below, referenceRange: '< 5.0'),
      _result('Marker', '3'),
    ]);
    final file = await attach(1);
    final before = await db.dump();
    final backup = await (await backups.writeBackup('backup')).readAsBytes();
    await bloodTests.deleteBloodTest(_test(1, 1));
    expect(stored(), isEmpty);

    await backups.restore(BackupService.restorable(backup));

    expect(await db.dump(), before);
    expect(stored(), [file.fileName]);

    await backups.restore(BackupService.restorable(backup));
    expect(await db.dump(), before);
    expect(stored(), [file.fileName]);
  });

  test('a backup with a value that is no number changes nothing', () async {
    await bloodTests.add(_test(1, 1), labResults: [_result('glucose', '90')]);
    final zip = ZipDecoder()
        .decodeBytes(await (await backups.writeBackup('backup')).readAsBytes());
    final content =
        jsonDecode(utf8.decode(zip.find('nikki.json')!.readBytes()!)) as Map;
    ((content['data'] as Map)['nikki_lab_results'] as List).single['value'] =
        'ninety';
    final before = await db.dump();

    await expectLater(
      () => backups
          .restore(BackupService.restorable(utf8.encode(jsonEncode(content)))),
      throwsA(isA<FormatException>()),
    );
    expect(await db.dump(), before);
  });

  test('a report outlives a change of its test and needs one', () async {
    final test = _test(1, 1);
    await bloodTests.add(test, labResults: [_result('glucose', '90')]);
    await Future.wait([
      attach(1),
      bloodTests.updateBloodTest(test.copyWith(notes: 'Fasting'),
          labResults: [_result('glucose', '91')]),
    ]);
    expect(stored(), hasLength(1));
    expect(supplies.filesOf(FileHolder.bloodTest, 1), hasLength(1));
    expect(await values(), ['91']);

    await bloodTests.deleteBloodTest(test);
    await expectLater(attach(1), throwsA(isA<DatabaseException>()));
    expect(stored(), isEmpty);
    expect(await db.query('nikki_files'), isEmpty);
  });

  test('the same backup of Mona twice adds nothing, for any person', () async {
    await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
    selectedPerson = 7;
    addTearDown(() => selectedPerson = yourself);
    final rows = (await const MonaBackup().read(
      utf8.encode(jsonEncode(monaBackup(currentDatabaseVersion))),
      dayStart: 240,
    ))!
        .rows;
    await (await Merge.prepare(db, 'mona', rows, person: 7))
        .apply({}, preferences);
    bloodTests = BloodTestProvider(repository: db.bloodTestRepository);
    await bloodTests.fetchBloodTests();
    final test = bloodTests.bloodTestsSortedDesc.first;
    await bloodTests
        .updateBloodTest(test, labResults: [_result('glucose', '90')]);
    final before = await db.dump();

    await (await Merge.prepare(db, 'mona', rows, person: 7))
        .apply({}, preferences);

    final after = await db.dump();
    for (final table in ['blood_tests', 'nikki_lab_results', 'nikki_owners']) {
      expect(after[table], before[table], reason: table);
    }
    bloodTests = BloodTestProvider(repository: db.bloodTestRepository);
    await bloodTests.fetchBloodTests();
    expect(bloodTests.labEntriesSortedDesc.keys, ['glucose']);
    selectedPerson = yourself;
    bloodTests = BloodTestProvider(repository: db.bloodTestRepository);
    await bloodTests.fetchBloodTests();
    expect(bloodTests.labEntriesSortedDesc, isEmpty);
  });

  test("a backup of Mona keeps the values of a blood test it changes",
      () async {
    final backup = monaBackup(currentDatabaseVersion);
    final row = rowsOf(backup, 'blood_tests').first;
    final id = row['id'] as int;
    Future<Merge> prepare() async => Merge.prepare(
          db,
          'mona',
          (await const MonaBackup().read(
            utf8.encode(jsonEncode(backup)),
            dayStart: 240,
          ))!
              .rows,
        );
    await (await prepare()).apply({}, preferences);
    await bloodTests.fetchBloodTests();
    final test =
        bloodTests.bloodTestsSortedDesc.firstWhere((it) => it.id == id);
    await bloodTests
        .updateBloodTest(test, labResults: [_result('glucose', '90')]);
    await attach(id);

    row['notes'] = 'Changed in Mona';
    final merge = await prepare();
    await merge.apply({
      ...merge.rows.where((it) => it.table == 'blood_tests'),
    }, preferences);

    expect((await db.bloodTests())[id]!.notes, 'Changed in Mona');
    expect(await values(), ['90']);
    expect((await db.query('nikki_files')).single['bloodTestId'], id);
  });
}
