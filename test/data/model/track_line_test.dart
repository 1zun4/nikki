import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/track_line.dart';

/// @agent claude-opus-5-6
TrackPoint _at(double x, double y, [LabBound bound = LabBound.exact]) =>
    (x: x, y: y, bound: bound);

/// @agent claude-opus-5-6
void main() {
  test('gives the points of the window and one more on each side', () {
    final line = TrackLine([for (var x = 0.0; x < 100; x++) _at(x, x)]);
    final piece = line.between(10.5, 14.5, daysPerPoint: 0.1).single;
    expect([for (final point in piece) point.x], [10, 11, 12, 13, 14, 15]);
  });

  test('gives nothing where nothing is', () {
    final line = TrackLine([_at(1, 1), _at(50, 2)], longestGap: 7);
    expect(line.between(10, 20, daysPerPoint: 0.1), isEmpty);
    expect(TrackLine(const []).between(0, 9, daysPerPoint: 1), isEmpty);
  });

  test('draws through the window when both neighbours lie outside', () {
    final line = TrackLine([_at(0, 1), _at(100, 2)]);
    expect(line.between(40, 50, daysPerPoint: 0.1).single, hasLength(2));
  });

  test('breaks where a week is missing', () {
    final line = TrackLine(
      [_at(0, 1), _at(7, 1), _at(14.5, 1)],
      longestGap: 7,
    );
    expect(
        line.between(0, 20, daysPerPoint: 0.1).map((it) => it.length), [2, 1]);
  });

  test('never joins a value that is only a bound', () {
    final line = TrackLine([
      _at(0, 5),
      _at(1, 4),
      _at(2, 3, LabBound.below),
      _at(3, 4),
      _at(4, 9, LabBound.above),
    ]);
    expect(line.between(0, 9, daysPerPoint: 0.1).map((it) => it.length),
        [2, 1, 1, 1]);
    expect(line.hasBounds, isTrue);
  });

  test('thins five years without losing the highest and lowest value', () {
    final random = math.Random(4);
    final points = [
      for (var i = 0; i < 20000; i++) _at(i / 11, random.nextDouble() * 100),
    ];
    points[7777] = _at(points[7777].x, 500);
    points[12345] = _at(points[12345].x, -40);
    final line = TrackLine(points);
    for (final daysPerPoint in [0.2, 2.0, 12.0, 100.0]) {
      final thinned = line.between(0, 1900, daysPerPoint: daysPerPoint).single;
      final values = [for (final point in thinned) point.y];
      expect((values.min, values.max), (-40, 500), reason: '$daysPerPoint');
      expect(thinned.length, lessThan(4 * 1900 / daysPerPoint + 4));
      expect(thinned.isSorted((a, b) => a.x.compareTo(b.x)), isTrue);
      expect(points.toSet().containsAll(thinned), isTrue);
    }
  });

  test('keeps the extremes of every stretch where the window ends', () {
    final points = [
      for (var i = 0; i < 4000; i++) _at(i / 4, math.sin(i / 9) * i),
    ];
    final line = TrackLine(points);
    for (var from = 0.0; from < 700; from += 37) {
      final inside = points.where((it) => it.x >= from && it.x <= from + 300);
      final shown = line.between(from, from + 300, daysPerPoint: 2).single;
      expect(shown.map((it) => it.y).max,
          greaterThanOrEqualTo(inside.map((it) => it.y).max - 1e-9));
    }
  });

  test('does not thin twice for the same zoom', () {
    final line = TrackLine([for (var x = 0.0; x < 999; x++) _at(x, x % 7)]);
    final first = line.between(0, 999, daysPerPoint: 5).single;
    final second = line.between(0, 999, daysPerPoint: 6).single;
    expect(second, first);
  });
}
