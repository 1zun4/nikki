import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/photo.dart';

final plainJpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAA0JCgsKCA0LCgsODg0PEyAVExISEyccHhcgLi'
  'kxMC4pLSwzOko+MzZGNywtQFdBRkxOUlNSMj5aYVpQYEpRUk//2wBDAQ4ODhMREyYVFSZP'
  'NS01T09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0'
  '//wAARCAAIABADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL'
  '/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0f'
  'AkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
  'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1N'
  'XW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQF'
  'BgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRob'
  'HBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVm'
  'Z2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExc'
  'bHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDn6wqKK9jh'
  'P/l9/wBu/wDtx73E3/Lr/t79D//Z',
);

final progressiveJpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAA0JCgsKCA0LCgsODg0PEyAVExISEyccHhcgLi'
  'kxMC4pLSwzOko+MzZGNywtQFdBRkxOUlNSMj5aYVpQYEpRUk//2wBDAQ4ODhMREyYVFSZP'
  'NS01T09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0'
  '//wgARCAAIABADASIAAhEBAxEB/8QAFgABAQEAAAAAAAAAAAAAAAAAAAQF/8QAFAEBAAAA'
  'AAAAAAAAAAAAAAAABP/aAAwDAQACEAMQAAABz4Bj/wD/xAAUEAEAAAAAAAAAAAAAAAAAAA'
  'AQ/9oACAEBAAEFAj//xAAXEQADAQAAAAAAAAAAAAAAAAAABUKB/9oACAEDAQE/AWc6f//E'
  'ABgRAAIDAAAAAAAAAAAAAAAAAAAFQoHB/9oACAECAQE/AVM60//EABQQAQAAAAAAAAAAAA'
  'AAAAAAABD/2gAIAQEABj8CP//EABQQAQAAAAAAAAAAAAAAAAAAABD/2gAIAQEAAT8hP//a'
  'AAwDAQACAAMAAAAQc//EABYRAAMAAAAAAAAAAAAAAAAAAACB8P/aAAgBAwEBPxCSP//EAB'
  'QRAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQIBAT8QB//EABQQAQAAAAAAAAAAAAAAAAAAABD/'
  '2gAIAQEAAT8QP//Z',
);

const secrets = [
  'Phone of Sam',
  'Example Camera 5',
  '2026:06:01',
  'Hanover',
  'Sam Example',
  'Written by Sam',
  'Sam display',
  'Second picture',
];

/// @agent claude-opus-5-6
List<int> _segment(int marker, List<int> content) => [
      ...[0xFF, marker],
      ...[(content.length + 2) >> 8, (content.length + 2) & 0xFF],
      ...content,
    ];

/// @agent claude-opus-5-6
Uint8List _exif(int orientation, Endian endian) {
  const names = ['Phone of Sam', 'Example Camera 5', '2026:06:01', 'Hanover'];
  final data = ByteData(200);
  final mark = endian == Endian.little ? 0x49 : 0x4D;
  data
    ..setUint8(0, mark)
    ..setUint8(1, mark)
    ..setUint16(2, 42, endian)
    ..setUint32(4, 8, endian)
    ..setUint16(8, names.length + 1, endian);
  void entry(int at, int tag, int type, int count) => data
    ..setUint16(at, tag, endian)
    ..setUint16(at + 2, type, endian)
    ..setUint32(at + 4, count, endian);
  for (final (index, name) in names.indexed) {
    entry(10 + index * 12, 0x010F + index % 2, 2, name.length);
    data.setUint32(18 + index * 12, 80 + index * 20, endian);
    for (final (at, char) in name.codeUnits.indexed) {
      data.setUint8(80 + index * 20 + at, char);
    }
  }
  entry(10 + names.length * 12, 0x0112, 3, 1);
  data.setUint16(18 + names.length * 12, orientation, endian);
  return data.buffer.asUint8List();
}

/// @agent claude-opus-5-6
Uint8List colorProfile() {
  final data = ByteData(132 + 24 + 20 + 32)
    ..setUint32(0, 208)
    ..setUint32(128, 2);
  final bytes = data.buffer.asUint8List()
    ..setAll(36, 'acsp'.codeUnits)
    ..setAll(48, 'SAMS'.codeUnits)
    ..setAll(132, 'wtpt'.codeUnits)
    ..setAll(144, 'dmdd'.codeUnits)
    ..setAll(156, 'XYZ '.codeUnits)
    ..setAll(176, 'Sam display'.codeUnits);
  data
    ..setUint32(136, 156)
    ..setUint32(140, 20)
    ..setUint32(148, 176)
    ..setUint32(152, 32);
  return bytes;
}

/// @agent claude-opus-5-6
Uint8List jpegWithSecrets({
  int orientation = 6,
  Endian endian = Endian.little,
  Uint8List? picture,
}) =>
    Uint8List.fromList([
      ...[0xFF, 0xD8],
      ..._segment(0xE1, [
        ...'Exif\x00\x00'.codeUnits,
        ..._exif(orientation, endian),
      ]),
      ..._segment(
          0xE1, 'http://ns.adobe.com/xap/1.0/\x00Sam Example'.codeUnits),
      ..._segment(0xE2, [
        ...'ICC_PROFILE\x00\x01\x01'.codeUnits,
        ...colorProfile(),
      ]),
      ..._segment(0xED, 'Photoshop 3.0\x00Hanover'.codeUnits),
      ..._segment(0xFE, 'Written by Sam'.codeUnits),
      ...(picture ?? plainJpeg).skip(2),
      ...'Second picture'.codeUnits,
    ]);

/// @agent claude-opus-5-6
List<String> secretsIn(List<int> bytes) {
  final text = String.fromCharCodes(bytes);
  return [
    for (final secret in secrets)
      if (text.contains(secret)) secret,
  ];
}

/// @agent claude-opus-5-6
File aPickedPhoto({List<int>? content, String name = 'IMG_Sam.jpg'}) =>
    File('${Directory.systemTemp.createTempSync('picked').path}/$name')
      ..writeAsBytesSync(content ?? jpegWithSecrets());

/// @agent claude-opus-5-6
Photo aPhoto(int id, int day, {String pose = 'front', int month = 6}) => Photo(
      id: id,
      pose: pose,
      takenOn: Date(year: 2026, month: month, day: day),
      enteredAt: DateTime.utc(2026, month, day, 18, id),
    );
