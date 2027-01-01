import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// @agent claude-opus-5-6
@immutable
class TimeWindow {
  static const shortestDays = 7.0;

  final double from;
  final double to;

  const TimeWindow(this.from, this.to);

  double get days => to - from;

  TimeWindow moved(double days) => TimeWindow(from + days, to + days);

  TimeWindow lasting(double days, {required double around}) {
    final before = (around - from) / this.days * days;
    return TimeWindow(around - before, around - before + days);
  }

  TimeWindow within(TimeWindow outer) {
    final length = math.min(
        math.max(days, shortestDays), math.max(outer.days, shortestDays));
    final sized = lasting(length, around: (from + to) / 2);
    if (sized.to > outer.to) return TimeWindow(outer.to - length, outer.to);
    if (sized.from < outer.from) {
      return TimeWindow(outer.from, outer.from + length);
    }
    return sized;
  }

  @override
  bool operator ==(Object other) =>
      other is TimeWindow && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => 'TimeWindow($from, $to)';
}
