import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class FoodsPage extends StatefulWidget {
  const FoodsPage({super.key});

  @override
  State<FoodsPage> createState() => _FoodsPageState();
}

/// @agent claude-opus-5-6
class _FoodsPageState extends State<FoodsPage> {
  String _query = '';
  FoodReport? _report;
  List<EatenFood> _foods = const [];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = context.intlLanguageTag;
    final report = context.watchFoodReport();
    if (!identical(report, _report)) {
      _report = report;
      _foods = eatenFoods(report.days);
    }
    final found = searchFoods(_foods, _query);

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.searchFoods),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: pagePadding.copyWith(bottom: 8),
                child: TextField(
                  key: const ValueKey('foodSearchField'),
                  decoration: InputDecoration(
                    labelText: t.searchFoods,
                    prefixIcon: const Icon(Symbols.search_rounded),
                    border: const OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.search,
                  onChanged: (text) => setState(() => _query = text.trim()),
                ),
              ),
              Expanded(
                child: found.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(contentInset),
                        child: Text(t.noFoodFound),
                      )
                    : M3ESegmentedList.builder(
                        padding: EdgeInsets.zero,
                        listPadding: pagePadding.copyWith(bottom: 24),
                        color: colorScheme.surface,
                        itemCount: found.length,
                        itemBuilder: (context, index) {
                          final food = found[index];
                          return TappableListTile(
                            title: food.name,
                            subtitle: [
                              if (food.producer case final producer?) producer,
                              t.timesEaten(count: food.meals.length),
                            ].join(' · '),
                            trailing: food.energyKcal == null
                                ? null
                                : Text(formatKcal(food.energyKcal!, locale)),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => FoodPage(food)),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class FoodPage extends StatelessWidget {
  final EatenFood food;

  const FoodPage(this.food, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = context.intlLanguageTag;
    final dateFormat = DateFormat.yMMMEd(locale);
    final meals = food.meals.reversed.toList();
    final known = meals.length - sumOf(meals, 'energy_kcal').without;

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(food.name),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    borderPadding + contentInset, 0, borderPadding, 12),
                child: Text(
                  [
                    if (food.producer case final producer?) producer,
                    t.timesEaten(count: meals.length),
                    if (food.energyKcal case final kcal?)
                      t.averageEachTime(kcal: formatKcal(kcal / known, locale)),
                  ].join('\n'),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Expanded(
                child: M3ESegmentedList.builder(
                  padding: EdgeInsets.zero,
                  listPadding: pagePadding.copyWith(bottom: 24),
                  color: colorScheme.surface,
                  itemCount: meals.length,
                  itemBuilder: (context, index) {
                    final meal = meals[index];
                    return TappableListTile(
                      title: meal.date.format(dateFormat),
                      subtitle: [
                        Daytime.parse(meal.daytime).localizedName,
                        if (meal.localizedAmount(locale) case final amount?)
                          amount,
                      ].join(' · '),
                      trailing: meal.energyKcal == null
                          ? null
                          : Text(formatKcal(meal.energyKcal!, locale)),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => DayPage(meal.date)),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
