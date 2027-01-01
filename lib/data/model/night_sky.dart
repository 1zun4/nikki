import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_intake.dart';

/// @agent claude-opus-5-6
@immutable
class Star {
  final Date date;
  final int run;

  const Star(this.date, this.run);

  double get brightness => math.min(1, math.log(run) / math.log(365));

  @override
  bool operator ==(Object other) =>
      other is Star && other.date == date && other.run == run;

  @override
  int get hashCode => Object.hash(date, run);

  @override
  String toString() => '$date: $run';
}

/// @agent claude-opus-5-6
class NightSky {
  final List<Star> stars;

  NightSky._(this.stars);

  factory NightSky.of(
    Iterable<DoseHistory> histories, {
    Iterable<MedicationIntake> withoutSchedule = const [],
  }) {
    final today = Date.today();
    final states = <Date, Set<DoseState>>{};
    for (final history in histories) {
      for (final dose in history.between(history.firstDate, today)) {
        if (dose.isPlannedDose) (states[dose.date] ??= {}).add(dose.state);
      }
    }
    for (final intake in withoutSchedule) {
      if (intake.scheduledDate case final date? when !date.isAfter(today)) {
        (states[date] ??= {}).add(DoseState.taken);
      }
    }

    final stars = <Star>[];
    var run = 0;
    for (final date in states.keys.toList()
      ..sort((a, b) => a.value.compareTo(b.value))) {
      final day = states[date]!;
      if (day.contains(DoseState.missed) || day.contains(DoseState.open)) {
        run = 0;
      } else if (!day.contains(DoseState.skipped)) {
        stars.add(Star(date, ++run));
      }
    }
    return NightSky._(List.unmodifiable(stars));
  }
}
