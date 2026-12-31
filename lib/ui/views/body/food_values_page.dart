import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/day_values.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';

/// @agent claude-opus-5-6
class FoodValuesPage extends StatefulWidget {
  const FoodValuesPage({super.key});

  @override
  State<FoodValuesPage> createState() => _FoodValuesPageState();
}

/// @agent claude-opus-5-6
class _FoodValuesPageState extends State<FoodValuesPage> {
  String _selected = MeasurementKind.energy.dbName;
  BodyChartRange _range = BodyChartRange.twelveWeeks;

  double? _valueOf(FoodDay day) {
    if (MeasurementKind.fromDbName(_selected) case final kind?) {
      return day[kind];
    }
    if (day.meals.isEmpty) return null;
    final (:value, :without) = sumOf(day.meals, _selected);
    return without == 0 ? value : null;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = context.intlLanguageTag;
    final report = context.watchFoodReport();
    final kinds = [
      ...MeasurementKind.values.where((kind) =>
          !kind.isBody &&
          !BodyValuesSection.charts.any((kinds) => kinds.contains(kind))),
    ];
    final names = {
      for (final kind in kinds) kind.dbName: kind.localizedName,
      ...furtherNutrients,
    };
    final kind = MeasurementKind.fromDbName(_selected);
    final points = filterByBodyRange(
      [
        for (final day in report.days)
          if (day.date.isBefore(report.today))
            if (_valueOf(day) case final value?) (day.date, value),
      ],
      _range,
      (point) => point.$1,
    );

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.foodValues),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: ListView(
            padding: pagePadding.copyWith(top: 8, bottom: 24),
            children: [
              FormDropdownField<String>(
                key: const ValueKey('foodValueDropdown'),
                label: t.foodValue,
                value: _selected,
                items: [
                  for (final MapEntry(key: id, value: name) in names.entries)
                    DropdownMenuItem(
                      value: id,
                      child: Text(name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) {
                  if (id != null) setState(() => _selected = id);
                },
              ),
              const SizedBox(height: 8),
              BodyRangeSelector(
                selected: _range,
                onChanged: (range) => setState(() => _range = range),
              ),
              TitledCard(
                title: names[_selected]!,
                subtitle: kind == null ? t.onlyCompleteDays : null,
                children: [
                  if (points.isEmpty)
                    Text(t.noValues)
                  else
                    DatedChart(
                      origin: points.first.$1,
                      locale: locale,
                      series: [
                        BodyChartSeries(
                          label: names[_selected]!,
                          color: colorScheme.primary,
                          unit: kind?.dayTotalUnit ?? 'g',
                          decimals: kind == null ? 1 : 0,
                          spots: [
                            for (final (date, value) in points)
                              FlSpot(
                                date
                                    .differenceInDays(points.first.$1)
                                    .toDouble(),
                                value,
                              ),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
