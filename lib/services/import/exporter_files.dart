import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/csv.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/linked_apps/answer.dart';
import 'package:mona/services/linked_apps/nutrients.dart';
import 'package:mona/util/string_parsing.dart';

const _largestFile = 50 * 1024 * 1024;

const _scaleColumns = {
  'weight_kg': (MeasurementKind.weight, 'kg', 1000.0),
  'fat_pct': (MeasurementKind.fatPct, '%', 100.0),
  'muscle': (MeasurementKind.muscle, 'kg', 1000.0),
  'water_pct': (MeasurementKind.waterPct, '%', 100.0),
  'visceral_fat': (MeasurementKind.visceralFat, '', 1000.0),
  'bone_kg': (MeasurementKind.bone, 'kg', 1000.0),
};

const _totalColumns = {
  'energy_kcal': MeasurementKind.energy,
  'energy_goal_kcal': MeasurementKind.energyGoal,
  'carbs_g': MeasurementKind.carbs,
  'protein_g': MeasurementKind.protein,
  'fat_g': MeasurementKind.fat,
  'water_ml': MeasurementKind.water,
  'steps': MeasurementKind.steps,
  'activity_energy_kcal': MeasurementKind.activeEnergy,
};

/// @agent claude-opus-5-6
enum _Kind {
  readings({'time', 'weight_kg', 'muscle', 'impedance'}),
  dailySummary({'date', 'energy_kcal', 'energy_goal_kcal'}),
  nutritionLog({'date', 'logged_at', 'meal', 'entry_id', 'type'}),
  mealSummary({'date', 'meal', 'entry_count'});

  final Set<String> columns;

  const _Kind(this.columns);
}

/// @agent claude-opus-5-6
typedef _Line = ({int number, Map<String, String> cells});

/// @agent claude-opus-5-6
class ExporterFiles implements Source {
  const ExporterFiles();

  @override
  String get id => 'exporter_files';

  @override
  String get name => 'Mi Fit, YAZIO';

  @override
  bool get usesDayStart => false;

  @override
  Future<Incoming?> read(
    Uint8List file, {
    required int dayStart,
    Map<String, String> answers = const {},
  }) async {
    final known = <_Kind, List<_Line>>{};
    final others = <String, int>{};
    for (final (name, content) in _filesIn(file)) {
      final lines = _linesOf(content);
      if (lines == null) continue;
      final kind = _Kind.values
          .where((kind) => lines.columns.containsAll(kind.columns))
          .firstOrNull;
      if (kind == null) {
        if (lines.lines.isNotEmpty) others[name] = lines.lines.length;
      } else {
        (known[kind] ??= []).addAll(lines.lines);
      }
    }
    if (known.isEmpty) return null;

    final reading = _Reading(hasLog: known.containsKey(_Kind.nutritionLog));
    for (final kind in _Kind.values) {
      for (final line in known[kind] ?? const <_Line>[]) {
        reading.add(kind, line);
      }
    }
    return Incoming(
      rows: reading.rows,
      unknownParts: {...reading.unknown, ...others},
      skippedLines: reading.skipped,
      onlyMissingDays: true,
    );
  }

  Iterable<(String, List<int>)> _filesIn(Uint8List file) sync* {
    if (file.length < 4 || file[0] != 0x50 || file[1] != 0x4B) {
      yield ('', file);
      return;
    }
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(file);
    } on Exception {
      throw FormatException(t.importUnreadable);
    }
    for (final entry in zip.files) {
      if (!entry.isFile || !entry.name.toLowerCase().endsWith('.csv')) continue;
      if (entry.size > _largestFile) throw FormatException(t.importUnreadable);
      yield (entry.name.split('/').last, entry.content);
    }
  }

  ({Set<String> columns, List<_Line> lines})? _linesOf(List<int> file) {
    final String text;
    try {
      text = utf8.decode(file);
    } on FormatException {
      return null;
    }
    if (text.trimLeft().startsWith(RegExp(r'[{\[]'))) return null;
    final records = parseCsv(text, detectDelimiter(text))
      ..removeWhere((record) => record.cells.every((it) => it.trim().isEmpty));
    if (records.isEmpty) return null;
    final columns = [
      for (final name in records.first.cells) name.trim().toLowerCase(),
    ];
    return (
      columns: columns.toSet(),
      lines: [
        for (final (:line, :cells) in records.skip(1))
          (
            number: line,
            cells: {
              for (final (i, column) in columns.indexed)
                if (i < cells.length && cells[i].trim().isNotEmpty)
                  column: cells[i].trim(),
            },
          ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _Reading {
  final bool hasLog;
  final rows = <IncomingRow>[];
  final unknown = <String, int>{};
  final skipped = <int>[];
  final _keys = <(String, String), int>{};
  final _loggedDays = <String>{};

  _Reading({required this.hasLog});

  void add(_Kind kind, _Line line) {
    final sieve = Sieve();
    final cells = line.cells;
    switch (kind) {
      case _Kind.readings:
        _addReading(cells, sieve);
      case _Kind.dailySummary:
        _addTotals(cells, sieve);
      case _Kind.nutritionLog || _Kind.mealSummary:
        _addMeal(cells, sieve, isSummary: kind == _Kind.mealSummary);
    }
    if (sieve.leftOut > 0) skipped.add(line.number);
  }

  void _addReading(Map<String, String> cells, Sieve sieve) {
    final time = sieve.time(cells['time']);
    if (time == null) return;
    for (final MapEntry(key: column, value: (kind, unit, max))
        in _scaleColumns.entries) {
      if (sieve.positive(_number(cells[column]), max: max) case final value?) {
        _addMeasurement(time, kind, value, unit,
            source: 'scale',
            key: '${time.millisecondsSinceEpoch ~/ 1000}/${kind.dbName}');
      }
    }
    _note(cells, {'time', ..._scaleColumns.keys});
  }

  void _addTotals(Map<String, String> cells, Sieve sieve) {
    final day = sieve.day(cells['date']);
    if (day == null) return;
    final energy = sieve.positive(_number(cells['energy_kcal']));
    for (final MapEntry(key: column, value: kind) in _totalColumns.entries) {
      final isMacro = kind == MeasurementKind.carbs ||
          kind == MeasurementKind.protein ||
          kind == MeasurementKind.fat;
      final value = switch (kind) {
        MeasurementKind.energy => energy,
        _ when isMacro && energy == null => null,
        _ when isMacro => sieve.number(_number(cells[column])),
        _ => sieve.positive(_number(cells[column])),
      };
      if (value == null) continue;
      _addMeasurement(
          DateTime.parse('${day}T12:00:00'), kind, value, kind.dayTotalUnit,
          source: 'yazio', key: '$day/${kind.dbName}');
    }
    _note(cells, {
      'date',
      ..._totalColumns.keys,
      if (hasLog) ...nutrientColumns,
    });
  }

  void _addMeal(Map<String, String> cells, Sieve sieve,
      {required bool isSummary}) {
    final day = sieve.day(cells['date']);
    if (day == null) return;
    if (isSummary) {
      if (_loggedDays.contains(day)) return;
    } else {
      _loggedDays.add(day);
    }
    final daytime = cells['meal'] ?? '';
    final id = isSummary ? daytime : cells['entry_id'];
    final key = '$day/${id ?? daytime}';
    final number = _timesRead('nikki_meals', key);
    if (id != null && number > 1) return;
    final isRecipe = cells['type'] == 'recipe_portion';
    final meal = Meal(
      day: day,
      time: wallTime(cells['logged_at'] ?? ''),
      daytime: daytime,
      food: switch (cells['source_id']) {
        final id? => isRecipe ? 'recipe/$id' : id,
        null => null,
      },
      name: textIn(cells['product']),
      producer: textIn(cells['producer']),
      amount: sieve.number(_number(cells['amount'])),
      unit: isRecipe ? 'portion' : null,
      serving: cells['serving'],
      servingQuantity: sieve.number(_number(cells['serving_quantity'])),
      nutrients: {
        for (final column in nutrientColumns)
          if (sieve.number(_number(cells[column])) case final value?)
            column: value,
      },
      source: 'yazio',
      key: number == 1 ? key : '$key#$number',
    );
    rows.add(
        IncomingRow(table: 'nikki_meals', key: meal.key, values: meal.toMap()));
    _note(cells, {
      'date',
      'logged_at',
      'meal',
      'entry_id',
      'source_id',
      'product',
      'producer',
      'type',
      'amount',
      'serving',
      'serving_quantity',
      'entry_count',
      ...nutrientColumns,
    });
  }

  void _addMeasurement(
      DateTime time, MeasurementKind kind, double value, String unit,
      {required String source, required String key}) {
    if (_timesRead('nikki_measurements', key) > 1) return;
    final row = Measurement(
      id: 0,
      time: time,
      kind: kind,
      value: value,
      unit: unit,
      source: source,
      key: key,
    ).toMap()
      ..remove('id');
    rows.add(IncomingRow(table: 'nikki_measurements', key: key, values: row));
  }

  Object? _number(String? cell) =>
      cell == null ? null : decimalNumber(cell) ?? cell;

  int _timesRead(String table, String key) =>
      _keys.update((table, key), (it) => it + 1, ifAbsent: () => 1);

  void _note(Map<String, String> cells, Set<String> known) {
    for (final column in cells.keys) {
      if (!known.contains(column)) {
        unknown[column] = (unknown[column] ?? 0) + 1;
      }
    }
  }
}
