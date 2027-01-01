import 'dart:convert';
import 'dart:typed_data';

import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/peptide_tracker/diary_rows.dart';
import 'package:mona/services/import/peptide_tracker/entries.dart';
import 'package:mona/services/import/source.dart';

const _app = 'peptidetracker.ai';

/// @agent claude-opus-5-6
class PeptideTracker implements Source {
  const PeptideTracker();

  @override
  String get id => 'peptide_tracker';

  @override
  String get name => 'Peptide Tracker';

  @override
  bool get usesDayStart => false;

  @override
  Future<Incoming?> read(
    Uint8List file, {
    required int dayStart,
    Map<String, String> answers = const {},
  }) async {
    final text = utf8.decode(file, allowMalformed: true);
    if (!text.contains(_app)) return null;
    if (_isNestedDeeply(text)) {
      throw FormatException(t.backupDamaged(error: 'JSON'));
    }
    final Object? json;
    try {
      json = jsonDecode(text.startsWith('\uFEFF') ? text.substring(1) : text);
    } on FormatException {
      if (!text.trimLeft().startsWith('{')) return null;
      throw FormatException(t.backupDamaged(error: 'JSON'));
    }
    if (json is! Map<String, Object?>) return null;
    final metadata = switch (json['metadata']) {
      final Map<String, Object?> values => ExportEntry('metadata', values),
      _ => null,
    };
    if (metadata?.text('app') != _app) return null;
    return DiaryRows(json, metadata!, dayStart: dayStart, answers: answers)
        .read();
  }
}

/// @agent claude-opus-5-6
bool _isNestedDeeply(String json) {
  var depth = 0;
  var isText = false;
  for (var i = 0; i < json.length; i++) {
    switch (json[i]) {
      case r'\' when isText:
        i++;
      case '"':
        isText = !isText;
      case '[' || '{' when !isText:
        if (++depth > 100) return true;
      case ']' || '}' when !isText:
        depth--;
    }
  }
  return false;
}
