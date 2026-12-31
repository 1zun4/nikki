import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/file_store.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../photos.dart';

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Database db;
  late PhotoProvider photos;
  late FileStore store;

  setUp(() async {
    db = await AppDatabase.getInstance().database;
    store = await FileStore.open(db);
    photos = PhotoProvider(db: db);
    await photos.fetchPhotos();
  });

  List<File> contents() => store.folder.existsSync()
      ? store.folder.listSync().whereType<File>().toList()
      : const [];

  test('a photo is stored without its secrets, the picked one stays', () async {
    final picked = aPickedPhoto();

    expect(await photos.add(aPhoto(1, 3), path: picked.path), isTrue);

    final kept = photos.fileOf(photos.photos.single)!;
    expect(contents().single.path, kept.path);
    expect(secretsIn(kept.readAsBytesSync()), isEmpty);
    expect(picked.readAsBytesSync(), jpegWithSecrets());
    final row = (await db.query('nikki_files')).single;
    expect(row['name'], '');
    expect(row['photoId'], 1);
    expect(row['hash'], await FileStore.hashOf(kept.path));
  });

  test('the newest comes first and is the guide of its pose', () async {
    for (final photo in [
      aPhoto(1, 3),
      aPhoto(2, 9),
      aPhoto(3, 9),
      aPhoto(4, 12, pose: 'side'),
      aPhoto(5, 1, pose: 'Left arm'),
    ]) {
      await photos.add(photo, path: aPickedPhoto().path);
    }

    expect(photos.photos.map((it) => it.id), [4, 3, 2, 1, 5]);
    expect(photos.poses, ['side', 'front', 'Left arm']);
    expect(photos.lastOf('front')!.path, photos.fileOf(aPhoto(3, 9))!.path);
    expect(photos.lastOf('back'), isNull);

    photos.fileOf(aPhoto(3, 9))!.deleteSync();
    await photos.fetchPhotos();
    expect(photos.lastOf('front')!.path, photos.fileOf(aPhoto(2, 9))!.path);
  });

  test('a file that is no photo leaves nothing behind', () async {
    for (final content in [
      '%PDF-1.4 invented'.codeUnits,
      'some text'.codeUnits,
      [0xFF, 0xD8, 0xFF, 1, 2, 3],
      <int>[],
    ]) {
      final path = aPickedPhoto(content: content).path;
      expect(await photos.add(aPhoto(1, 3), path: path), isFalse);
    }

    expect(await db.query('nikki_photos'), isEmpty);
    expect(contents(), isEmpty);
  });

  test('without its row there is no file', () async {
    await db.execute('''
        CREATE TEMP TRIGGER fail BEFORE INSERT ON nikki_files
        BEGIN SELECT RAISE(ABORT, 'full'); END''');

    await expectLater(photos.add(aPhoto(1, 3), path: aPickedPhoto().path),
        throwsA(isA<DatabaseException>()));

    expect(contents(), isEmpty);
    expect(await db.query('nikki_photos'), isEmpty);
    expect(await db.query('nikki_owners'), isEmpty);
  });

  test('without its file there is no row', () async {
    File(store.folder.path).writeAsStringSync('in the way');

    await expectLater(photos.add(aPhoto(1, 3), path: aPickedPhoto().path),
        throwsA(isA<FileSystemException>()));

    expect(await db.query('nikki_photos'), isEmpty);
    expect(await db.query('nikki_files'), isEmpty);
  });

  test('a deleted photo takes its file along, a changed one keeps it',
      () async {
    await photos.add(aPhoto(1, 3), path: aPickedPhoto().path);
    await photos.add(aPhoto(2, 4), path: aPickedPhoto().path);

    await photos.update(aPhoto(1, 20, pose: 'back'));
    expect(photos.photos.first.pose, 'back');
    expect(contents(), hasLength(2));

    await photos.delete(aPhoto(1, 20));
    expect(photos.photos.single.id, 2);
    expect(await db.query('nikki_files'), hasLength(1));
    expect(contents().single.path, photos.fileOf(aPhoto(2, 4))!.path);
  });

  test('everybody has photos of their own', () async {
    final sam = await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
    await photos.add(aPhoto(1, 3), path: aPickedPhoto().path);
    selectedPerson = sam;
    await photos.fetchPhotos();
    expect(photos.photos, isEmpty);
    await photos.add(aPhoto(2, 4), path: aPickedPhoto().path);
    await photos.add(aPhoto(3, 5), path: aPickedPhoto().path);
    expect(photos.photos.map((it) => it.id), [3, 2]);

    await photos.deleteAll();

    expect(photos.photos, isEmpty);
    expect(await db.query('nikki_owners'), isEmpty);
    selectedPerson = yourself;
    await photos.fetchPhotos();
    expect(photos.photos.single.id, 1);
    expect(contents().single.path, photos.fileOf(aPhoto(1, 3))!.path);
  });

  test('what the last run left in the cache goes when Nikki opens', () async {
    final cache = (await getTemporaryDirectory()).path;
    File left(String path) => File('$cache/$path')
      ..createSync(recursive: true)
      ..writeAsBytesSync(plainJpeg);
    final photos = [
      left('CAP123.jpg'),
      left('0b1c2d3e-4f50-3a6b-8c7d-9e0f1a2b3c4d/IMG_Sam.jpg'),
      left('0b1c2d3e-4f50-3a6b-8c7d-9e0f1a2b3c4d5678.jpg'),
      left('picked_backup'),
      left('backup_backup/nikki_backup.zip'),
      left('backup_daily/nikki_daily.zip'),
      left('backup_restored/1.jpg'),
      left('share_plus/nikki_backup.zip'),
    ];
    final other = left('nikki-update.apk');

    await FileStore.deleteCopies();

    expect(photos.where((it) => it.existsSync()), isEmpty);
    expect(other.existsSync(), isTrue);
  });

  test('only copies in the cache are deleted after picking', () async {
    final own = aPickedPhoto();
    final copy = File('${(await getTemporaryDirectory()).path}/copy.jpg')
      ..writeAsBytesSync(plainJpeg);

    await FileStore.deletePicked(own.path);
    await FileStore.deletePicked(copy.path);
    await FileStore.deletePicked(copy.path);

    expect(own.existsSync(), isTrue);
    expect(copy.existsSync(), isFalse);
  });
}
