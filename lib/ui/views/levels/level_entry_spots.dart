// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:mona/data/model/level_entry.dart';
import 'package:mona/data/model/units.dart';

extension SpotPeak on List<FlSpot> {
  double get peakY => isEmpty ? 0 : map((spot) => spot.y).reduce(math.max);

  /// @agent claude-opus-5-6
  // value meaningless under 10 pg/mL
  bool isMeaningfulIn(EstradiolUnit unit) =>
      peakY >=
      EstradiolUnit.pg_mL.convert(Decimal.fromInt(10), unit).toDouble();
}

extension LevelEntrySpots on List<LevelEntry> {
  List<FlSpot> toSpots() {
    if (isEmpty) return const [];
    final base = first.localDate;
    return map((entry) => FlSpot(
          entry.localDate.differenceInDays(base).toDouble(),
          entry.value.value.toDouble(),
        )).toList();
  }

  List<FlSpot> lastFiveSpots() => take(5).toList().reversed.toList().toSpots();
}
