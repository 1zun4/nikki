import 'dart:convert';

import 'package:flutter/foundation.dart';

/// @agent claude-opus-5-6
@immutable
class StockLimits {
  final int? vialPercent;
  final int? bottleMilliliters;
  final int? pieces;
  final int? daysBefore;

  const StockLimits({
    this.vialPercent = 20,
    this.bottleMilliliters = 5,
    this.pieces = 10,
    this.daysBefore = 7,
  });

  factory StockLimits.parse(String? raw) {
    if (raw == null) return const StockLimits();
    final map = jsonDecode(raw) as Map<String, Object?>;
    const usual = StockLimits();
    int? limit(String key, int? usual) =>
        map.containsKey(key) ? map[key] as int? : usual;
    return StockLimits(
      vialPercent: limit('vialPercent', usual.vialPercent),
      bottleMilliliters: limit('bottleMilliliters', usual.bottleMilliliters),
      pieces: limit('pieces', usual.pieces),
      daysBefore: limit('daysBefore', usual.daysBefore),
    );
  }

  StockLimits copyWith({
    int? Function()? vialPercent,
    int? Function()? bottleMilliliters,
    int? Function()? pieces,
    int? Function()? daysBefore,
  }) =>
      StockLimits(
        vialPercent: vialPercent == null ? this.vialPercent : vialPercent(),
        bottleMilliliters: bottleMilliliters == null
            ? this.bottleMilliliters
            : bottleMilliliters(),
        pieces: pieces == null ? this.pieces : pieces(),
        daysBefore: daysBefore == null ? this.daysBefore : daysBefore(),
      );

  @override
  String toString() => jsonEncode({
        'vialPercent': vialPercent,
        'bottleMilliliters': bottleMilliliters,
        'pieces': pieces,
        'daysBefore': daysBefore,
      });

  @override
  bool operator ==(Object other) => other is StockLimits && '$other' == '$this';

  @override
  int get hashCode => '$this'.hashCode;
}
