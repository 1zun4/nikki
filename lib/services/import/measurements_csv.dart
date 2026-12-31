import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:clock/clock.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/source.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const _dateColumns = {'time', 'date', 'datetime', 'timestamp'};
const _sourceColumns = {'source'};

const _columnKinds = <String, (MeasurementKind, String)>{
  'weight': (MeasurementKind.weight, 'kg'),
  'weight_kg': (MeasurementKind.weight, 'kg'),
  'weight_lb': (MeasurementKind.weight, 'lb'),
  'weight_lbs': (MeasurementKind.weight, 'lb'),
  'fat': (MeasurementKind.fatPct, '%'),
  'fat_pct': (MeasurementKind.fatPct, '%'),
  'body_fat': (MeasurementKind.fatPct, '%'),
  'body_fat_pct': (MeasurementKind.fatPct, '%'),
  'muscle': (MeasurementKind.muscle, 'kg'),
  'muscle_kg': (MeasurementKind.muscle, 'kg'),
  'muscle_lb': (MeasurementKind.muscle, 'lb'),
  'muscle_lbs': (MeasurementKind.muscle, 'lb'),
  'muscle_pct': (MeasurementKind.muscle, '%'),
  'water': (MeasurementKind.waterPct, '%'),
  'water_pct': (MeasurementKind.waterPct, '%'),
  'body_water_pct': (MeasurementKind.waterPct, '%'),
  'visceral': (MeasurementKind.visceralFat, ''),
  'visceral_fat': (MeasurementKind.visceralFat, ''),
  'bone': (MeasurementKind.bone, 'kg'),
  'bone_kg': (MeasurementKind.bone, 'kg'),
  'bone_lb': (MeasurementKind.bone, 'lb'),
  'bone_lbs': (MeasurementKind.bone, 'lb'),
  'bone_mass': (MeasurementKind.bone, 'kg'),
  'bone_mass_kg': (MeasurementKind.bone, 'kg'),
  'bone_mass_lb': (MeasurementKind.bone, 'lb'),
  'bust': (MeasurementKind.bust, 'cm'),
  'bust_cm': (MeasurementKind.bust, 'cm'),
  'bust_in': (MeasurementKind.bust, 'in'),
  'under_bust': (MeasurementKind.underBust, 'cm'),
  'under_bust_cm': (MeasurementKind.underBust, 'cm'),
  'under_bust_in': (MeasurementKind.underBust, 'in'),
  'under': (MeasurementKind.underBust, 'cm'),
  'under_cm': (MeasurementKind.underBust, 'cm'),
  'under_in': (MeasurementKind.underBust, 'in'),
  'waist_navel': (MeasurementKind.waistNavel, 'cm'),
  'waist_navel_cm': (MeasurementKind.waistNavel, 'cm'),
  'waist_navel_in': (MeasurementKind.waistNavel, 'in'),
  'waist_narrowest': (MeasurementKind.waistNarrowest, 'cm'),
  'waist_narrowest_cm': (MeasurementKind.waistNarrowest, 'cm'),
  'waist_narrowest_in': (MeasurementKind.waistNarrowest, 'in'),
  'waist_who': (MeasurementKind.waistWho, 'cm'),
  'waist_who_cm': (MeasurementKind.waistWho, 'cm'),
  'waist_who_in': (MeasurementKind.waistWho, 'in'),
  'hip': (MeasurementKind.hip, 'cm'),
  'hip_cm': (MeasurementKind.hip, 'cm'),
  'hip_in': (MeasurementKind.hip, 'in'),
  'hips': (MeasurementKind.hip, 'cm'),
  'hips_cm': (MeasurementKind.hip, 'cm'),
  'hips_in': (MeasurementKind.hip, 'in'),
  'thigh': (MeasurementKind.thigh, 'cm'),
  'thigh_cm': (MeasurementKind.thigh, 'cm'),
  'thigh_in': (MeasurementKind.thigh, 'in'),
  'arm': (MeasurementKind.arm, 'cm'),
  'arm_cm': (MeasurementKind.arm, 'cm'),
  'arm_in': (MeasurementKind.arm, 'in'),
  'neck': (MeasurementKind.neck, 'cm'),
  'neck_cm': (MeasurementKind.neck, 'cm'),
  'neck_in': (MeasurementKind.neck, 'in'),
};

/// @agent gemini-4-neon
class MeasurementsCsv implements Source {
  const MeasurementsCsv();

  @override
  String get id => 'measurements_csv';

  @override
  String get name => t.measurementsCsv;

  @override
  bool get usesDayStart => false;

  @override
  Future<Incoming?> read(Uint8List file, {required int dayStart}) async {
    final String text;
    try {
      text = utf8.decode(file);
    } on FormatException {
      return null;
    }
    final trimmed = text.trimLeft();
    if (trimmed.isEmpty || trimmed.startsWith('{') || trimmed.startsWith('[')) {
      return null;
    }

    final delimiter = _detectDelimiter(text);
    final records = _parseCsvWithLines(text, delimiter);
    if (records.length < 2) return null;

    final rawHeaders = records.first.cells;
    final headers = [for (final h in rawHeaders) _normalizeHeader(h)];

    int? dateCol;
    int? sourceCol;
    final kindCols = <int, (MeasurementKind, String)>{};
    final unknownCols = <int, String>{};

    for (var i = 0; i < headers.length; i++) {
      final norm = headers[i];
      if (norm.isEmpty) continue;
      if (dateCol == null && _dateColumns.contains(norm)) {
        dateCol = i;
      } else if (sourceCol == null && _sourceColumns.contains(norm)) {
        sourceCol = i;
      } else if (_columnKinds[norm] case final mapping?) {
        kindCols[i] = mapping;
      } else {
        unknownCols[i] = rawHeaders[i].trim();
      }
    }

    if (dateCol == null || kindCols.isEmpty) return null;

    final rows = <IncomingRow>[];
    final unknownParts = <String, int>{};
    final skippedLines = <int>[];
    final seenCounts = <String, int>{};

    for (var r = 1; r < records.length; r++) {
      final (:line, :cells) = records[r];
      if (cells.every((cell) => cell.trim().isEmpty)) continue;
      if (dateCol >= cells.length) {
        skippedLines.add(line);
        continue;
      }
      final rawTime = cells[dateCol].trim();
      final parsedTime = _parseTime(rawTime);
      if (parsedTime == null) {
        skippedLines.add(line);
        continue;
      }
      final timeIso = parsedTime.toIso8601String();
      final rowSource = sourceCol != null &&
              sourceCol < cells.length &&
              cells[sourceCol].trim().isNotEmpty
          ? cells[sourceCol].trim()
          : 'csv';

      var hadBadValue = false;
      for (final entry in kindCols.entries) {
        if (entry.key >= cells.length) continue;
        final rawVal = cells[entry.key].trim();
        if (rawVal.isEmpty) continue;
        final (kind, unit) = entry.value;
        final parsed = _parsePositiveDouble(rawVal);
        final isPercent = kind.isPercentage || unit == '%';
        if (parsed == null || (isPercent && parsed > 100.0)) {
          hadBadValue = true;
          continue;
        }
        final baseKey = '$rawTime/${kind.dbName}';
        final count = (seenCounts[baseKey] ?? 0) + 1;
        seenCounts[baseKey] = count;
        final key = count == 1 ? baseKey : '$baseKey#$count';
        rows.add(IncomingRow(
          table: 'nikki_measurements',
          key: key,
          values: {
            'time': timeIso,
            'kind': kind.dbName,
            'value': parsed,
            'unit': unit,
            'source': rowSource,
            'key': key,
          },
        ));
      }

      for (var c = rawHeaders.length; c < cells.length; c++) {
        if (cells[c].trim().isNotEmpty) {
          hadBadValue = true;
          break;
        }
      }
      if (hadBadValue) skippedLines.add(line);

      for (final entry in unknownCols.entries) {
        if (entry.key >= cells.length) continue;
        if (cells[entry.key].trim().isEmpty) continue;
        unknownParts[entry.value] = (unknownParts[entry.value] ?? 0) + 1;
      }
    }

    return Incoming(
      rows: rows,
      unknownParts: unknownParts,
      skippedLines: skippedLines,
    );
  }
}

/// @agent gemini-4-neon
String formatMeasurementsCsv(List<Measurement> measurements) {
  final ordered = [...measurements]..sort((a, b) {
      final cmp = a.time.compareTo(b.time);
      if (cmp != 0) return cmp;
      final srcCmp = a.source.compareTo(b.source);
      if (srcCmp != 0) return srcCmp;
      return a.kind.index.compareTo(b.kind.index);
    });

  final columns = <(MeasurementKind, String)>[];
  final columnSet = <(MeasurementKind, String)>{};
  for (final kind in MeasurementKind.values) {
    final units = SplayTreeSet<String>();
    for (final m in ordered) {
      if (m.kind == kind) units.add(m.unit);
    }
    for (final u in units) {
      final col = (kind, u);
      if (columnSet.add(col)) columns.add(col);
    }
  }

  final byTimeSource = SplayTreeMap<(String, String), List<Measurement>>(
    (a, b) {
      final cmp = a.$1.compareTo(b.$1);
      return cmp != 0 ? cmp : a.$2.compareTo(b.$2);
    },
  );
  for (final m in ordered) {
    (byTimeSource[(m.time.toIso8601String(), m.source)] ??= []).add(m);
  }

  final buffer = StringBuffer();
  final header = [
    'time',
    'source',
    for (final col in columns) _exportColumnName(col.$1, col.$2)
  ];
  buffer.writeln(header.map(_csvEscape).join(','));

  for (final entry in byTimeSource.entries) {
    final (timeIso, source) = entry.key;
    final buckets = <(MeasurementKind, String), List<double>>{};
    var maxRows = 1;
    for (final m in entry.value) {
      final list = (buckets[(m.kind, m.unit)] ??= [])..add(m.value);
      if (list.length > maxRows) maxRows = list.length;
    }
    for (var i = 0; i < maxRows; i++) {
      final cells = <String>[timeIso, source];
      for (final col in columns) {
        final list = buckets[col];
        final value = list != null && i < list.length ? list[i] : null;
        cells.add(value == null ? '' : _formatNumber(value));
      }
      buffer.writeln(cells.map(_csvEscape).join(','));
    }
  }
  return buffer.toString();
}

/// @agent gemini-4-neon
Future<bool> shareMeasurementsCsv(
  List<Measurement> measurements, {
  Rect? sharePositionOrigin,
}) async {
  final csv = formatMeasurementsCsv(measurements);
  final ts =
      clock.now().toIso8601String().split('.').first.replaceAll(':', '-');
  final name = 'nikki_measurements_$ts.csv';
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$name');
  await file.writeAsString(csv);
  final result = await Share.shareXFiles(
    [XFile(file.path, mimeType: 'text/csv')],
    subject: name,
    sharePositionOrigin: sharePositionOrigin,
  );
  return result.status == ShareResultStatus.success;
}

/// @agent gemini-4-neon
String _detectDelimiter(String input) {
  var commas = 0;
  var semis = 0;
  var inQuotes = false;
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          i++;
        } else {
          inQuotes = false;
        }
      }
    } else if (ch == '"') {
      inQuotes = true;
    } else if (ch == '\r' || ch == '\n') {
      break;
    } else if (ch == ',') {
      commas++;
    } else if (ch == ';') {
      semis++;
    }
  }
  return semis > commas ? ';' : ',';
}

/// @agent gemini-4-neon
String _exportColumnName(MeasurementKind kind, String unit) =>
    switch ((kind, unit.trim().toLowerCase())) {
      (MeasurementKind.weight, 'lb') => 'weight_lb',
      (MeasurementKind.weight, _) => 'weight_kg',
      (MeasurementKind.fatPct, _) => 'fat_pct',
      (MeasurementKind.muscle, 'lb') => 'muscle_lb',
      (MeasurementKind.muscle, '%') => 'muscle_pct',
      (MeasurementKind.muscle, _) => 'muscle_kg',
      (MeasurementKind.waterPct, _) => 'water_pct',
      (MeasurementKind.visceralFat, _) => 'visceral_fat',
      (MeasurementKind.bone, 'lb') => 'bone_lb',
      (MeasurementKind.bone, _) => 'bone_kg',
      (final tape, 'in') => '${tape.dbName}_in',
      (final tape, _) => '${tape.dbName}_cm',
    };

/// @agent gemini-4-neon
String _normalizeHeader(String raw) => raw
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[\(\)\[\],]'), ' ')
    .replaceAll('%', ' pct ')
    .trim()
    .replaceAll(RegExp(r'[\s\-/]+'), '_');

final _isoDateTimePattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,6}))?)?(Z|z|[+-]\d{2}:?\d{2})?)?$',
);

final _deDateTimePattern = RegExp(
  r'^(\d{1,2})\.(\d{1,2})\.(\d{4})(?:[ T](\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
);

/// @agent gemini-4-neon
DateTime? _parseTime(String raw) {
  if (raw.isEmpty) return null;

  final iso = _isoDateTimePattern.firstMatch(raw);
  if (iso != null) {
    final y = int.parse(iso.group(1)!);
    final m = int.parse(iso.group(2)!);
    final d = int.parse(iso.group(3)!);
    final h = iso.group(4) == null ? 0 : int.parse(iso.group(4)!);
    final min = iso.group(5) == null ? 0 : int.parse(iso.group(5)!);
    final sec = iso.group(6) == null ? 0 : int.parse(iso.group(6)!);
    final frac = iso.group(7);
    final ms =
        frac == null ? 0 : int.parse(frac.padRight(3, '0').substring(0, 3));
    final zone = iso.group(8);
    if (!_validCalendar(y, m, d, h, min, sec)) return null;
    if (zone == 'Z' || zone == 'z') {
      return DateTime.utc(y, m, d, h, min, sec, ms).toLocal();
    }
    return DateTime(y, m, d, h, min, sec, ms);
  }

  final de = _deDateTimePattern.firstMatch(raw);
  if (de != null) {
    final d = int.parse(de.group(1)!);
    final m = int.parse(de.group(2)!);
    final y = int.parse(de.group(3)!);
    final h = de.group(4) == null ? 0 : int.parse(de.group(4)!);
    final min = de.group(5) == null ? 0 : int.parse(de.group(5)!);
    final sec = de.group(6) == null ? 0 : int.parse(de.group(6)!);
    if (!_validCalendar(y, m, d, h, min, sec)) return null;
    return DateTime(y, m, d, h, min, sec);
  }

  return null;
}

/// @agent gemini-4-neon
bool _validCalendar(int y, int m, int d, int h, int min, int sec) {
  if (m < 1 || m > 12 || d < 1 || d > 31) return false;
  if (h < 0 || h > 23 || min < 0 || min > 59 || sec < 0 || sec > 59) {
    return false;
  }
  final check = DateTime.utc(y, m, d);
  return check.year == y && check.month == m && check.day == d;
}

/// @agent gemini-4-neon
double? _parsePositiveDouble(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return null;
  final hasDot = s.contains('.');
  final hasComma = s.contains(',');
  if (hasDot && hasComma) {
    if (s.lastIndexOf(',') > s.lastIndexOf('.')) {
      if (!RegExp(r'^\d{1,3}(\.\d{3})+(,\d+)?$').hasMatch(s)) return null;
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else {
      if (!RegExp(r'^\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(s)) return null;
      s = s.replaceAll(',', '');
    }
  } else if (hasComma) {
    s = s.replaceAll(',', '.');
  }
  final value = double.tryParse(s);
  if (value == null || !value.isFinite || value <= 0) return null;
  return value;
}

/// @agent gemini-4-neon
String _formatNumber(double value) {
  final rounded = value.roundToDouble();
  if ((value - rounded).abs() < 1e-9) return rounded.toInt().toString();
  return value.toString();
}

/// @agent gemini-4-neon
String _csvEscape(String value) {
  if (value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

/// @agent gemini-4-neon
List<({int line, List<String> cells})> _parseCsvWithLines(
  String input,
  String delimiter,
) {
  final rows = <({int line, List<String> cells})>[];
  var row = <String>[];
  final cell = StringBuffer();
  var inQuotes = false;
  var currentLine = 1;
  var rowStartLine = 1;

  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        if (ch == '\r') {
          currentLine++;
          if (i + 1 < input.length && input[i + 1] == '\n') {
            cell.write('\r\n');
            i++;
            continue;
          }
        } else if (ch == '\n') {
          currentLine++;
        }
        cell.write(ch);
      }
    } else if (ch == '"' && cell.isEmpty) {
      inQuotes = true;
    } else if (ch == delimiter) {
      row.add(cell.toString());
      cell.clear();
    } else if (ch == '\r') {
      row.add(cell.toString());
      cell.clear();
      rows.add((line: rowStartLine, cells: row));
      row = <String>[];
      currentLine++;
      if (i + 1 < input.length && input[i + 1] == '\n') i++;
      rowStartLine = currentLine;
    } else if (ch == '\n') {
      row.add(cell.toString());
      cell.clear();
      rows.add((line: rowStartLine, cells: row));
      row = <String>[];
      currentLine++;
      rowStartLine = currentLine;
    } else {
      cell.write(ch);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) {
    row.add(cell.toString());
    rows.add((line: rowStartLine, cells: row));
  }
  return rows;
}
