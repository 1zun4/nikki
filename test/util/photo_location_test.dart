import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/util/photo_location.dart';

import '../photos.dart';

const _latitude = [52, 1, 22, 1, 33, 1];

/// @agent claude-opus-5-6
void main() {
  Uint8List exif(Endian endian) {
    final data = ByteData(26 + 12 + 6 + 12 + 6 + 24);
    void entry(int at, int tag, int type, int count, int value) {
      data
        ..setUint16(at, tag, endian)
        ..setUint16(at + 2, type, endian)
        ..setUint32(at + 4, count, endian)
        ..setUint32(at + 8, value, endian);
    }

    final mark = endian == Endian.little ? 0x49 : 0x4D;
    data
      ..setUint8(0, mark)
      ..setUint8(1, mark)
      ..setUint16(2, 42, endian)
      ..setUint32(4, 8, endian)
      ..setUint16(8, 2, endian);
    entry(10, 0x0112, 4, 1, 6);
    entry(22, 0x8825, 4, 1, 38);
    data.setUint16(38, 1, endian);
    entry(40, 2, 5, 3, 56);
    for (final (index, value) in _latitude.indexed) {
      data.setUint32(56 + index * 4, value, endian);
    }
    return Uint8List.sublistView(data);
  }

  for (final endian in [Endian.little, Endian.big]) {
    test('the place goes, the orientation stays, $endian', () {
      final before = exif(endian);
      final photo = Uint8List.fromList(
          [0xFF, 0xD8, 0xFF, ...'Exif\x00\x00'.codeUnits, ...before, 1, 2, 3]);

      eraseLocation(photo);

      final after = photo.sublist(9, 9 + before.length);
      expect(after.sublist(0, 38), before.sublist(0, 38));
      expect(after.sublist(38), everyElement(0));
      expect(photo.sublist(photo.length - 3), [1, 2, 3]);
    });
  }

  test('a place written as text goes too', () {
    final photo =
        Uint8List.fromList('<a exif:GPSLatitude="52,22N" tiff:Orientation="6">'
                '<exif:GPSLongitude>9,43E</exif:GPSLongitude>'
            .codeUnits);

    eraseLocation(photo);

    expect(
        String.fromCharCodes(photo),
        '<a exif:GPSLatitude="      " tiff:Orientation="6">'
        '<exif:GPSLongitude>     </exif:GPSLongitude>');
  });

  test('a PNG keeps valid checksums', () {
    final content = [...'eXIf'.codeUnits, ...exif(Endian.big)];
    final length = ByteData(4)..setUint32(0, content.length - 4);
    final photo = Uint8List.fromList([
      0x89,
      ...'PNG\r\n\x1A\n'.codeUnits,
      ...length.buffer.asUint8List(),
      ...content,
      0,
      0,
      0,
      0,
    ]);

    eraseLocation(photo);

    final end = photo.length - 4;
    expect(ByteData.sublistView(photo).getUint32(end),
        getCrc32(photo.sublist(12, end)));
  });

  test('broken offsets change nothing and do not throw', () {
    for (var at = 4; at < 56; at++) {
      final photo = exif(Endian.little)..[at] = 0xFF;
      eraseLocation(photo);
    }
    final short =
        Uint8List.fromList([0x49, 0x49, 42, 0, 0xFF, 0xFF, 0xFF, 0xFF]);
    eraseLocation(short);
    expect(short.last, 0xFF);
  });

  group('a progress photo keeps only its picture', () {
    Future<(int, int, List<int>)> drawn(Uint8List photo) async {
      final codec = await instantiateImageCodec(photo);
      final image = (await codec.getNextFrame()).image;
      return (
        image.width,
        image.height,
        (await image.toByteData())!.buffer.asUint8List(),
      );
    }

    for (final (name, picture) in [
      ('baseline', plainJpeg),
      ('progressive', progressiveJpeg),
    ]) {
      for (final endian in [Endian.little, Endian.big]) {
        test('$name, $endian', () async {
          final photo = jpegWithSecrets(picture: picture, endian: endian);
          expect(secretsIn(photo), secrets);

          final kept = withoutMetadata(photo)!;

          expect(secretsIn(kept), isEmpty);
          expect(String.fromCharCodes(kept), isNot(contains('SAMS')));
          expect(String.fromCharCodes(kept), contains('ICC_PROFILE'));
          final (width, height, pixels) = await drawn(kept);
          expect((width, height), (8, 16));
          expect(pixels, (await drawn(photo)).$3);
        });
      }
    }

    test('without an orientation there is no Exif left', () async {
      final kept = withoutMetadata(jpegWithSecrets(orientation: 1))!;

      expect(String.fromCharCodes(kept), isNot(contains('Exif')));
      final (width, height, _) = await drawn(kept);
      expect((width, height), (16, 8));
    });

    test('an orientation that does not exist is dropped', () {
      final kept = withoutMetadata(jpegWithSecrets(orientation: 9))!;
      expect(String.fromCharCodes(kept), isNot(contains('Exif')));
    });

    test('a profile in pieces is dropped', () {
      final photo = jpegWithSecrets();
      final at = String.fromCharCodes(photo).indexOf('ICC_PROFILE');
      photo[at + 13] = 2;
      final kept = withoutMetadata(photo)!;
      expect(String.fromCharCodes(kept), isNot(contains('ICC_PROFILE')));
    });

    test('a cut or broken photo never throws and never leaks', () {
      final photo = jpegWithSecrets();
      final random = Random(16);
      for (var end = 0; end < photo.length; end++) {
        final kept = withoutMetadata(Uint8List.sublistView(photo, 0, end));
        expect(secretsIn(kept ?? const []), isEmpty, reason: 'cut at $end');
      }
      for (var i = 0; i < 3000; i++) {
        final broken = Uint8List.fromList(photo)
          ..[random.nextInt(photo.length)] = random.nextInt(256);
        withoutMetadata(broken);
      }
    });

    test('other kinds are drawn anew', () async {
      final png = (await redrawn(jpegWithSecrets()))!;
      expect(secretsIn(png), isEmpty);
      final (width, height, _) = await drawn(png);
      expect((width, height), (8, 16));
      final marked = Uint8List.fromList([
        ...png.take(33),
        ...[0, 0, 0, 14, ...'tEXtSam\x00Hanover...'.codeUnits],
        ...[0, 0, 0, 0],
        ...png.skip(33),
      ]);
      final again = await redrawn(marked);
      expect(secretsIn(again ?? const []), isEmpty);
    });

    test('a huge picture is drawn smaller', () async {
      final recorder = PictureRecorder();
      Canvas(recorder).drawColor(const Color(0xFF336699), BlendMode.src);
      final image = await recorder.endRecording().toImage(3000, 1500);
      final png = (await image.toByteData(format: ImageByteFormat.png))!;

      final (width, height, _) =
          await drawn((await redrawn(png.buffer.asUint8List()))!);

      expect((width, height), (2400, 1200));
    });

    test('what is no picture is not drawn', () async {
      expect(await redrawn(Uint8List.fromList('no picture'.codeUnits)), isNull);
    });
  });
}
