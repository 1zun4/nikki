import 'dart:typed_data';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
abstract interface class Source {
  String get id;
  String get name;
  bool get usesDayStart;

  Future<Incoming?> read(Uint8List file, {required int dayStart});
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class Incoming {
  final List<IncomingRow> rows;
  final Map<String, int> unknownParts;
  final List<int> skippedLines;
  final String? appVersion;
  final DateTime? savedAt;
  final bool onlyMissingDays;

  const Incoming({
    required this.rows,
    this.unknownParts = const {},
    this.skippedLines = const [],
    this.appVersion,
    this.savedAt,
    this.onlyMissingDays = false,
  });
}

/// @agent claude-opus-5-6
class IncomingRow {
  final String table;
  final String key;
  final int? id;
  final RowLink? describes;
  final Map<String, Object?> values;

  const IncomingRow({
    required this.table,
    required this.key,
    this.id,
    this.describes,
    required this.values,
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
