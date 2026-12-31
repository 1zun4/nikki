import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/util/photo_location.dart';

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
}
