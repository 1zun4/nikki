// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/compound_curves.dart';
import 'package:mona/data/model/hormone.dart';
import 'package:mona/data/model/level_entry.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/units_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/estradiol_unit_precision.dart';
import 'package:mona/ui/views/levels/blood_test_chart_page/blood_tests_chart_page.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/compound_curve_page/compound_curves_card.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/views/levels/graph_calculator.dart';
import 'package:mona/ui/views/levels/lab_values/lab_markers_card.dart';
import 'package:mona/ui/views/levels/level_calibration.dart';
import 'package:mona/ui/views/levels/level_entry_spots.dart';
import 'package:mona/ui/views/levels/levels_page/baby_bar_chart_graph.dart';
import 'package:mona/ui/views/levels/levels_page/baby_main_chart_graph.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_page.dart';
import 'package:mona/ui/views/levels/overview_page/overview_card.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/minute_ticker.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class LevelsPage extends StatelessWidget {
  const LevelsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Consumer3<MedicationIntakeProvider, BloodTestProvider,
        PreferencesService>(
      builder: (context, medicationIntakeProvider, bloodTestProvider,
          preferences, child) {
        final estradiolLevel =
            bloodTestProvider.latestEstradiolLevel(preferences.estradiolUnit);
        final testosteroneLevel = bloodTestProvider
            .latestTestosteroneLevel(preferences.testosteroneUnit);
        final levelRows = [
          if (estradiolLevel != null)
            (
              hormone: Hormone.estradiol,
              label: t.estradiol,
              value: estradiolLevel.displayValue,
              unit: estradiolLevel.unit.localizedName,
              entries: bloodTestProvider.levelEntries(Hormone.estradiol,
                  preferences.estradiolUnit, preferences.testosteroneUnit),
            ),
          if (testosteroneLevel != null)
            (
              hormone: Hormone.testosterone,
              label: t.testosterone,
              value: testosteroneLevel.displayValue,
              unit: testosteroneLevel.unit.localizedName,
              entries: bloodTestProvider.levelEntries(Hormone.testosterone,
                  preferences.estradiolUnit, preferences.testosteroneUnit),
            ),
        ];

        final hasLevels =
            medicationIntakeProvider.plottableIntakes.isNotEmpty ||
                levelRows.isNotEmpty ||
                bloodTestProvider.labEntriesSortedDesc.isNotEmpty ||
                medicationIntakeProvider.intakes.any(hasCompoundCurve);
        final measurements = context.watchOrNull<MeasurementProvider>();
        final hasOverview = hasLevels ||
            medicationIntakeProvider.takenIntakesSortedDesc.isNotEmpty ||
            (measurements?.measurements.isNotEmpty ?? false) ||
            (measurements?.dayTotals.isNotEmpty ?? false) ||
            (context.watchOrNull<MealProvider>()?.meals.isNotEmpty ?? false) ||
            (context.watchOrNull<SymptomProvider>()?.symptoms.isNotEmpty ??
                false);

        return MainPageWrapper(
          isLoading:
              medicationIntakeProvider.isLoading || bloodTestProvider.isLoading,
          isEmpty: !hasOverview,
          emptyMessage: t.empty_levels,
          child: SingleChildScrollView(
            padding: pagePadding.copyWith(bottom: 88),
            child: Column(
              children: [
                if (medicationIntakeProvider.plottableIntakes.isNotEmpty) ...[
                  M3ESegmentedColumn(
                    padding: const EdgeInsets.only(top: 16),
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    color: colorScheme.surface,
                    onTap: (_) => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => ChartPage(),
                      ),
                    ),
                    children: const [
                      _GraphTile(),
                    ],
                  ),
                  const CurveLabel(),
                ],
                const OverviewCard(),
                if (!hasLevels)
                  Padding(
                    padding: const EdgeInsets.all(contentInset),
                    child: Text(t.empty_levels, textAlign: TextAlign.center),
                  ),
                const CompoundCurvesCard(),
                if (levelRows.isNotEmpty)
                  M3ESegmentedColumn(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    color: colorScheme.surface,
                    onTap: (index) => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => BloodTestsChartPage(
                          hormone: levelRows[index].hormone,
                        ),
                      ),
                    ),
                    children: [
                      for (final row in levelRows)
                        _LevelTile(
                          label: row.label,
                          value: row.value,
                          unit: row.unit,
                          entries: row.entries,
                        ),
                    ],
                  ),
                const LabMarkersCard(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GraphTile extends StatefulWidget {
  const _GraphTile();

  @override
  State<_GraphTile> createState() => _GraphTileState();
}

class _GraphTileState extends State<_GraphTile> with MinuteTicker {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final intakeProvider = context.watch<MedicationIntakeProvider>();
    final bloodTestProvider = context.watch<BloodTestProvider>();
    final preferencesProvider = context.watch<PreferencesService>();
    final unit = preferencesProvider.estradiolUnit;
    final doCalibration = preferencesProvider.calibrationEnabled;
    final intakes = intakeProvider.intakes;
    final bloodTests = bloodTestProvider.estradiolTestsSortedDesc;
    final now = clock.now();
    final factor = calculateFactor(bloodTests, intakes, doCalibration);
    final lastWeekSpots = GraphCalculator().generateLevelsSpots(intakes, unit,
        factor: factor,
        tMin: now.subtract(const Duration(days: 9)),
        tMax: now.add(const Duration(days: 5)));
    final nowLevel = GraphCalculator()
        .totalConcentrationAtTime(now, intakes, unit, factor: factor);
    final showPreview = lastWeekSpots.isMeaningfulIn(unit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Symbols.trending_up_rounded, color: colorScheme.onSurface),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.estradiolLevelsTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Icon(Symbols.chevron_right_rounded, color: colorScheme.onSurface),
            ],
          ),
        ),
        if (showPreview) ...[
          const SizedBox(height: 16),
          FractionallySizedBox(
            widthFactor: 0.75,
            alignment: Alignment.centerLeft,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text.rich(
                TextSpan(
                  text: nowLevel.toStringAsFixed(unit.decimalsToDisplay),
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(color: colorScheme.tertiary),
                  children: [
                    TextSpan(
                      text: ' ${unit.localizedName}',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: colorScheme.tertiary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 160,
            child: BabyMainChartGraph(
                spots: lastWeekSpots, nowX: chartX(now), nowY: nowLevel),
          ),
        ] else
          const SizedBox(height: 16),
      ],
    );
  }
}

class _LevelTile extends StatelessWidget {
  _LevelTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.entries,
  }) : assert(entries.isNotEmpty, 'entries must not be empty');

  final String label;
  final String value;
  final String unit;
  final List<LevelEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Symbols.water_drop_rounded, color: colorScheme.onSurface),
            const SizedBox(width: 8),
            Expanded(
              child: FittingText(label, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(width: 8),
            Text(
                entries.first.localDate
                    .format(DateFormat.MMMd(context.intlLanguageTag)),
                style: theme.textTheme.bodyMedium),
            const SizedBox(width: 8),
            Icon(Symbols.chevron_right_rounded, color: colorScheme.onSurface),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 16,
          runSpacing: 8,
          children: [
            Text.rich(
              TextSpan(
                text: value,
                style: theme.textTheme.headlineSmall,
                children: [
                  TextSpan(
                    text: ' $unit',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 96,
              height: 48,
              child: BabyBarChartGraph(spots: entries.lastFiveSpots()),
            ),
          ],
        ),
      ],
    );
  }
}
