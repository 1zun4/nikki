import 'dart:io';
import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/supply_batch.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/services/file_store.dart';
import 'package:rational/rational.dart';

import '../fixtures.dart';
import '../vials.dart';

const _batch = SupplyBatch(id: 70, name: 'March order');

final _pdf = Uint8List.fromList('%PDF-1.7 invented'.codeUnits);

Vial _vial({VialStage stage = VialStage.reserve}) => Vial(
      id: 1,
      stage: stage,
      name: 'Estradiol',
      molecule: KnownMolecules.estradiol,
      administrationRoute: AdministrationRoute.injection,
      amount: Decimal.fromInt(10),
      startStrength: stage == VialStage.powder ? null : Rational.fromInt(5),
    );

/// @agent claude-opus-5-6
void main() {
  late VialDiary diary;
  late Directory folder;

  setUp(() async {
    diary = await VialDiary.open();
    folder = (await FileStore.open(diary.db)).folder;
  });

  List<Stocked> members() => diary.supplies.membersOf(_batch.id);

  int unopened() => members().where((it) => it.isUnopened).length;

  Future<void> addThree({VialStage stage = VialStage.reserve}) =>
      diary.supplies.changeVials((store) =>
          store.addVials(_vial(stage: stage), count: 3, batch: _batch));

  Future<void> setStage(Stocked part, VialStage stage) =>
      diary.supplies.changeVials((store) async {
        await store.setStage(part, stage);
        return null;
      });

  Future<void> bringBack(Stocked part) =>
      diary.supplies.changeVials((store) async {
        await store.bringBack(part);
        return null;
      });

  Stocked member(int id) => members().firstWhere((it) => it.id == id);

  Future<StoredFile> attach(FileHolder holder, int id) async {
    final source = File('${folder.parent.path}/picked')..writeAsBytesSync(_pdf);
    return (await diary.supplies
        .addFile(holder, id, path: source.path, name: 'certificate.pdf'))!;
  }

  List<String> stored() => folder.existsSync()
      ? [for (final file in folder.listSync()) file.uri.pathSegments.last]
      : const [];

  group('a batch', () {
    test('of three vials, one opened', () async {
      await addThree();
      expect(diary.supplies.batches.single.name, 'March order');
      expect(members(), hasLength(3));
      expect(unopened(), 3);

      final first = members().first;
      await setStage(first, VialStage.inUse);

      expect(unopened(), 2);
      final opened = member(first.id) as StockedItem;
      expect(opened.stage, VialStage.inUse);
      expect(opened.vial!.openedOn, Date.today());
    });

    test('a dose opens the vial on its day, only the first time', () async {
      await addThree();
      final id = members().first.id;

      await diary.take(id, 3, '2');
      expect(
          (member(id) as StockedItem).vial!.openedOn, VialDiary.day(3).toDate);
      expect(unopened(), 2);

      await setStage(member(id), VialStage.reserve);
      expect(unopened(), 2);
      await diary.take(id, 5, '2');
      expect(
          (member(id) as StockedItem).vial!.openedOn, VialDiary.day(3).toDate);
    });

    test('keeps the day of opening that was typed', () async {
      await diary.store.addVials(
        _vial().withColumns({'openedOn': '2026-02-01T00:00:00.000Z'}),
        batch: _batch,
      );
      await diary.supplies.fetchItems();
      await setStage(members().single, VialStage.inUse);

      expect((members().single as StockedItem).vial!.openedOn,
          Date(year: 2026, month: 2, day: 1));
    });

    test('whose vials are discarded keeps them, and they come back as before',
        () async {
      await addThree();
      final [used, unused, _] = members();
      await diary.take(used.id, 1, '2');
      for (final part in members()) {
        await setStage(part, VialStage.discarded);
      }

      expect(members(), hasLength(3));
      expect(members().map((it) => it.stage).toSet(), {VialStage.discarded});
      expect(unopened(), 0);

      await bringBack(member(used.id));
      await bringBack(member(unused.id));
      expect(member(used.id).stage, VialStage.inUse);
      expect(member(unused.id).stage, VialStage.reserve);
      expect(unopened(), 1);
    });

    test('of powders: a mixed one is open, a discarded one comes back',
        () async {
      await addThree(stage: VialStage.powder);
      expect(unopened(), 3);
      final [first, second, _] = members();

      await diary.store.mix(
        (first as StockedPowder).vial,
        [diary.liquid(first.id, 1, '2')],
        mixedOn: VialDiary.day(1),
      );
      await setStage(second, VialStage.discarded);

      expect(member(first.id).stage, VialStage.inUse);
      expect(member(second.id).stage, VialStage.discarded);
      expect(unopened(), 1);
      await bringBack(member(second.id));
      expect(member(second.id).stage, VialStage.powder);
      expect(unopened(), 2);
    });

    test('of bottles: mixing opens one, an empty one is empty', () async {
      await diary.store.addBottles(
        MixingLiquid(
            id: 0, volume: Decimal.fromInt(2), stage: VialStage.reserve),
        count: 2,
        batch: _batch,
      );
      await diary.addMonaVial(1);
      expect(unopened(), 2);
      final first = members().first;

      await diary.addLiquid(diary.liquid(1, 2, '0.5', bottleId: first.id));
      expect(member(first.id).stage, VialStage.inUse);
      expect((member(first.id) as StockedBottle).bottle.openedOn,
          VialDiary.day(2).toDate);

      await diary.addLiquid(diary.liquid(1, 3, '1.5', bottleId: first.id));
      expect(member(first.id).stage, VialStage.empty);
    });

    test('is deleted without its vials', () async {
      await addThree();
      await diary.supplies.changeVials((store) async {
        await store.deleteBatch(_batch.id);
        return null;
      });

      expect(diary.supplies.batches, isEmpty);
      expect(diary.supplies.stock, hasLength(3));
      expect(diary.supplies.stock.map((it) => it.batchId).toSet(), {null});
      expect(await diary.db.query('nikki_vials'), hasLength(3));
    });

    test('is not made when its vials are refused', () async {
      final problem = await diary.supplies.changeVials((store) =>
          store.addVials(_vial().withColumns({'amount': '0'}),
              count: 3, batch: _batch));

      expect(problem, isNotNull);
      expect(diary.supplies.batches, isEmpty);
      expect(diary.supplies.stock, isEmpty);
    });

    test('is seen by a second person too', () async {
      await addThree();
      await diary.db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      selectedPerson = 7;
      await diary.supplies.fetchItems();

      expect(diary.supplies.batches, hasLength(1));
      expect(unopened(), 3);
    });
  });

  test('doses of somebody else use up the same vials', () async {
    await diary.db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
    selectedPerson = 7;
    final theirs =
        aMedicationSchedule(administrationRoute: AdministrationRoute.injection);
    await diary.db.insert('medication_schedules', theirs.toMap());
    await diary.db.insert('nikki_owners', {
      'id': 1,
      'tableName': 'medication_schedules',
      'rowId': theirs.id,
      'person': 7,
    });

    await diary.supplies.fetchItems();
    expect(diary.supplies.othersHistories.map((it) => it.regimen.schedule.id),
        [diary.scheduleId]);

    selectedPerson = yourself;
    await diary.supplies.fetchItems();
    expect(diary.supplies.othersHistories.map((it) => it.regimen.schedule.id),
        [theirs.id]);
  });

  group('a file', () {
    test('is copied and stays when the vial is mixed', () async {
      await addThree(stage: VialStage.powder);
      final powder = members().first as StockedPowder;
      final file = await attach(powder.holder, powder.id);

      expect(stored(), ['${file.id}.pdf']);
      expect(diary.supplies.contentOf(file)!.readAsBytesSync(), _pdf);

      await diary.supplies.changeVials((store) => store.mix(
            powder.vial,
            [diary.liquid(powder.id, 1, '2')],
            mixedOn: VialDiary.day(1),
          ));

      final mixed = member(powder.id);
      expect(mixed, isA<StockedItem>());
      expect(diary.supplies.filesOf(mixed.holder, mixed.id).single.id, file.id);
    });

    test('goes with the vial, the bottle, the powder and the batch', () async {
      await addThree();
      await diary.store
          .addBottles(MixingLiquid(id: 0, volume: Decimal.fromInt(2)));
      await diary.store.addVials(_vial(stage: VialStage.powder));
      await diary.supplies.fetchItems();
      final parts = diary.supplies.stock;
      final item = parts.whereType<StockedItem>().first;
      final bottle = parts.whereType<StockedBottle>().single;
      final powder = parts.whereType<StockedPowder>().single;
      for (final part in [item, bottle, powder]) {
        await attach(part.holder, part.id);
      }
      await attach(FileHolder.batch, _batch.id);
      expect(stored(), hasLength(4));

      await diary.supplies.deleteItem(item.item);
      expect(stored(), hasLength(3));
      Future<void> change(Future<void> Function() delete) =>
          diary.supplies.changeVials((_) async {
            await delete();
            return null;
          });
      await change(() => diary.store.deleteBottle(bottle.id));
      expect(stored(), hasLength(2));
      await change(() => diary.store.deletePowder(powder.id));
      expect(stored(), hasLength(1));
      await change(() => diary.store.deleteBatch(_batch.id));
      expect(stored(), isEmpty);
      expect(await diary.db.query('nikki_files'), isEmpty);
    });

    test('is kept without the place where the photo was taken', () async {
      await addThree();
      final part = members().first;
      const xmp = '<a exif:GPSLatitude="52,22N">';
      final source = File('${folder.parent.path}/picked')
        ..writeAsBytesSync([0xFF, 0xD8, 0xFF, ...xmp.codeUnits]);
      final file = (await diary.supplies
          .addFile(part.holder, part.id, path: source.path, name: 'a.jpg'))!;

      final kept = String.fromCharCodes(
          diary.supplies.contentOf(file)!.readAsBytesSync());
      expect(kept, contains('exif:GPSLatitude="      "'));
    });

    test('is deleted alone', () async {
      await addThree();
      final part = members().first;
      final kept = await attach(part.holder, part.id);
      final file = await attach(part.holder, part.id);

      await diary.supplies.deleteFile(file);

      expect(stored(), [kept.fileName]);
      expect(diary.supplies.filesOf(part.holder, part.id).single.id, kept.id);
    });

    test('that is neither photo nor PDF is refused', () async {
      await addThree();
      final part = members().first;
      final source = File('${folder.parent.path}/picked')
        ..writeAsStringSync('MZ');

      final file = await diary.supplies.addFile(part.holder, part.id,
          path: source.path, name: 'certificate.pdf');

      expect(file, isNull);
      expect(stored(), isEmpty);
    });

    test('of a vial that is gone leaves nothing behind', () async {
      await expectLater(attach(FileHolder.supplyItem, 12345), throwsException);

      expect(stored(), isEmpty);
      expect(await diary.db.query('nikki_files'), isEmpty);
    });

    test('whose content is gone is said to be missing', () async {
      await addThree();
      final part = members().first;
      final file = await attach(part.holder, part.id);
      File('${folder.path}/${file.fileName}').deleteSync();
      await diary.supplies.fetchItems();

      expect(diary.supplies.filesOf(part.holder, part.id), hasLength(1));
      expect(diary.supplies.contentOf(file), isNull);
      await diary.supplies.deleteFile(file);
      expect(diary.supplies.filesOf(part.holder, part.id), isEmpty);
    });
  });

  test('photos are known by their content', () {
    StoredFileType? of(List<int> start) =>
        StoredFileType.of(Uint8List.fromList(start));

    expect(of([0xFF, 0xD8, 0xFF, 0xE0]), StoredFileType.jpg);
    expect(of([0x89, ...'PNG'.codeUnits]), StoredFileType.png);
    expect(of('RIFF1234WEBP'.codeUnits), StoredFileType.webp);
    expect(of([0, 0, 0, 24, ...'ftypheic'.codeUnits]), StoredFileType.heic);
    expect(of('%PDF-1.4'.codeUnits), StoredFileType.pdf);
    expect(of('<svg'.codeUnits), isNull);
    expect(of([]), isNull);
  });
}
