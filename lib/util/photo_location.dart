import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';

const _gpsTag = 0x8825;
const _orientationTag = 0x0112;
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

const _colorTags = {
  ...{'wtpt', 'bkpt', 'chad', 'cicp', 'lumi', 'gamt'},
  ...{'rXYZ', 'gXYZ', 'bXYZ', 'rTRC', 'gTRC', 'bTRC', 'kTRC'},
  ...{'A2B0', 'A2B1', 'A2B2', 'B2A0', 'B2A1', 'B2A2'},
};

/// @agent claude-opus-5-6
Uint8List? withoutMetadata(Uint8List jpeg) {
  if (jpeg.length < 4 || jpeg[0] != 0xFF || jpeg[1] != 0xD8) return null;
  final data = ByteData.sublistView(jpeg);
  final kept = BytesBuilder(copy: false);
  int? orientation;
  for (var at = 2; at + 1 < jpeg.length;) {
    if (jpeg[at] != 0xFF) return null;
    final marker = jpeg[at + 1];
    if (marker == 0xFF) {
      at++;
      continue;
    }
    if (marker == 0xD9) {
      return Uint8List.fromList([
        ...[0xFF, 0xD8],
        if (orientation case final value? when value != 1) ..._exifWith(value),
        ...kept.takeBytes(),
        ...[0xFF, 0xD9],
      ]);
    }
    if (at + 4 > jpeg.length) return null;
    final length = data.getUint16(at + 2);
    var end = at + 2 + length;
    if (length < 2 || end > jpeg.length) return null;
    final segment = Uint8List.sublistView(jpeg, at + 4, end);
    bool isCalled(String name) =>
        String.fromCharCodes(segment.take(name.length)) == name;
    final isKept = switch (marker) {
      >= 0xC0 && <= 0xCF || 0xDA || 0xDB || 0xDC || 0xDD => true,
      0xE2 => isCalled('ICC_PROFILE\x00\x01\x01') &&
          _eraseProfileNames(Uint8List.sublistView(segment, 14)),
      0xEE => isCalled('Adobe') && length == 14,
      _ => false,
    };
    if (marker == 0xE1 && isCalled('Exif\x00\x00') && segment.length > 14) {
      orientation ??= _orientationOf(ByteData.sublistView(segment, 6));
    }
    if (marker == 0xDA) {
      while (end + 1 < jpeg.length &&
          (jpeg[end] != 0xFF ||
              jpeg[end + 1] == 0 ||
              jpeg[end + 1] >= 0xD0 && jpeg[end + 1] <= 0xD7)) {
        end++;
      }
    }
    if (isKept) kept.add(Uint8List.sublistView(jpeg, at, end));
    at = end;
  }
  return null;
}

/// @agent claude-opus-5-6
int? _orientationOf(ByteData exif) {
  final endian = exif.getUint8(0) == 0x49 ? Endian.little : Endian.big;
  for (final entry in _entriesAt(exif, exif.getUint32(4, endian), endian)) {
    if (exif.getUint16(entry, endian) != _orientationTag) continue;
    final value = exif.getUint16(entry + 8, endian);
    return value >= 1 && value <= 8 ? value : null;
  }
  return null;
}

/// @agent claude-opus-5-6
List<int> _exifWith(int orientation) => [
      ...[0xFF, 0xE1, 0, 34],
      ...'Exif\x00\x00MM\x00\x2A'.codeUnits,
      ...[0, 0, 0, 8, 0, 1],
      ...[_orientationTag >> 8, _orientationTag & 0xFF],
      ...[0, 3, 0, 0, 0, 1, 0, orientation, 0, 0],
      ...[0, 0, 0, 0],
    ];

/// @agent claude-opus-5-6
bool _eraseProfileNames(Uint8List profile) {
  if (profile.length < 132) return false;
  final data = ByteData.sublistView(profile);
  final count = data.getUint32(128);
  if (132 + count * 12 > profile.length) return false;
  for (final (start, end) in [
    (4, 8),
    (24, 36),
    (40, 44),
    (48, 56),
    (80, 128)
  ]) {
    profile.fillRange(start, end, 0);
  }
  for (var tag = 132; tag < 132 + count * 12; tag += 12) {
    if (_colorTags.contains(String.fromCharCodes(profile, tag, tag + 4))) {
      continue;
    }
    final start = data.getUint32(tag + 4);
    final end = start + data.getUint32(tag + 8);
    if (start < 132 + count * 12 || end > profile.length) return false;
    profile.fillRange(start, end, 0);
  }
  return true;
}

/// @agent claude-opus-5-6
Future<Uint8List?> redrawn(Uint8List photo) async {
  try {
    final codec = await instantiateImageCodecWithSize(
      await ImmutableBuffer.fromUint8List(photo),
      getTargetSize: (width, height) {
        final factor = 2400 / max(width, height);
        return factor >= 1
            ? const TargetImageSize()
            : TargetImageSize(
                width: (width * factor).round(),
                height: (height * factor).round(),
              );
      },
    );
    final image = (await codec.getNextFrame()).image;
    final png = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    codec.dispose();
    return png?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}
