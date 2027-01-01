// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileCopyrightText: 2026 Alice Lorido "yakissa" <alice@lori.do>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class ChartRangeSelector extends StatelessWidget {
  final int? index;
  final ValueChanged<int> onIndexChanged;
  final List<String>? labels;

  const ChartRangeSelector({
    super.key,
    required this.index,
    required this.onIndexChanged,
    this.labels,
  });

  @override
  Widget build(BuildContext context) {
    final items = labels ?? [for (final d in LevelDuration.values) d.label];
    return M3EToggleButtonGroup(
      type: M3EButtonGroupType.connected,
      size: M3EButtonSize.xs,
      decoration: M3EToggleButtonDecoration.styleFrom(
        haptic: M3EHapticFeedback.light,
      ),
      selectedIndex: index,
      onSelectedIndexChanged: (newIndex) {
        if (newIndex == null) return;
        onIndexChanged(newIndex);
      },
      actions: [
        for (final label in items)
          M3EToggleButtonGroupAction(
            label: Text(label),
          ),
      ],
    );
  }
}

enum LevelDuration {
  week(Duration(days: 7)),
  twoWeeks(Duration(days: 14)),
  month(Duration(days: 30)),
  threeMonths(Duration(days: 90)),
  sixMonths(Duration(days: 180)),
  year(Duration(days: 365));

  const LevelDuration(this.days);

  final Duration days;
}

/// @agent claude-opus-5-6
extension DurationLabel on LevelDuration {
  String get label => switch (this) {
        LevelDuration.week => t.week,
        LevelDuration.twoWeeks => t.twoWeeks,
        LevelDuration.month => t.month,
        LevelDuration.threeMonths => t.threeMonths,
        LevelDuration.sixMonths => t.sixMonths,
        LevelDuration.year => t.year,
      };
}
