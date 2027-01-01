import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/services/backup_file.dart';
import 'package:mona/services/backup_folder.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/vial_store.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../fixtures.dart';
import '../photos.dart';
import '../schedule_table.dart' show mg;

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('net.ccbluex.nikki/backup_folder');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Database db;
  late PreferencesService preferences;
  late BackupService backups;
  late PhotoProvider photos;
  late FileStore store;
  late Directory folder;
  late Directory besides;
  late int written;
  late bool isFull;
  late bool dies;
  String? staysForever;

  setUp(() async {
    PackageInfo.setMockInitialValues(
        appName: 'Nikki',
        packageName: 'net.ccbluex.nikki',
        version: '0.6.0',
        buildNumber: '600',
        buildSignature: '');
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    await db.insert('medication_schedules', aMedicationSchedule(id: 1).toMap());
    preferences = await PreferencesService.init();
    backups = BackupService(preferences);
    photos = PhotoProvider(db: db);
    await photos.fetchPhotos();
    store = await FileStore.open(db);
    folder = Directory.systemTemp.createTempSync('chosen');
    besides = Directory('${folder.path}/nikki_files');
    addTearDown(() => folder.deleteSync(recursive: true));
    written = 0;
    isFull = false;
    dies = false;
    staysForever = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'pick':
          return {'uri': folder.path, 'name': 'Nikki'};
        case 'write':
          final file = call.arguments as Map;
          if (isFull) throw PlatformException(code: 'backup_folder');
          final isBeside = file['isBeside'] as bool;
          if (isBeside) {
            besides.createSync();
            written++;
          }
          final to = join(
              isBeside ? besides.path : folder.path, file['name'] as String);
          File(file['path'] as String).copySync(to);
          if (dies && !isBeside) throw PlatformException(code: 'killed');
          return to;
        case 'list':
          return [
            for (final file in Directory(call.arguments as String)
                .listSync(recursive: true))
              if (file is File)
                {
                  'uri': file.path,
                  'name': basename(file.path),
                  'isFolder': false,
                  'size': file.lengthSync(),
                },
          ];
        case 'read':
          final file = call.arguments as Map;
          File(file['uri'] as String).copySync(file['path'] as String);
        case 'delete':
          if (call.arguments == staysForever) return false;
          File(call.arguments as String).deleteSync();
      }
      return true;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Uint8List picture(int seed) => jpegWithSecrets(
          picture: Uint8List.fromList([
        ...plainJpeg.take(plainJpeg.length - 2),
        ...[seed, 0xFF, 0xD9],
      ]));

  Future<void> addPhoto(int id, {int? seed, int person = yourself}) =>
      (person == yourself ? photos : PhotoProvider(db: db, person: person)).add(
          aPhoto(id, 3),
          path: aPickedPhoto(content: picture(seed ?? id)).path);

  Future<Uint8List> zip() async =>
      (await backups.writeBackup('backup')).readAsBytes();

  Map<String, Object?> diaryIn(List<int> zip) => jsonDecode(utf8
          .decode(ZipDecoder().decodeBytes(zip).find('nikki.json')!.content))
      as Map<String, Object?>;

  List<String> namesIn(List<int> zip) =>
      [for (final file in ZipDecoder().decodeBytes(zip)) file.name];

  Future<DailyBackup> open(int day) =>
      withClock(Clock.fixed(DateTime(2026, 1, 1).add(Duration(days: day))),
          () async {
        final daily = DailyBackup(backups);
        await daily.running;
        return daily;
      });

  Future<DailyBackup> chooseFolder() async {
    final daily = await open(0);
    await withClock(Clock.fixed(DateTime(2026, 1, 1)), daily.chooseFolder);
    return daily;
  }

  List<File> diaries() => folder.listSync().whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  List<String> besideNames() => besides.existsSync()
      ? [for (final file in besides.listSync()) basename(file.path)]
      : const [];

  Future<int> restoreNewest() async {
    final backup = BackupService.restorableIn(diaries().last);
    try {
      final files = {
        for (final file in await BackupFolder(folder.path, '').files())
          file.name: file.uri,
      };
      final missing = await backups.missingBesides(backup);
      return await backups.restore(backup, besides: {
        for (final MapEntry(key: file, value: name) in missing.entries)
          if (files[name] case final uri?) file: uri,
      });
    } finally {
      backup.close();
    }
  }

  group('in a backup file', () {
    test('nothing tells of a photo until it is switched on', () async {
      final sam = await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      await PhotoProvider(db: db, person: sam)
          .add(aPhoto(4711, 3, pose: 'Left arm'), path: aPickedPhoto().path);

      final backup = await zip();

      expect(namesIn(backup), ['nikki.json']);
      expect(jsonEncode(diaryIn(backup)), isNot(contains('Left arm')));
      expect(jsonEncode(diaryIn(backup)), isNot(contains('4711')));
    });

    test('switched on they come back into an empty app', () async {
      await preferences.setPhotosInBackups(true);
      await addPhoto(1);
      final content = photos.fileOf(aPhoto(1, 3))!.readAsBytesSync();
      final backup = await zip();
      await photos.deleteAll();
      await db.delete('nikki_settings');
      expect(store.folder.listSync(), isEmpty);

      expect(await backups.restore(BackupService.restorable(backup)), 0);

      await photos.fetchPhotos();
      expect(photos.fileOf(photos.photos.single)!.readAsBytesSync(), content);
      expect(preferences.photosInBackups, isTrue);
    });

    test('everybody decides for their own', () async {
      final sam = await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      await addPhoto(1);
      await preferences.of(sam).setPhotosInBackups(true);
      await addPhoto(2, person: sam);

      final data = diaryIn(await zip())['data'] as Map;

      expect([for (final row in data['nikki_photos']) row['id']], [2]);
      expect([for (final row in data['nikki_files']) row['photoId']], [2]);
      expect([for (final row in data['nikki_owners']) row['rowId']], [2]);
      final backup = BackupService.restorable(await zip());
      expect(backup.hasPhotosOf(yourself), isFalse);
      expect(backup.hasPhotosOf(sam), isTrue);
    });

    test('a backup without photos leaves those on the phone alone', () async {
      final sam = await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      final backup = await zip();
      await addPhoto(1);
      await addPhoto(2, person: sam);

      expect(await backups.restore(BackupService.restorable(backup)), 0);

      await photos.fetchPhotos();
      expect(photos.photos.single.id, 1);
      expect(photos.fileOf(photos.photos.single), isNotNull);
      final sams = PhotoProvider(db: db, person: sam);
      await sams.fetchPhotos();
      expect(sams.photos.single.id, 2);
      expect(sams.fileOf(sams.photos.single), isNotNull);
    });

    for (final (version, missing) in [
      (
        '0.4.0',
        [
          'batches',
          'files',
          'symptoms',
          'lab results',
          'pens',
          'photos',
          'notes',
          'injection types',
          'colors',
          'adjustment notes',
        ]
      ),
      (
        '0.5.0',
        [
          'batches',
          'files',
          'lab results',
          'pens',
          'photos',
          'notes',
          'injection types',
          'colors',
          'adjustment notes',
        ]
      ),
      (
        'before the photos',
        ['photos', 'notes', 'injection types', 'colors', 'adjustment notes']
      ),
    ]) {
      test('one of $version comes back beside the photos', () async {
        await VialStore(db).saveBottle(MixingLiquid(id: 8, volume: mg('30')));
        final pdf = File('${folder.path}/certificate.pdf')
          ..writeAsStringSync('%PDF-1.4 invented');
        await store.add(FileHolder.bottle, 8, path: pdf.path, name: 'c.pdf');
        final content = diaryIn(await zip());
        final data = content['data'] as Map<String, Object?>;
        final schema = (content['metadata'] as Map)['nikki_schema'] as List;
        schema.removeWhere(missing.contains);
        final old = await databaseFactory.openDatabase(inMemoryDatabasePath,
            options: OpenDatabaseOptions(singleInstance: false));
        addTearDown(old.close);
        for (final statement in historicalSchemaFor(currentDatabaseVersion)) {
          await old.execute(statement);
        }
        await applyNikkiSteps(old, only: schema);
        final known = await diaryTables(old);
        data.removeWhere((table, _) => !known.contains(table));
        for (final table in known) {
          final columns = {
            for (final column
                in await old.rawQuery('PRAGMA table_info($table)'))
              column['name'],
          };
          for (final row in data[table] as List) {
            (row as Map).removeWhere((column, _) => !columns.contains(column));
          }
        }
        final hasFiles = known.contains('nikki_files');
        final path = '${folder.path}/old.zip';
        await writeBackupZip(path, jsonEncode(content), {
          if (hasFiles)
            for (final file in await store.files())
              file.fileName: store.on(file).path,
        });
        await addPhoto(1);
        await db.delete('nikki_mixing_liquids');

        final backup = BackupService.restorableIn(File(path));
        addTearDown(backup.close);
        expect(backup.hasPhotosOf(yourself), isFalse);
        expect(await backups.missingBesides(backup), isEmpty);
        expect(await backups.restore(backup), 0);

        await photos.fetchPhotos();
        expect(photos.fileOf(photos.photos.single), isNotNull);
        expect(await db.query('nikki_mixing_liquids'), hasLength(1));
        expect(await store.files(holder: FileHolder.bottle),
            hasLength(hasFiles ? 1 : 0));
        expect(store.folder.listSync(), hasLength(hasFiles ? 2 : 1));
      });
    }

    test('photos of somebody the backup does not know go', () async {
      final backup = await zip();
      final sam = await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      await addPhoto(2, person: sam);

      await backups.restore(BackupService.restorable(backup));

      expect(await db.query('nikki_photos'), isEmpty);
      expect(await db.query('nikki_owners'), isEmpty);
      expect(store.folder.listSync(), isEmpty);
    });

    test('a backup with photos replaces them', () async {
      await preferences.setPhotosInBackups(true);
      await addPhoto(1);
      final backup = await zip();
      await addPhoto(2);

      await backups.restore(BackupService.restorable(backup));

      await photos.fetchPhotos();
      expect(photos.photos.single.id, 1);
      expect(store.folder.listSync(), hasLength(1));
    });

    test('is read from a file, zip or JSON', () async {
      await preferences.setPhotosInBackups(true);
      await addPhoto(1);
      final file = await backups.writeBackup('backup');
      final backup = BackupService.restorableIn(file);
      expect(backup.contentOf((await store.files()).single),
          photos.fileOf(aPhoto(1, 3))!.readAsBytesSync());
      backup.close();

      final json = File('${folder.path}/old.json')
        ..writeAsStringSync(await backups.backupJson());
      expect(BackupService.restorableIn(json).isNikkis, isTrue);
      final other = File('${folder.path}/other')
        ..writeAsStringSync('PK nothing');
      expect(() => BackupService.restorableIn(other),
          throwsA(isA<FormatException>()));
    });
  });

  group('beside the daily backups', () {
    setUp(() => preferences.setPhotosInBackups(true));

    test('each content lies once, whatever the number of backups', () async {
      await addPhoto(1);
      await addPhoto(2);
      await addPhoto(3, seed: 2);
      await chooseFolder();
      for (var day = 1; day < 10; day++) {
        expect((await open(day)).hasFailed, isFalse);
      }

      expect(diaries(), hasLength(7));
      expect(besideNames(), hasLength(2));
      expect(written, 2);
      for (final diary in diaries()) {
        expect(namesIn(diary.readAsBytesSync()), ['nikki.json']);
      }
    });

    test('no gallery takes them for pictures', () async {
      await addPhoto(1);
      await chooseFolder();

      expect(besideNames().single, matches(r'^nikki_[0-9a-f]+_[0-9a-f]{64}$'));
    });

    test('a deleted photo goes with the last backup that names it', () async {
      await addPhoto(1);
      await addPhoto(2);
      await chooseFolder();
      final gone = besideNames().toSet();
      await photos.delete(aPhoto(1, 3));
      for (var day = 1; day <= 6; day++) {
        await open(day);
      }
      expect(besideNames().toSet(), gone);

      await open(7);
      expect(besideNames(), hasLength(1));

      await photos.deleteAll();
      for (var day = 8; day <= 14; day++) {
        await open(day);
      }
      expect(besideNames(), isEmpty);
    });

    test('switched off, they leave the folder after seven backups', () async {
      await addPhoto(1);
      await chooseFolder();
      await preferences.setPhotosInBackups(false);
      for (var day = 1; day <= 7; day++) {
        await open(day);
      }

      expect(besideNames(), isEmpty);
      expect(photos.fileOf(aPhoto(1, 3))!.existsSync(), isTrue);
    });

    test('a backup that could not be deleted keeps its files', () async {
      await addPhoto(1);
      await chooseFolder();
      final first = diaries().single;
      await photos.deleteAll();
      staysForever = first.path;
      for (var day = 1; day <= 9; day++) {
        await open(day);
      }
      expect(first.existsSync(), isTrue);
      expect(besideNames(), hasLength(1));

      first.deleteSync();
      await open(10);
      expect(besideNames(), isEmpty);
    });

    test('a photo that could not be deleted goes the next day', () async {
      await addPhoto(1);
      await chooseFolder();
      await photos.deleteAll();
      staysForever = besides.listSync().single.path;
      for (var day = 1; day <= 9; day++) {
        await open(day);
      }
      expect(besideNames(), hasLength(1));

      staysForever = null;
      await open(10);
      expect(besideNames(), isEmpty);
    });

    test('a backup Nikki was killed after keeps its files', () async {
      await addPhoto(1);
      dies = true;
      await chooseFolder();
      final killed = diaries().single;
      dies = false;
      await photos.deleteAll();
      for (var day = 1; day <= 9; day++) {
        await open(day);
      }

      expect(killed.existsSync(), isTrue);
      expect(besideNames(), hasLength(1));

      killed.deleteSync();
      await open(10);
      expect(besideNames(), isEmpty);
    });

    test('files of another phone stay', () async {
      besides.createSync();
      final other = 'nikki_ab_${'0' * 64}';
      File('${besides.path}/$other').writeAsStringSync('x');
      await addPhoto(1);
      await chooseFolder();
      await photos.deleteAll();
      for (var day = 1; day <= 8; day++) {
        await open(day);
      }

      expect(besideNames(), [other]);
    });

    test('a missing or cut file is written again', () async {
      await addPhoto(1);
      await addPhoto(2);
      await chooseFolder();
      final files = besides.listSync().cast<File>();
      final whole = files.last.readAsBytesSync();
      files.first.deleteSync();
      files.last.writeAsBytesSync(whole.sublist(0, 20));

      await open(1);

      expect(besideNames(), hasLength(2));
      expect(files.last.readAsBytesSync(), whole);
    });

    test('a photo missing on the phone stays in the folder', () async {
      await addPhoto(1);
      await chooseFolder();
      photos.fileOf(aPhoto(1, 3))!.deleteSync();
      for (var day = 1; day <= 8; day++) {
        expect((await open(day)).hasFailed, isFalse);
      }
      expect(besideNames(), hasLength(1));

      expect(await restoreNewest(), 0);

      expect(photos.fileOf(aPhoto(1, 3))!.existsSync(), isTrue);
    });

    test('a folder that takes nothing is said to have failed', () async {
      await addPhoto(1);
      isFull = true;
      expect((await chooseFolder()).hasFailed, isTrue);
      expect(diaries(), isEmpty);

      isFull = false;
      expect((await open(0)).hasFailed, isFalse);
      expect(besideNames(), hasLength(1));
    });

    test('they come back into an empty app', () async {
      await addPhoto(1);
      await addPhoto(2);
      final before = photos.fileOf(aPhoto(2, 3))!.readAsBytesSync();
      await chooseFolder();
      await photos.deleteAll();

      expect(await restoreNewest(), 0);

      await photos.fetchPhotos();
      expect(photos.photos, hasLength(2));
      expect(photos.fileOf(aPhoto(2, 3))!.readAsBytesSync(), before);
      expect(
          await backups
              .missingBesides(BackupService.restorableIn(diaries().last)),
          isEmpty);
    });

    test('a broken one is missing, the rest comes back', () async {
      await addPhoto(1);
      await addPhoto(2);
      await chooseFolder();
      await photos.deleteAll();
      final broken = besides.listSync().first as File;
      broken.writeAsBytesSync(broken.readAsBytesSync()..[30] ^= 1);

      expect(await restoreNewest(), 1);

      await photos.fetchPhotos();
      expect(photos.photos, hasLength(2));
      expect(store.folder.listSync(), hasLength(1));
    });

    test('one that cannot be read is missing, the rest comes back', () async {
      await addPhoto(1);
      await addPhoto(2);
      await chooseFolder();
      await photos.deleteAll();
      final backup = BackupService.restorableIn(diaries().last);
      final missing = await backups.missingBesides(backup);
      File('${besides.path}/${missing.values.first}').deleteSync();

      expect(
          await backups.restore(backup, besides: {
            for (final MapEntry(key: file, value: name) in missing.entries)
              file: '${besides.path}/$name',
          }),
          1);

      expect(store.folder.listSync(), hasLength(1));
    });

    test('without the folder the diary comes back alone', () async {
      await addPhoto(1);
      await chooseFolder();
      await photos.deleteAll();
      final backup = BackupService.restorableIn(diaries().last);

      expect(await backups.missingBesides(backup), hasLength(1));
      expect(await backups.restore(backup), 1);

      await photos.fetchPhotos();
      expect(photos.photos, hasLength(1));
      expect(photos.fileOf(photos.photos.single), isNull);
    });

    test('certificates lie there too, also those without a hash', () async {
      await VialStore(db).saveBottle(MixingLiquid(id: 8, volume: mg('30')));
      final pdf = File('${folder.path}/certificate.pdf')
        ..writeAsStringSync('%PDF-1.4 invented');
      await store.add(FileHolder.bottle, 8, path: pdf.path, name: 'c.pdf');
      pdf.deleteSync();
      await db.update('nikki_files', {'hash': null});

      await chooseFolder();

      expect(besideNames(), hasLength(1));
      expect((await store.files()).single.hash, isNotNull);
    });

    test('a name that could leave the folder is ignored', () {
      final file = Uint8List.fromList(utf8.encode(jsonEncode({
        'metadata': {
          'database_version': 27,
          'files': {
            '1.jpg': '../../x',
            '2.jpg': 5,
            '3.jpg': besideName('ab', '0' * 64),
            '4.jpg': '../${besideName('ab', '0' * 64)}',
          },
        },
        'data': <String, Object?>{},
      })));
      expect(BackupFile.parse(file)!.besides.keys, ['3.jpg']);
    });
  });
}
