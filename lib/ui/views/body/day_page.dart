import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/helpers/medication_intake_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/day_values.dart';
import 'package:mona/ui/views/body/food_day_card.dart';
import 'package:mona/ui/views/body/new_day_values_page.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/scale_values.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class DayPage extends StatefulWidget {
  final Date date;

  const DayPage(this.date, {super.key});

  @override
  State<DayPage> createState() => _DayPageState();
}

/// @agent claude-opus-5-6
class _DayPageState extends State<DayPage> {
  late Date _date = widget.date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = context.intlLanguageTag;
    final timeFormat = MediaQuery.of(context).alwaysUse24HourFormat
        ? DateFormat.Hm(locale)
        : DateFormat.jm(locale);
    final days = context.watchDiaryDays();
    final day = days.firstWhereOrNull((day) => day.date == _date);
    final later = days.lastWhereOrNull((day) => day.date.isAfter(_date));
    final earlier = days.firstWhereOrNull((day) => day.date.isBefore(_date));
    final food = day?.food;
    final body = day?.body;

    IconButton step(String key, String tooltip, IconData icon, Date? date) =>
        IconButton(
          key: ValueKey(key),
          tooltip: tooltip,
          icon: Icon(icon),
          onPressed: date == null ? null : () => setState(() => _date = date),
        );

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.dayTitle),
          backgroundColor: colorScheme.surfaceContainer,
          actions: [
            IconButton(
              key: const ValueKey('editDayValues'),
              tooltip: t.dayValuesOfDay,
              icon: const Icon(Symbols.edit_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => NewDayValuesPage(date: _date),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            key: ValueKey(_date.value),
            padding: pagePadding.copyWith(bottom: 24),
            children: [
              Row(
                children: [
                  step('earlierDay', t.earlierDay, Symbols.chevron_left_rounded,
                      earlier?.date),
                  Expanded(
                    child: Text(
                      _date.format(DateFormat.yMMMMEEEEd(locale)),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  step('laterDay', t.laterDay, Symbols.chevron_right_rounded,
                      later?.date),
                ],
              ),
              if (day == null)
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(t.dayEmpty, textAlign: TextAlign.center),
                ),
              if (food != null) ...[
                if (food.totals.keys.any((kind) => !kind.isVital))
                  FoodDayCard(title: t.bodyFood, day: food),
                for (final daytime in Daytime.values)
                  if ([
                    for (final meal in food.meals)
                      if (Daytime.parse(meal.daytime) == daytime) meal,
                  ]
                      case final meals when meals.isNotEmpty)
                    _MealCard(daytime: daytime, meals: meals),
                _FurtherNutrients(food.meals),
                if (macroSharesOf(
                      carbsG: food[MeasurementKind.carbs],
                      proteinG: food[MeasurementKind.protein],
                      fatG: food[MeasurementKind.fat],
                    ) !=
                    null)
                  const FactsCard(factIds: ['energy_of_macros']),
              ],
              if (food != null) _Vitals(food),
              if (body != null) _BodyValues(body),
              if (day != null && day.doses.isNotEmpty) ...[
                _Heading(t.doses),
                M3ESegmentedColumn(
                  padding: EdgeInsets.zero,
                  color: colorScheme.surface,
                  children: [
                    for (final intake in day.doses)
                      TappableListTile(
                        leading: const Icon(Symbols.medication_rounded),
                        title: intake.localizedSummary,
                        subtitle: timeFormat.format(intake.takenLocalDateTime!),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(contentInset, 16, contentInset, 6),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}

/// @agent claude-opus-5-6
class _MealCard extends StatelessWidget {
  final Daytime daytime;
  final List<Meal> meals;

  const _MealCard({required this.daytime, required this.meals});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.intlLanguageTag;
    final (:value, :without) = sumOf(meals, 'energy_kcal');
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: theme.colorScheme.surface,
      children: [
        Padding(
          padding: const EdgeInsets.all(contentInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ValueRow(
                daytime.localizedName,
                value == null ? '' : formatKcal(value, locale),
                style: theme.textTheme.titleMedium,
              ),
              if (value != null && without > 0)
                Text(t.foodWithoutValue(count: without),
                    style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        for (final meal in meals)
          ValueTile(
            title: meal.name ?? t.unnamedFood,
            subtitle: [
              if (meal.localizedAmount(locale) case final amount?) amount,
              if (meal.producer case final producer?) producer,
            ].join(' · '),
            value: meal.energyKcal == null
                ? null
                : formatKcal(meal.energyKcal!, locale),
          ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _FurtherNutrients extends StatelessWidget {
  final List<Meal> meals;

  const _FurtherNutrients(this.meals);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.intlLanguageTag;
    final rows = [
      for (final MapEntry(key: nutrient, value: name)
          in furtherNutrients.entries)
        if (sumOf(meals, nutrient) case (:final value?, :final without))
          ValueTile(
            title: name,
            subtitle: without == 0 ? null : t.foodWithoutValue(count: without),
            value: '${formatDecimal(value, locale)} g',
          ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: theme.colorScheme.surface,
      children: rows,
    );
  }
}

/// @agent claude-opus-5-6
class _Vitals extends StatelessWidget {
  final FoodDay day;

  const _Vitals(this.day);

  @override
  Widget build(BuildContext context) {
    final locale = context.intlLanguageTag;
    final kinds = [
      for (final kind in MeasurementKind.values)
        if (kind.isVital && day[kind] != null) kind,
    ];
    if (kinds.isEmpty) return const SizedBox.shrink();
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: Theme.of(context).colorScheme.surface,
      children: [
        for (final kind in kinds)
          ValueTile(
            icon: iconOf(kind),
            title: kind.localizedName,
            value: kind.formatTotal(day[kind]!, locale),
          ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _BodyValues extends StatelessWidget {
  final BodyDay day;

  const _BodyValues(this.day);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.intlLanguageTag;
    final (weightUnit, lengthUnit) =
        context.select((PreferencesService p) => (p.weightUnit, p.lengthUnit));
    Widget row(IconData icon, String name, String value) => ValueTile(
          icon: icon,
          title: name,
          value: value,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (day.weightKg case final kg?)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: theme.colorScheme.surface,
            children: [
              row(Symbols.monitor_weight_rounded, t.bodyWeight,
                  weightUnit.format(kg, locale)),
              if (day.trendWeightKg case final trend?)
                row(Symbols.show_chart_rounded, t.bodyTrendWeight,
                    weightUnit.format(trend, locale)),
            ],
          ),
        if (day.hasScaleValues)
          ScaleValues(days: [day], unit: weightUnit, locale: locale),
        if (day.hasTapeValues)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: theme.colorScheme.surface,
            children: [
              for (final MapEntry(key: kind, value: cm) in day.tapeCm.entries)
                row(Symbols.straighten_rounded, kind.localizedName,
                    lengthUnit.format(cm, locale)),
            ],
          ),
      ],
    );
  }
}
