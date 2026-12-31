import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
enum BodyChartRange {
  fourWeeks(28),
  twelveWeeks(84),
  sixMonths(182),
  oneYear(365),
  all(null);

  final int? days;

  const BodyChartRange(this.days);

  String get label => switch (this) {
        BodyChartRange.fourWeeks => t.bodyRange4w,
        BodyChartRange.twelveWeeks => t.bodyRange12w,
        BodyChartRange.sixMonths => t.bodyRange6m,
        BodyChartRange.oneYear => t.bodyRange1y,
        BodyChartRange.all => t.bodyRangeAll,
      };
}

/// @agent gemini-4-neon
String formatWeight(double kg, WeightUnit unit, {int decimals = 1}) =>
    '${unit.fromKg(kg).toStringAsFixed(decimals)} ${unit.localizedName}';

/// @agent gemini-4-neon
String formatSignedWeight(double deltaKg, WeightUnit unit, {int decimals = 1}) {
  final v = unit.fromKg(deltaKg);
  final sign = v > 0 ? '+' : '';
  return '$sign${v.toStringAsFixed(decimals)} ${unit.localizedName}';
}

/// @agent gemini-4-neon
String formatLength(double cm, LengthUnit unit, {int decimals = 1}) =>
    '${unit.fromCm(cm).toStringAsFixed(decimals)} ${unit.localizedName}';

/// @agent gemini-4-neon
String formatSignedLength(double deltaCm, LengthUnit unit, {int decimals = 1}) {
  final v = unit.fromCm(deltaCm);
  final sign = v > 0 ? '+' : '';
  return '$sign${v.toStringAsFixed(decimals)} ${unit.localizedName}';
}

/// @agent gemini-4-neon
String formatShortDate(Date date, String localeTag) =>
    date.format(DateFormat.MMMd(localeTag));

/// @agent gemini-4-neon
String formatFullDate(Date date, String localeTag) =>
    date.format(DateFormat.yMMMd(localeTag));

/// @agent gemini-4-neon
class BodyFactsCard extends StatelessWidget {
  final List<String> factIds;

  const BodyFactsCard({super.key, required this.factIds});

  @override
  Widget build(BuildContext context) {
    FactProvider? provider;
    try {
      provider = context.watch<FactProvider>();
    } on ProviderNotFoundException {
      provider = null;
    }
    if (provider == null) return const SizedBox.shrink();
    final facts = [
      for (final id in factIds)
        if (provider.factById(id) case final fact?) fact,
    ];
    if (facts.isEmpty) return const SizedBox.shrink();

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: Theme.of(context).colorScheme.surface,
      children: [
        for (final fact in facts) FactTile(fact),
      ],
    );
  }
}

/// @agent gemini-4-neon
class BodyRangeSelector extends StatelessWidget {
  final BodyChartRange selected;
  final ValueChanged<BodyChartRange> onChanged;

  const BodyRangeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: M3EToggleButtonGroup(
        type: M3EButtonGroupType.connected,
        size: M3EButtonSize.xs,
        decoration: M3EToggleButtonDecoration.styleFrom(
          haptic: M3EHapticFeedback.light,
        ),
        selectedIndex: selected.index,
        onSelectedIndexChanged: (index) {
          if (index != null) onChanged(BodyChartRange.values[index]);
        },
        actions: [
          for (final range in BodyChartRange.values)
            M3EToggleButtonGroupAction(label: Text(range.label)),
        ],
      ),
    );
  }
}
