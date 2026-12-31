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

  bool isIn(String quote) {
    final range = isRange ? r'\s*(?:-|–|to)\s*' '${RegExp.escape('$to')}' : '';
    return RegExp(
      r'half-life[^.]*?(?<![\d.,])(?<!\d\s*(?:-|–|to)\s*)'
      '${RegExp.escape('$from')}$range\\s+${unit.name.replaceFirst(RegExp(r's$'), '')}',
      caseSensitive: false,
    ).hasMatch(quote);
  }
}
