import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

final _random = Random.secure();

/// @agent claude-opus-5-6
int randomId() =>
    _random.nextInt(0x4000000) * 0x4000000 + _random.nextInt(0x4000000);

/// @agent claude-opus-5-6
int idFor(String source, String key) {
  final hash = sha256.convert(utf8.encode(jsonEncode([source, key])));
  return int.parse('$hash'.substring(0, 13), radix: 16);
}

/// @agent claude-opus-5-6
bool isCreationTime(int id) => id > DateTime.utc(2025).millisecondsSinceEpoch;
