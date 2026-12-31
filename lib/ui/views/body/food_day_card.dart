import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/macro_bar.dart';
import 'package:mona/ui/views/body/titled_card.dart';

/// @agent claude-opus-5-6
class FoodDayCard extends StatelessWidget {
  final String title;
  final FoodDay day;
  final VoidCallback? onTap;

  const FoodDayCard({
    super.key,
    required this.title,
    required this.day,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.intlLanguageTag;
    final eaten = day.energyKcal == null
        ? sumOf(day.meals, 'energy_kcal')
        : (value: day.energyKcal, without: 0);
    return TitledCard(
      title: title,
      onTap: onTap,
      children: [
        if (eaten.value case final kcal?)
          Text(
            formatKcal(kcal, locale),
            style: theme.textTheme.headlineMedium
                ?.copyWith(color: theme.colorScheme.tertiary),
          ),
        if (eaten.value != null && eaten.without > 0)
          Text(t.foodWithoutValue(count: eaten.without)),
        if (day.goalKcal case final goal?)
          Text(t.goalOfDay(value: formatKcal(goal, locale))),
        const SizedBox(height: 8),
        MacroBar((kind) => day[kind]),
        const SizedBox(height: 4),
        for (final (icon, kind) in const [
          (Symbols.water_drop_rounded, MeasurementKind.water),
          (Symbols.steps_rounded, MeasurementKind.steps),
          (Symbols.directions_run_rounded, MeasurementKind.activeEnergy),
        ])
          if (day[kind] case final value?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ValueRow(
                  kind.localizedName, kind.formatTotal(value, locale),
                  icon: icon),
            ),
      ],
    );
  }
}
