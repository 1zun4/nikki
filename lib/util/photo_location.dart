import 'dart:typed_data';

import 'package:archive/archive.dart';

const _gpsTag = 0x8825;
const _valueSizes = {1: 1, 2: 1, 3: 2, 4: 4, 5: 8, 7: 1, 9: 4, 10: 8};

final _writtenLocation = RegExp(r'''exif:GPS\w+\s*(?:=\s*["']|>)([^"'<]*)''');

/// @agent claude-opus-5-6
void eraseLocation(Uint8List photo) {
  for (var at = 0; at + 8 <= photo.length; at++) {
    final endian = switch ((photo[at], photo[at + 1])) {
      (0x49, 0x49) when photo[at + 2] == 42 && photo[at + 3] == 0 =>
        Endian.little,
      (0x4D, 0x4D) when photo[at + 2] == 0 && photo[at + 3] == 42 => Endian.big,
      _ => null,
    };
    if (endian != null) {
      _eraseGps(ByteData.sublistView(photo, at), endian);
    }
  }
  final text = String.fromCharCodes(photo);
  for (final match in _writtenLocation.allMatches(text)) {
    final value = match.group(1)!;
    photo.fillRange(match.end - value.length, match.end, 0x20);
  }
  if (text.startsWith('\x89PNG')) _updateChecksums(photo, text);
}

/// @agent claude-opus-5-6
void _updateChecksums(Uint8List png, String text) {
  final data = ByteData.sublistView(png);
  for (var at = 8; at + 12 <= png.length;) {
    final end = at + 8 + data.getUint32(at);
    if (end + 4 > png.length) return;
    if (const {'eXIf', 'iTXt'}.contains(text.substring(at + 4, at + 8))) {
      data.setUint32(end, getCrc32(Uint8List.sublistView(png, at + 4, end)));
    }
    at = end + 4;
  }
}

/// @agent claude-opus-5-6
void _eraseGps(ByteData exif, Endian endian) {
  for (final entry in _entriesAt(exif, exif.getUint32(4, endian), endian)) {
    if (exif.getUint16(entry, endian) != _gpsTag) continue;
    final gps = exif.getUint32(entry + 8, endian);
    for (final value in _entriesAt(exif, gps, endian)) {
      final size = (_valueSizes[exif.getUint16(value + 2, endian)] ?? 0) *
          exif.getUint32(value + 4, endian);
      if (size > 4) _erase(exif, exif.getUint32(value + 8, endian), size);
      _erase(exif, value, 12);
    }
    _erase(exif, gps, 2);
  }
}

/// @agent claude-opus-5-6
List<int> _entriesAt(ByteData exif, int offset, Endian endian) {
  if (offset < 8 || offset + 2 > exif.lengthInBytes) return const [];
  final count = exif.getUint16(offset, endian);
  if (offset + 2 + count * 12 > exif.lengthInBytes) return const [];
  return [for (var i = 0; i < count; i++) offset + 2 + i * 12];
}

/// @agent claude-opus-5-6
void _erase(ByteData exif, int offset, int length) {
  if (offset + length > exif.lengthInBytes) return;
  Uint8List.sublistView(exif, offset, offset + length).fillRange(0, length, 0);
}
