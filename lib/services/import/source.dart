import 'dart:typed_data';

/// @agent claude-opus-5-6
abstract interface class Source {
  String get id;
  String get name;

  Future<Incoming?> read(Uint8List file, {required int dayStart});
}

/// @agent claude-opus-5-6
class Incoming {
  final List<IncomingRow> rows;
  final Map<String, int> unknownParts;
  final String? appVersion;
  final DateTime? savedAt;

  const Incoming({
    required this.rows,
    this.unknownParts = const {},
    this.appVersion,
    this.savedAt,
  });
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class IncomingRow {
  final String table;
  final String key;
  final int? id;
  final RowLink? describes;
  final Map<String, Object?> values;
  final bool normalized;

  const IncomingRow({
    required this.table,
    required this.key,
    this.id,
    this.describes,
    required this.values,
    this.normalized = false,
  });

  RowLink get link => RowLink(table, key);
}

/// @agent claude-opus-5-6
class RowLink {
  final String table;
  final String key;

  const RowLink(this.table, this.key);

  @override
  bool operator ==(Object other) =>
      other is RowLink && other.table == table && other.key == key;

  @override
  int get hashCode => Object.hash(table, key);
}
