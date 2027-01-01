import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart' show Locale, TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/vial_store.dart';
import 'package:mona/theme/custom_theme_settings.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:rational/rational.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';
import 'import/mona_backups.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  late Database db;
  late PreferencesService preferences;
  late BackupService backups;

  setUp(() async {
    PackageInfo.setMockInitialValues(
        appName: 'Nikki',
        packageName: 'net.ccbluex.nikki',
        version: '0.2.0',
        buildNumber: '200',
        buildSignature: '');
    SharedPreferences.setMockInitialValues({'language_tag': 'de'});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    backups = BackupService(preferences);

    final incoming =
        await const MonaBackup().read(asFile(monaBackup(27)), dayStart: 240);
    await (await Merge.prepare(db, 'mona', incoming!.rows))
        .apply({}, preferences);
    await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
    await db.insert('nikki_owners', {
      'id': 1,
      'tableName': 'medication_intakes',
      'rowId': pill,
      'person': 7
    });
    await db.insert(
      'nikki_skipped_doses',
      SkippedDose(
        scheduleId: pills,
        date: Date(year: 2026, day: 19),
        time: const TimeOfDay(hour: 8, minute: 0),
        reason: 'Travelling',
      ).toMap(),
    );
    await db.insert('nikki_intake_details', {'id': pill, 'extraDoseCounts': 1});
    final group = SiteGroup(name: 'Belly', sites: const [
      PresetPlacement(PlacementPreset.leftAbdomen),
      CustomPlacement('Navel'),
    ]);
    await db.insert('nikki_site_groups', group.toMap());
    await db.insert('nikki_owners', {
      'id': 2,
      'tableName': 'nikki_site_groups',
      'rowId': group.id,
      'person': 7
    });
    await db.insert('nikki_schedule_states',
        ScheduleState(scheduleId: pills, siteGroup: group.id).toMap());
    await db.insert('nikki_mixing_liquids', {'id': 8, 'volume': '30'});
    await VialStore(db).addLiquid(VialLiquid(
      id: 9,
      vialId: vial,
      bottleId: 8,
      volume: Rational.parse('0.4'),
      time: DateTime.utc(2026, 1, 25),
    ));
    final check = SymptomCheck(
      person: yourself,
      firstDay: Date(year: 2026, day: 13),
      lastDay: Date(year: 2026, day: 20),
      feltFine: false,
    );
    await SymptomProvider(db: db).add(
      Symptom(
        id: 904,
        name: 'nausea',
        days: [Date(year: 2026, day: 19)],
        impact: SymptomImpact.noticed,
        checkId: check.id,
      ),
      check: check,
    );
    await preferences.setHrtStartDate(Date(year: 2024, month: 2));
    await preferences.setLogicalDayStart(const TimeOfDay(hour: 6, minute: 0));
  });
  tearDown(() => logicalDayStartMinutes = 240);

  Future<Map<String, dynamic>> backup() async =>
      jsonDecode(await backups.backupJson());

  Future<void> restore(Map<String, dynamic> content) => backups
      .restore(BackupService.restorable(utf8.encode(jsonEncode(content))));

  Future<void> writeSomethingElse() async {
    await db.delete('nikki_skipped_doses');
    await db.delete('nikki_site_groups');
    await db.delete('nikki_symptom_checks');
    await db.delete('nikki_symptoms');
    await db.delete('medication_intakes');
    await db.delete('supply_items', where: 'id = ?', whereArgs: [vial]);
    await db.insert('medication_schedules', {
      ...rowOf(monaBackup(27), 'medication_schedules', pills),
      'id': 99,
    });
    await db.insert('nikki_people', {'id': 8, 'name': 'Alex'});
    await preferences.setHrtStartDate(null);
    await preferences.setLogicalDayStart(const TimeOfDay(hour: 0, minute: 0));
    await preferences.setSavedLanguageTag('en');
    await preferences.setNotificationsEnabled(true);
  }

  test('names the app and every step of the schema', () async {
    final content = await backup();

    expect(content['metadata'], {
      'app': 'nikki',
      'app_version': '0.2.0',
      'database_version': currentDatabaseVersion,
      'nikki_schema': unorderedEquals(nikkiSteps.keys),
      'export_date': isA<String>(),
    });
    expect(
        (content['data'] as Map).keys, unorderedEquals(await diaryTables(db)));
  });

  test('holds the settings of the app and nothing else of the device',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daily_backup_folder', 'content://folder');
    await prefs.setString('session', 'token');

    final content = await backup();

    expect(content['preferences'], {'language_tag': 'de'});
    expect(jsonEncode(content), isNot(contains('token')));
    expect(jsonEncode(content), isNot(contains('content://')));
  });

  test('restoring brings back the diary exactly', () async {
    final content = await backup();
    final diary = await db.dump();
    await writeSomethingElse();

    await restore(content);

    expect(await db.dump(), diary);
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    expect(preferences.hrtStartDate, Date(year: 2024, month: 2));
    expect(logicalDayStartMinutes, 360);
    expect(preferences.savedLanguageTag, 'de');
    expect(preferences.notificationsEnabled, isFalse);
    expect(preferences.placementsList, hasLength(2));
  });

  test('pens, sprays and the new ways to take a dose come back', () async {
    final store = VialStore(db);
    for (final (id, pen, strength, route) in [
      (0, PenKind.clicks, '0.05', AdministrationRoute.injection),
      (0, PenKind.doses, '2.5', AdministrationRoute.injection),
      (0, PenKind.volume, '5', AdministrationRoute.injection),
      (0, null, '0.1', AdministrationRoute.intranasal),
      (0, null, '1', AdministrationRoute.other),
    ]) {
      expect(
        await store.addVials(Vial(
          id: id,
          stage: VialStage.inUse,
          name: pen?.name ?? route.name,
          molecule: const Molecule(name: 'tirzepatide', massUnit: 'mg'),
          administrationRoute: route,
          amount: Decimal.fromInt(15),
          startStrength: Rational.parse(strength),
          pen: pen,
          sprayVolume: route == AdministrationRoute.intranasal
              ? Rational.parse('0.1')
              : null,
        )),
        isNull,
      );
    }
    final [supply] = await db.query('supply_items', where: "name = 'clicks'");
    await db.insert('nikki_intake_supplies', {
      'id': 83,
      'intakeId': firstDose,
      'supplyItemId': supply['id'],
      'amount': '2.4',
      'strength': '0.05',
      'measure': Measure.clicks.name,
    });
    await db.update('medication_intakes', {'injectionType': 'intravenous'},
        where: 'id = ?', whereArgs: [firstDose]);
    for (final (id, route) in [(81, 'intranasal'), (82, 'other')]) {
      await db.insert(
        'medication_schedules',
        MedicationScheduleMapper.fromMap({
          ...rowOf(monaBackup(27), 'medication_schedules', pills),
          'id': id,
          'administrationRoute': route,
        }).toMap(),
      );
    }
    final diary = await db.dump();
    final content = await backup();
    await writeSomethingElse();
    await db.delete('nikki_vials');
    await db.delete('nikki_intake_supplies');

    await restore(content);

    expect(await db.dump(), diary);
    expect(
      [
        for (final row in await db.query('nikki_vials',
            where: 'supplyItemId != ?', whereArgs: [vial], orderBy: 'id'))
          (row['pen'], row['sprayVolume']),
      ],
      unorderedEquals([
        ('clicks', null),
        ('doses', null),
        ('volume', null),
        (null, '1/10'),
        (null, null),
      ]),
    );
    final intake = MedicationIntakeMapper.fromMap((await db.query(
      'medication_intakes',
      where: 'id = ?',
      whereArgs: [firstDose],
    ))
        .single);
    expect(intake.injectionType, InjectionType.intravenous);
  });

  test('restoring shows your own diary', () async {
    final content = await backup();
    await db.insert('nikki_people', {'id': 9, 'name': 'Kim'});
    final household = await Household.open(preferences);
    household.show(9);

    await restore(content);
    await household.reload();

    expect(household.shown, household.yours);
    final (
      :intakes,
      schedules: _,
      supplies: _,
      bloodTests: _,
      measurements: _,
      meals: _
    ) = await db.providers(preferences);
    expect({for (final it in intakes.intakes) it.id}, {firstDose, lateDose});
  });

  test('a file imported before the backup still changes nothing after it',
      () async {
    await restore(await backup());
    final diary = await db.dump();

    final incoming =
        await const MonaBackup().read(asFile(monaBackup(27)), dayStart: 360);
    final merge = await Merge.prepare(db, 'mona', incoming!.rows);
    await merge.apply({}, preferences);

    expect({for (final row in merge.rows) row.state}, {MergeState.present});
    expect(await db.dump(), diary);
  });

  test('a backup from before a step gets its tables', () async {
    final content = await backup();
    (content['metadata']['nikki_schema'] as List).remove('imported rows');
    (content['data'] as Map).remove('nikki_imported_rows');

    await restore(content);

    expect(await db.query('nikki_imported_rows'), isEmpty);
    expect(await db.intakes(), hasLength(3));
  });

  test('a backup from before the vials gets the strength of its doses',
      () async {
    final content = await backup();
    (content['metadata']['nikki_schema'] as List).removeWhere({
      'vials',
      'batches',
      'files',
      'lab results',
      'pens',
      'photos',
      'notes',
      'injection types',
      'colors',
      'adjustment notes',
    }.contains);
    (content['data'] as Map).removeWhere((table, _) => const {
          'nikki_vials',
          'nikki_mixing_liquids',
          'nikki_vial_liquids',
          'nikki_intake_supplies',
          'nikki_batches',
          'nikki_files',
          'nikki_lab_results',
          'nikki_photos',
        }.contains(table));
    for (final row in content['data']['nikki_schedule_states'] as List) {
      (row as Map)
        ..remove('note')
        ..remove('injectionType')
        ..remove('color');
    }

    await restore(content);

    final intakes = await db.intakes();
    expect(
      {
        for (final row in await db.query('nikki_intake_supplies'))
          row['intakeId']: row['amount'],
      },
      {
        for (final intake in intakes.values)
          if (intake.medicationSupplyItemId != null)
            intake.id: '${intake.takenDose}',
      },
    );
  });

  test('a backup from an older Mona inside Nikki is brought up to date',
      () async {
    final content = await backup();
    final old = monaBackup(oldestImportableVersion);
    (content['metadata'] as Map)['database_version'] = oldestImportableVersion;
    (content['metadata']['nikki_schema'] as List)
      ..remove('supply adjustments')
      ..remove('adjustment notes');
    (content['data'] as Map).addAll(old['data'] as Map);
    (content['data'] as Map).remove('nikki_supply_adjustments');

    await restore(content);

    expect((await db.schedules())[injections]!.name, 'Injection');
  });

  group('changes nothing when', () {
    for (final (name, breakIt) in <(String, void Function(Map))>[
      (
        'a dose cannot be read',
        (data) => data['medication_intakes'][0]['takenDose'] = 'four',
      ),
      (
        'a dose points to a schedule that is gone',
        (data) => data['medication_intakes'][0]['scheduleId'] = 5,
      ),
      (
        'a setting belongs to nobody',
        (data) => data['nikki_settings'][0]['person'] = 5,
      ),
      (
        'two people have one id',
        (data) => data['nikki_people'].add(data['nikki_people'][0]),
      ),
    ]) {
      test(name, () async {
        final content = await backup();
        breakIt(content['data'] as Map);
        await writeSomethingElse();
        final diary = await db.dump();

        await expectLater(restore(content), throwsA(isA<FormatException>()));

        expect(await db.dump(), diary);
        expect(preferences.savedLanguageTag, 'en');
        await db.delete('medication_schedules');
      });
    }
  });

  test('a version nobody ever had is a damaged file', () async {
    final content = await backup();
    (content['metadata'] as Map)['database_version'] = 2;

    await expectLater(() => restore(content), throwsA(isA<FormatException>()));
  });

  group('with files', () {
    final photo = Uint8List.fromList([0xFF, 0xD8, 0xFF, 1, 2, 3]);
    late StoredFile file;
    late FileStore files;

    setUp(() async {
      files = await FileStore.open(db);
      final source = File('${files.folder.parent.path}/picked')
        ..writeAsBytesSync(photo);
      file = (await files.add(FileHolder.bottle, 8,
          path: source.path, name: 'label.jpg'))!;
    });

    Future<Uint8List> zip() async =>
        (await backups.writeBackup('backup')).readAsBytes();

    test('they come back into an empty app', () async {
      final backup = await zip();
      final before = await db.dump();
      await db.delete('nikki_mixing_liquids');
      await files.sweep();
      expect(files.on(file).existsSync(), isFalse);

      await backups.restore(BackupService.restorable(backup));

      expect(await db.dump(), before);
      expect(files.on(file).readAsBytesSync(), photo);
      expect(files.folder.listSync(), hasLength(1));
    });

    test('files that came later go with their rows', () async {
      final old = await backup();
      await restore(old);
      expect(files.on(file).existsSync(), isTrue);

      final empty = await backup();
      (empty['data'] as Map)['nikki_files'] = [];
      await restore(empty);
      expect(files.folder.listSync(), isEmpty);
    });

    test('a backup without the new tables is restored', () async {
      final old = await backup();
      (old['metadata']['nikki_schema'] as List).removeWhere({
        'batches',
        'files',
        'lab results',
        'pens',
        'photos',
        'notes',
        'injection types',
        'colors',
        'adjustment notes',
      }.contains);
      final data = old['data'] as Map
        ..remove('nikki_files')
        ..remove('nikki_lab_results')
        ..remove('nikki_photos')
        ..remove('nikki_batches');
      for (final (table, columns) in [
        ('nikki_schedule_states', ['note', 'injectionType', 'color']),
        ('nikki_vials', ['batchId', 'discardOn', 'note']),
        ('nikki_mixing_liquids', ['batchId', 'expiresOn', 'stage', 'note']),
      ]) {
        for (final row in data[table] as List) {
          columns.forEach((row as Map).remove);
        }
      }

      await restore(old);

      expect((await VialStore(db).bottles()).single.stage, VialStage.inUse);
      expect(files.folder.listSync(), isEmpty);
    });

    test('a photo that is not on the phone does not stop the backup', () async {
      files.on(file).deleteSync();

      await backups.restore(BackupService.restorable(await zip()));

      expect(await files.files(), hasLength(1));
      expect(files.on(file).existsSync(), isFalse);
    });

    test('a damaged photo changes nothing', () async {
      final damaged = await zip();
      final at = _indexOf(damaged, photo);
      damaged[at + 4] = 99;
      final before = await db.dump();

      await expectLater(backups.restore(BackupService.restorable(damaged)),
          throwsA(isA<FormatException>()));

      expect(await db.dump(), before);
      expect(files.on(file).readAsBytesSync(), photo);
      expect(files.folder.listSync(), hasLength(1));
    });

    test('a cut zip is damaged', () async {
      final cut = Uint8List.sublistView(await zip(), 0, 200);

      expect(
          () => BackupService.restorable(cut), throwsA(isA<FormatException>()));
    });

    test('a zip broken anywhere is said to be damaged', () async {
      final whole = await zip();
      for (var at = whole.length - 300; at < whole.length; at++) {
        for (final value in [0, 0x7F, 0xFF]) {
          final broken = Uint8List.fromList(whole)..[at] = value;
          try {
            BackupService.restorable(broken);
          } on FormatException catch (error) {
            expect(error.message, isNotEmpty);
          }
        }
      }
    });

    test('nothing is written outside the folder', () async {
      final json = await backups.backupJson();
      final evil = Archive()
        ..addFile(ArchiveFile.string('nikki.json', json))
        ..addFile(ArchiveFile.string('../x', 'x'))
        ..addFile(ArchiveFile.string('files/../../x', 'x'));

      await backups.restore(BackupService.restorable(
          Uint8List.fromList(ZipEncoder().encode(evil))));

      expect(files.folder.listSync().single.path, files.on(file).path);
      expect(File('${files.folder.parent.path}/x').existsSync(), isFalse);
      expect(
          File('${files.folder.parent.parent.path}/x').existsSync(), isFalse);
    });

    test('only the newest file waits in the cache', () async {
      final first = await backups.writeBackup('backup');
      await withClock(
          Clock.fixed(DateTime(2031)), () => backups.writeBackup('backup'));

      expect(first.existsSync(), isFalse);
      expect(first.parent.listSync(), hasLength(1));
    });

    test('import says that Restore is for it', () async {
      await expectLater(
        const MonaBackup().read(await zip(), dayStart: 240),
        throwsA(isA<FormatException>()
            .having((it) => it.message, 'message', t.importIsNikkiBackup)),
      );
    });
  });

  group('refuses', () {
    Matcher saying(String message) => throwsA(isA<FormatException>()
        .having((error) => error.message, 'message', message));

    test('a file that is no backup', () {
      expect(() => BackupService.restorable(Uint8List(3)),
          saying(t.restoreNoBackup));
    });

    test("Mona's backup", () {
      expect(() => BackupService.restorable(asFile(monaBackup(27))),
          saying(t.restoreIsMonaBackup));
    });

    test('a backup with steps of a newer Nikki', () async {
      final content = await backup();
      (content['metadata']['nikki_schema'] as List).add('from the future');

      expect(() => BackupService.restorable(asFile(content)),
          saying(t.restoreNewerNikki));
    });

    test('a backup with a newer version of Mona', () async {
      final content = await backup();
      (content['metadata'] as Map)['database_version'] =
          currentDatabaseVersion + 1;

      expect(() => BackupService.restorable(asFile(content)),
          saying(t.restoreNewerNikki));
    });
  });

  test('molecules and sites travel with the backup', () async {
    await preferences.addCustomMolecule(aMolecule(name: 'nulcac2'));
    await preferences.setHalfLife(
        aMolecule(name: 'semaglutide'), Decimal.fromInt(150));
    final content = await backup();
    await preferences.removeCustomMolecule('nulcac2');
    await preferences.setHalfLife(aMolecule(name: 'semaglutide'), null);

    await restore(content);

    expect(preferences.customMolecules, [aMolecule(name: 'nulcac2')]);
    expect(preferences.compoundByKey('semaglutide')!.halfLifeHours,
        Decimal.fromInt(150));
  });

  test('every device setting round-trips through backup and restore', () async {
    await preferences.setNotificationsEnabled(true);
    await preferences.setSavedLanguageTag('de');
    await preferences.setAutoCheckUpdatesEnabled(true);
    await preferences.setHrtCounterEnabled(true);
    await preferences.setSlimeModeEnabled(true);
    await preferences.setCustomThemeEnabled(true);
    const theme = CustomThemeSettings(seedArgb: 0xFF123456);
    await preferences.setCustomTheme(theme);

    final content = await backup();

    await preferences.setNotificationsEnabled(false);
    await preferences.setSavedLanguageTag('en');
    await preferences.setAutoCheckUpdatesEnabled(false);
    await preferences.setHrtCounterEnabled(false);
    await preferences.setSlimeModeEnabled(false);
    await preferences.setCustomThemeEnabled(false);
    await preferences.setCustomTheme(const CustomThemeSettings());

    await restore(content);

    expect(preferences.notificationsEnabled, isTrue);
    expect(preferences.savedLanguageTag, 'de');
    expect(preferences.autoCheckUpdatesEnabled, isTrue);
    expect(preferences.hrtCounterEnabled, isTrue);
    expect(preferences.slimeModeEnabled, isTrue);
    expect(preferences.customThemeEnabled, isTrue);
    expect(preferences.customTheme.seedArgb, 0xFF123456);
  });

  test('every preference key belongs to either the diary or the device', () {
    final source =
        File('lib/services/preferences_service.dart').readAsStringSync();
    final keyPattern =
        RegExp(r'''static const(?: String)? (\w+Key) = ['"]([^'"]+)['"];''');
    final namesToValues = {
      for (final match in keyPattern.allMatches(source))
        match.group(1)!: match.group(2)!,
    };
    final defined = namesToValues.values.toSet()..remove('units');
    final listPattern = RegExp(r'static const _(diary|device)Keys = [\s\S]*?;',
        multiLine: true);
    final listed = <String>{};
    for (final block in listPattern.allMatches(source)) {
      for (final name in RegExp(r'\w+Key').allMatches(block.group(0)!)) {
        final value = namesToValues[name.group(0)!];
        if (value != null) listed.add(value);
      }
    }

    expect(defined, hasLength(greaterThan(10)));
    expect(defined.difference(listed), isEmpty);
  });

  test('LocaleProvider.reload updates locale from preferences', () async {
    final provider = LocaleProvider(preferences);
    var notified = 0;
    provider.addListener(() => notified++);

    await preferences.setDeviceSettings({'language_tag': 'en'});
    provider.reload();

    expect(provider.locale, const Locale('en'));
    expect(notified, 1);
  });

  test('wrong-typed device settings in a backup are left out', () async {
    final content = await backup();
    content['preferences'] = {
      'notifications_enabled': 'yes',
      'language_tag': true,
      'custom_theme_settings': true,
    };

    await restore(content);

    expect(preferences.notificationsEnabled, isFalse);
    expect(preferences.savedLanguageTag, isNull);
    expect(preferences.customTheme, const CustomThemeSettings());
  });

  group('rejects a damaged Nikki backup when', () {
    test('database version is too old before confirmation', () async {
      final content = await backup();
      (content['metadata'] as Map)['database_version'] = 2;

      expect(() => BackupService.restorable(asFile(content)),
          throwsA(isA<FormatException>()));
    });

    for (final (name, breakIt) in <(String, void Function(Map))>[
      (
        'nikki_schema is missing',
        (content) => (content['metadata'] as Map).remove('nikki_schema'),
      ),
      (
        'nikki_schema is not a list',
        (content) => (content['metadata'] as Map)['nikki_schema'] = 'people',
      ),
      (
        'nikki_schema has a non-string entry',
        (content) => (content['metadata'] as Map)['nikki_schema'] = [1],
      ),
      (
        'preferences is not a map',
        (content) => content['preferences'] = 'not a map',
      ),
      (
        'data is missing a table',
        (content) => (content['data'] as Map).remove('medication_intakes'),
      ),
      (
        'data has an unknown table',
        (content) => (content['data'] as Map)['cycles'] = [],
      ),
      (
        'data has an unknown column',
        (content) => ((content['data'] as Map)['medication_intakes'] as List)[0]
            ['extra'] = 'x',
      ),
      (
        'person 0 is missing',
        (content) {
          final data = content['data'] as Map;
          data['nikki_people'] = [];
          data['nikki_settings'] = [];
          data['nikki_owners'] = [];
          data['nikki_imported_rows'] = [];
        },
      ),
      (
        'an INTEGER column has a String',
        (content) => ((content['data'] as Map)['nikki_owners'] as List)[0]
            ['rowId'] = 'not_an_int',
      ),
      (
        'a TEXT column has an int',
        (content) => ((content['data'] as Map)['medication_intakes'] as List)[0]
            ['notes'] = 12345,
      ),
    ]) {
      test(name, () async {
        final content = await backup();
        breakIt(content);
        await writeSomethingElse();
        final diary = await db.dump();

        await expectLater(
          () async =>
              backups.restore(BackupService.restorable(asFile(content))),
          throwsA(isA<FormatException>()),
        );

        expect(await db.dump(), diary);
      });
    }
  });

  test('what is deleted while a backup is written is still in it', () async {
    final before = await db.dump();
    final backup = backups.backupJson();
    await Future<void>.delayed(Duration.zero);
    await db.delete('medication_intakes');

    final data = (jsonDecode(await backup) as Map)['data'] as Map;
    expect(before['medication_intakes'], isNotEmpty);
    expect(data['medication_intakes'],
        hasLength(before['medication_intakes']!.length));
    expect((await db.dump())['medication_intakes'], isEmpty);
  });

  test('the chosen rows and the shaded compound round-trip through backup',
      () async {
    await preferences.setOverviewRows(['weight', 'lab:gone:x', 'doses']);
    await preferences.setShadedCompound('biotin');
    final content = await backup();
    await preferences.setOverviewRows(null);
    await preferences.setShadedCompound(null);

    await restore(content);

    expect(preferences.overviewRows, ['weight', 'lab:gone:x', 'doses']);
    expect(preferences.shadedCompound, 'biotin');
  });

  test('the progress in the course round-trips through backup', () async {
    await preferences.setLessonDone('iu', isDone: true);
    await preferences.setLessonDone('mixing', isDone: true);
    await preferences.setLessonDone('iu', isDone: false);
    await preferences.setLastLesson('storage');
    final content = await backup();
    await preferences.setLessonDone('iu', isDone: true);
    await preferences.setLastLesson('iu');

    await restore(content);

    expect(preferences.doneLessons, {'mixing'});
    expect(preferences.lastLesson, 'storage');
  });

  test('measurements and per-person body settings round-trip through backup',
      () async {
    await db.measurementRepository.insert(Measurement(
      id: 901,
      time: DateTime(2026, 10, 12, 7, 15),
      kind: MeasurementKind.weight,
      value: 74.6,
      unit: 'kg',
      source: 'csv',
      key: '2026-10-12T07:15:00.000/weight/kg',
    ));
    await db.measurementRepository.insert(Measurement(
      id: 902,
      time: DateTime(2026, 10, 12, 7, 15),
      kind: MeasurementKind.waistWho,
      value: 80.5,
      unit: 'cm',
      source: 'manual',
    ));
    await preferences.setHeightCm(172.0);
    await preferences.setGoalWeightKg(68.0, startKg: 74.6);
    await preferences.setWeightUnit(WeightUnit.lb);
    await preferences.setLengthUnit(LengthUnit.inch);
    await preferences.setNavyFormula(NavyFormulaChoice.women);

    final before = await db.dump();
    final content = await backup();

    await db.delete('nikki_measurements');
    await preferences.setHeightCm(null);
    await preferences.setGoalWeightKg(null);
    await preferences.setWeightUnit(WeightUnit.kg);
    await preferences.setLengthUnit(LengthUnit.cm);
    await preferences.setNavyFormula(NavyFormulaChoice.both);

    await restore(content);

    expect(await db.dump(), before);
    expect(preferences.heightCm, 172.0);
    expect(preferences.goalWeightKg, 68.0);
    expect(preferences.goalStartKg, 74.6);
    expect(preferences.weightUnit, WeightUnit.lb);
    expect(preferences.lengthUnit, LengthUnit.inch);
    expect(preferences.navyFormula, NavyFormulaChoice.women);
  });

  test('restores a v0.2.0 backup without measurements and rejects a bad row',
      () async {
    final content = await backup();
    (content['metadata']['nikki_schema'] as List).remove('measurements');
    (content['data'] as Map).remove('nikki_measurements');

    await restore(content);
    expect(await db.query('nikki_measurements'), isEmpty);

    await db.measurementRepository.insert(Measurement(
      id: 903,
      time: DateTime(2026, 10, 12, 7, 15),
      kind: MeasurementKind.weight,
      value: 74.6,
      unit: 'kg',
    ));
    final bad = await backup();
    ((bad['data'] as Map)['nikki_measurements'] as List)[0]['time'] = 'bogus';
    await expectLater(restore(bad), throwsA(isA<FormatException>()));
  });

  test('restores a backup from before symptoms and rejects an unknown impact',
      () async {
    final old = await backup();
    (old['metadata']['nikki_schema'] as List).remove('symptoms');
    (old['data'] as Map)
      ..remove('nikki_symptoms')
      ..remove('nikki_symptom_checks');
    final bad = await backup();
    ((bad['data'] as Map)['nikki_symptoms'] as List)[0]['impact'] = 'bogus';

    await expectLater(restore(bad), throwsA(anything));
    expect(await db.query('nikki_symptoms'), hasLength(1));
    await restore(old);
    expect(await db.query('nikki_symptoms'), isEmpty);
    expect(await db.query('nikki_symptom_checks'), isEmpty);
  });

  test('keeps a measurement of a kind that only a newer Nikki knows', () async {
    await db.measurementRepository.insert(Measurement(
      id: 903,
      time: DateTime(2026, 10, 12, 7, 15),
      kind: MeasurementKind.weight,
      value: 74.6,
      unit: 'kg',
    ));
    final newer = await backup();
    ((newer['data'] as Map)['nikki_measurements'] as List)[0]['kind'] =
        'of_tomorrow';
    await restore(newer);
    expect(
        (await db.query('nikki_measurements')).single['kind'], 'of_tomorrow');
  });

  test('refuses a broken row even when its kind is unknown', () async {
    await db.measurementRepository.insert(Measurement(
      id: 904,
      time: DateTime(2026, 10, 12, 7, 15),
      kind: MeasurementKind.weight,
      value: 74.6,
      unit: 'kg',
    ));
    final before = await db.dump();
    for (final (field, value) in [
      ('time', 'bogus'),
      ('kind', ''),
      ('kind', 'Not a kind'),
    ]) {
      final broken = await backup();
      (((broken['data'] as Map)['nikki_measurements'] as List)[0] as Map)
        ..['kind'] = 'of_tomorrow'
        ..[field] = value;
      await expectLater(restore(broken), throwsA(isA<FormatException>()),
          reason: '$field $value');
    }
    expect(await db.dump(), before);
  });
}

int _indexOf(Uint8List bytes, Uint8List part) {
  for (var i = 0;; i++) {
    if (listEquals(bytes.sublist(i, i + part.length), part)) return i;
  }
}
