import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';

/// @agent claude-opus-5-6
void main() {
  test('every color is seen on every theme', () {
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance(), b.computeLuminance());
      return (max(x, y) + 0.05) / (min(x, y) + 0.05);
    }

    for (final seed in [Colors.pink, Colors.green, Colors.blue, Colors.amber]) {
      for (final brightness in Brightness.values) {
        final scheme =
            ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
        for (final color in ScheduleColor.values) {
          for (final surface in [
            scheme.surface,
            scheme.surfaceContainer,
            scheme.surfaceContainerHighest,
          ]) {
            expect(contrast(color.on(brightness), surface), greaterThan(4.5),
                reason: '$color $brightness');
          }
        }
      }
    }
  });

  test('no two colors look the same', () {
    for (final brightness in Brightness.values) {
      expect({for (final it in ScheduleColor.values) it.on(brightness)},
          hasLength(ScheduleColor.values.length));
    }
  });
}
