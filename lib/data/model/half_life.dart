import 'dart:math' as math;

import 'package:dart_mappable/dart_mappable.dart';

part 'half_life.mapper.dart';

/// @agent claude-opus-5-6
@MappableEnum()
enum TimeUnit {
  hours(1),
  days(24),
  weeks(168);

  const TimeUnit(this.inHours);

  final int inHours;
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class HalfLife with HalfLifeMappable {
  final num from;
  final num to;
  final TimeUnit unit;

  HalfLife({required this.from, num? to, this.unit = TimeUnit.hours})
      : to = to ?? from {
    if (!isUsable(from) || !this.to.isFinite || this.to < from) {
      throw ArgumentError('no half-life: $from to ${this.to}');
    }
  }

  static bool isUsable(num value) => value > 0 && value.isFinite;

  double get shortestHours => from * unit.inHours.toDouble();

  double get longestHours => to * unit.inHours.toDouble();

  bool get isRange => from != to;

  bool differsWidelyFrom(HalfLife other) {
    final ratio = (shortestHours + longestHours) /
        (other.shortestHours + other.longestHours);
    return ratio > 2 || ratio < 0.5;
  }

  bool isIn(String quote) => _mention.allMatches(quote).any((mention) {
        final sentence = _sentenceAround(quote, mention);
        if (_tableRow.firstMatch(sentence.after) case final row?) {
          final values = [
            for (final value in _rowValue.allMatches(row[2]!))
              _valueOf(value[1]!),
          ];
          return _unitOf(row[1]!) == unit &&
              values.contains(from) &&
              values.contains(to);
        }
        final quoted = _quantityAfter(mention, sentence);
        return quoted != null &&
            quoted.unit == unit &&
            math.min(quoted.from, quoted.to) == from &&
            math.max(quoted.from, quoted.to) == to;
      });
}

typedef _Quantity = ({num from, num to, TimeUnit? unit});

const _words = {
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
};

final _number = '(?:\\d+(?:[.·]\\d+)?|${_words.keys.join('|')})';
const _deviation = r'(?:\s*(?:±|\+/-)\s*\d+(?:[.·]\d+)?)?';
const _time = r'(hours?|hrs?|h|days?|d|weeks?|months?|min(?:utes?)?|seconds?)';
const _halfLife = r'(?:half-li(?:fe|ves)|\bt\s*(?:1/2|½))';

final _mention = RegExp(_halfLife, caseSensitive: false);
final _sentenceEnd = RegExp(r'\.(?!\d)|\[…\]');
final _tableCell = RegExp(
  '^$_halfLife\\s*\\($_time\\)\\*?\\s+($_number)(?![\\w.·])',
  caseSensitive: false,
);
final _tableRow = RegExp(
  '^$_halfLife\\s*\\($_time\\)((?:\\s+$_number\\s*±\\s*$_number)+)',
  caseSensitive: false,
);
final _rowValue = RegExp('($_number)\\s*±');
final _quantity = RegExp(
  '(?<![\\w.,·-])($_number)$_deviation'
  '(?:\\s*(?:-|–|to|vs)\\s*($_number)$_deviation)?'
  '\\s*$_time(?![\\w/^-])',
  caseSensitive: false,
);
final _otherTime = RegExp(
  r'\b(?:after|for|within|every|over|beyond|at)\s+(?:about\s+|approximately\s+)?$',
  caseSensitive: false,
);
final _twoPhases = RegExp(
  r'\bbiphasic|\bdistribution and elimination\b',
  caseSensitive: false,
);

({String before, String after}) _sentenceAround(String quote, Match mention) {
  final start = _sentenceEnd
      .allMatches(quote.substring(0, mention.start))
      .lastOrNull
      ?.end;
  final end = _sentenceEnd.firstMatch(quote.substring(mention.end))?.start;
  return (
    before: quote.substring(start ?? 0, mention.start),
    after:
        quote.substring(mention.start, end == null ? null : mention.end + end),
  );
}

_Quantity? _quantityAfter(Match mention, ({String before, String after}) it) {
  if (_tableCell.firstMatch(it.after) case final cell?) {
    final value = _valueOf(cell[2]!);
    return (from: value, to: value, unit: _unitOf(cell[1]!));
  }
  final quantities = [
    for (final match in _quantity.allMatches(it.after))
      if (!_otherTime.hasMatch(it.after.substring(0, match.start)))
        (
          from: _valueOf(match[1]!),
          to: _valueOf(match[2] ?? match[1]!),
          unit: _unitOf(match[3]!),
        ),
  ];
  final isOfLastPhase =
      it.after.contains('respectively') && _twoPhases.hasMatch(it.before);
  return isOfLastPhase ? quantities.lastOrNull : quantities.firstOrNull;
}

num _valueOf(String number) =>
    _words[number.toLowerCase()] ?? num.parse(number.replaceAll('·', '.'));

TimeUnit? _unitOf(String unit) => switch (unit.toLowerCase()) {
      'h' || 'hr' || 'hrs' || 'hour' || 'hours' => TimeUnit.hours,
      'd' || 'day' || 'days' => TimeUnit.days,
      'week' || 'weeks' => TimeUnit.weeks,
      _ => null,
    };
