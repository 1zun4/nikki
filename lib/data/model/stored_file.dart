import 'dart:typed_data';

import 'package:mona/data/model/date.dart';

/// @agent claude-opus-5-6
enum StoredFileType {
  jpg('image/jpeg'),
  png('image/png'),
  webp('image/webp'),
  gif('image/gif'),
  heic('image/heic'),
  pdf('application/pdf');

  const StoredFileType(this.mimeType);

  final String mimeType;

  bool get isPhoto => this != pdf;

  static StoredFileType? of(Uint8List start) {
    bool has(String text, [int offset = 0]) =>
        start.length >= offset + text.length &&
        String.fromCharCodes(start, offset, offset + text.length) == text;
    if (has('\xFF\xD8\xFF')) return jpg;
    if (has('\x89PNG')) return png;
    if (has('GIF8')) return gif;
    if (has('RIFF') && has('WEBP', 8)) return webp;
    if (has('ftyp', 4) &&
        ['heic', 'heix', 'hevc', 'mif1', 'msf1'].any((it) => has(it, 8))) {
      return heic;
    }
    if (has('%PDF-')) return pdf;
    return null;
  }
}

/// @agent claude-opus-5-6
enum FileHolder {
  supplyItem('supplyItemId'),
  vial('vialId'),
  bottle('bottleId'),
  batch('batchId'),
  bloodTest('bloodTestId'),
  photo('photoId');

  const FileHolder(this.column);

  final String column;
}

/// @agent claude-opus-5-6
class StoredFile {
  final int id;
  final FileHolder holder;
  final int holderId;
  final String name;
  final StoredFileType type;
  final Date addedOn;
  final String? hash;

  const StoredFile({
    required this.id,
    required this.holder,
    required this.holderId,
    required this.name,
    required this.type,
    required this.addedOn,
    this.hash,
  });

  factory StoredFile.fromMap(Map<String, Object?> map) {
    final holder = FileHolder.values.firstWhere((it) => map[it.column] != null);
    return StoredFile(
      id: map['id'] as int,
      holder: holder,
      holderId: map[holder.column] as int,
      name: map['name'] as String,
      type: StoredFileType.values.byName(map['type'] as String),
      addedOn: (map['addedOn'] as String).toDate,
      hash: map['hash'] as String?,
    );
  }

  String get fileName => '$id.${type.name}';

  Map<String, Object?> toMap() => {
        'id': id,
        for (final it in FileHolder.values)
          it.column: it == holder ? holderId : null,
        'name': name,
        'type': type.name,
        'addedOn': addedOn.toString(),
        'hash': hash,
      };
}
