import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

final _random = Random.secure();
final _minCreationTime = DateTime.utc(2025).millisecondsSinceEpoch;
final _maxCreationTime = DateTime.utc(2100).millisecondsSinceEpoch;

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
int randomId() {
  final id =
      _random.nextInt(0x4000000) * 0x4000000 + _random.nextInt(0x4000000);
  return id == 0 ? 1 : id;
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
int idFor(String source, String key) {
  final hash = sha256.convert(utf8.encode(jsonEncode([source, key])));
  final id = int.parse('$hash'.substring(0, 13), radix: 16);
  return id == 0 ? 1 : id;
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
bool isCreationTime(int id) => id > _minCreationTime && id < _maxCreationTime;
