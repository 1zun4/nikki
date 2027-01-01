import 'dart:typed_data';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
abstract interface class Source {
  String get id;
  String get name;
  bool get usesDayStart;

  Future<Incoming?> read(
    Uint8List file, {
    required int dayStart,
    Map<String, String> answers,
  });
}

/// @agent claude-opus-5-6
typedef SourceSection = ({String name, int inFile, int read});

/// @agent claude-opus-5-6
typedef SourceAnswer = ({String value, String label});

/// @agent claude-opus-5-6
class SourceQuestion {
  final String id;
  final String title;
  final String? hint;
  final List<SourceAnswer> options;
  final String answer;

  const SourceQuestion({
    required this.id,
    required this.title,
    this.hint,
    required this.options,
    required this.answer,
  });

  String get answerLabel =>
      options.firstWhere((it) => it.value == answer).label;
}

/// @agent claude-opus-5-6
enum UnusedReason {
  noPlace,
  unknownShape,
  unknownWord,
  unreadable,
  leftOut,
  unclear,
  noDose,
  doubled,
  unanswered,
}

/// @agent claude-opus-5-6
class UnusedPart {
  final String section;
  final String? field;
  final UnusedReason reason;
  final int count;
  final bool isMinor;

  const UnusedPart(
    this.section, {
    this.field,
    required this.reason,
    required this.count,
    this.isMinor = false,
  });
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
  final List<SourceSection> sections;
  final List<UnusedPart> unusedParts;
  final List<SourceQuestion> questions;
  final List<String> notices;

  const Incoming({
    required this.rows,
    this.unknownParts = const {},
    this.skippedLines = const [],
    this.appVersion,
    this.savedAt,
    this.onlyMissingDays = false,
    this.sections = const [],
    this.unusedParts = const [],
    this.questions = const [],
    this.notices = const [],
  });

  Incoming without(
    bool Function(IncomingRow row) isLeftOut, {
    required String notice,
  }) =>
      rows.any(isLeftOut)
          ? Incoming(
              rows: [
                for (final row in rows)
                  if (!isLeftOut(row)) row,
              ],
              unknownParts: unknownParts,
              skippedLines: skippedLines,
              appVersion: appVersion,
              savedAt: savedAt,
              onlyMissingDays: onlyMissingDays,
              sections: sections,
              unusedParts: unusedParts,
              questions: questions,
              notices: [...notices, notice],
            )
          : this;
}

/// @agent claude-opus-5-6
class IncomingRow {
  final String table;
  final String key;
  final int? twin;
  final String? part;
  final int? id;
  final RowLink? describes;
  final RowLink? owner;
  final bool isKept;
  final Map<String, Object?> values;

  const IncomingRow({
    required this.table,
    required this.key,
    this.twin,
    this.part,
    this.id,
    this.describes,
    this.owner,
    this.isKept = false,
    required this.values,
  });

  String nameAs(int twin) => part == null ? '$key#$twin' : '$key#$twin/$part';

  String get name => switch (twin) {
        final twin? => nameAs(twin),
        null => key,
      };

  RowLink get link => RowLink(table, name);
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
