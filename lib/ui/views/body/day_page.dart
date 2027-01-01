import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/hormone.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/helpers/units_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/symptom_impact_icon.dart';
import 'package:mona/ui/views/body/composition_page.dart';
import 'package:mona/ui/views/body/day_values.dart';
import 'package:mona/ui/views/body/food_day_card.dart';
import 'package:mona/ui/views/body/food_values_page.dart';
import 'package:mona/ui/views/body/measurements_page.dart';
import 'package:mona/ui/views/body/new_day_values_page.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/scale_values.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/views/body/weight_chart_page.dart';
import 'package:mona/ui/views/levels/blood_test_chart_page/blood_tests_chart_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/edit_blood_test_page.dart';
import 'package:mona/ui/views/levels/graph_calculator.dart';
import 'package:mona/ui/views/levels/lab_values/lab_marker_page.dart';
import 'package:mona/ui/views/levels/level_calibration.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_page.dart';
import 'package:mona/ui/views/symptoms/symptom_page.dart';
import 'package:mona/ui/widgets/dose_tile.dart';
import 'package:mona/ui/widgets/estradiol_tile.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/symptom_note_tile.dart';
import 'package:mona/ui/widgets/taken_tile.dart';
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

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  List<Widget> _dosesOn(BuildContext context, List<MedicationIntake> taken) {
    context.watchOrNull<ScheduleStateProvider>();
    final records = [
      for (final schedule
          in context.watchOrNull<MedicationScheduleProvider>()?.schedules ??
              const <MedicationSchedule>[])
        ...context.historyOf(schedule).between(_date, _date),
    ].sortedBy((dose) => dose.dateTime);
    final shown = {for (final dose in records) dose.intake?.id};
    return [
      for (final dose in records) DoseTile(dose),
      for (final intake in taken)
        if (!shown.contains(intake.id)) TakenTile(intake),
    ];
  }

  List<Widget> _symptomNotes(BuildContext context) => [
        for (final schedule
            in context.readOrNull<MedicationScheduleProvider>()?.schedules ??
                const <MedicationSchedule>[])
          if (context.regimenOf(schedule) case final regimen)
            for (final change in regimen.symptomNotes)
              if (change.date == _date) SymptomNoteTile(regimen, change),
      ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = context.intlLanguageTag;
    final days = context.watchDiaryDays();
    final day = days.firstWhereOrNull((day) => day.date == _date);
    final symptoms =
        context.watchOrNull<SymptomProvider>()?.symptoms ?? const [];
    final bloodTests =
        context.watchOrNull<BloodTestProvider>()?.bloodTestsSortedDesc ??
            const [];
    final dates = {
      for (final day in days) day.date,
      for (final symptom in symptoms) ...symptom.days,
      for (final test in bloodTests) test.localDate,
    };
    final later =
        minBy(dates.where((date) => date.isAfter(_date)), (date) => date.value);
    final earlier = maxBy(
        dates.where((date) => date.isBefore(_date)), (date) => date.value);
    final food = day?.food;
    final body = day?.body;
    final doses = _dosesOn(context, day?.doses ?? const []);
    final felt = [
      for (final symptom in symptoms)
        if (symptom.days.contains(_date)) symptom,
    ];
    final notes = _symptomNotes(context);
    final tested = [
      for (final test in bloodTests.reversed)
        if (test.localDate == _date) test,
    ];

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
            if (context.read<PreferencesService>().person == yourself)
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
                      earlier),
                  Expanded(
                    child: Text(
                      _date.format(DateFormat.yMMMMEEEEd(locale)),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  step('laterDay', t.laterDay, Symbols.chevron_right_rounded,
                      later),
                ],
              ),
              if (food == null &&
                  body == null &&
                  doses.isEmpty &&
                  felt.isEmpty &&
                  notes.isEmpty &&
                  tested.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(t.dayEmpty, textAlign: TextAlign.center),
                ),
              if (doses.isNotEmpty) ...[
                _Heading(t.doses),
                _Card(doses),
              ],
              if (felt.isNotEmpty || notes.isNotEmpty) ...[
                _Heading(t.symptoms),
                _Card([
                  for (final symptom in felt) _SymptomTile(symptom),
                  ...notes,
                ]),
              ],
              for (final test in tested) ...[
                _Heading(t.bloodTest),
                _BloodTest(test),
              ],
              _EstradiolOfDay(_date),
              if (food != null) ...[
                if (food.meals.isNotEmpty ||
                    food.totals.keys.any((kind) => !kind.isVital))
                  FoodDayCard(
                    title: t.bodyFood,
                    day: food,
                    onTap: () => _open(const FoodValuesPage()),
                  ),
                for (final daytime in Daytime.values)
                  if ([
                    for (final meal in food.meals)
                      if (Daytime.parse(meal.daytime) == daytime) meal,
                  ]
                      case final meals when meals.isNotEmpty)
                    _MealCard(daytime: daytime, meals: meals),
                _FurtherNutrients(food.meals),
                if (sharesOfTotals((kind) => food[kind]) != null)
                  const FactsCard(factIds: ['energy_of_macros']),
              ],
              if (food != null) _Vitals(food),
              if (body != null) _BodyValues(body),
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _Card extends StatelessWidget {
  final List<Widget> children;

  const _Card(this.children);

  @override
  Widget build(BuildContext context) => M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        color: Theme.of(context).colorScheme.surface,
        children: children,
      );
}

/// @agent claude-opus-5-6
class _SymptomTile extends StatelessWidget {
  final Symptom symptom;

  const _SymptomTile(this.symptom);

  @override
  Widget build(BuildContext context) => TappableListTile(
        key: ValueKey('symptomOfDay_${symptom.id}'),
        leading: Icon(symptom.impact.icon),
        title: symptom.localizedName,
        subtitle: symptom.localizedSummary(context.intlLanguageTag),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => SymptomPage(symptom.id)),
        ),
      );
}

/// @agent claude-opus-5-6
class _BloodTest extends StatelessWidget {
  final BloodTest test;

  const _BloodTest(this.test);

  @override
  Widget build(BuildContext context) {
    void open(Widget page, {bool isForm = false}) =>
        Navigator.of(context).push(MaterialPageRoute<void>(
            fullscreenDialog: isForm, builder: (_) => page));
    return _Card([
      TappableListTile(
        key: ValueKey('bloodTestOfDay_${test.id}'),
        leading: const Icon(Symbols.labs_rounded),
        title: TimeOfDay.fromDateTime(test.localDateTime).format(context),
        subtitle: test.notes,
        onTap: () => open(EditBloodTestPage(bloodtest: test), isForm: true),
      ),
      for (final (hormone, name, level) in [
        (Hormone.estradiol, t.estradiol, test.estradiolLevels),
        (Hormone.testosterone, t.testosterone, test.testosteroneLevels),
      ])
        if (level != null)
          ValueTile(
            key: ValueKey('levelOfDay_${hormone.name}'),
            title: name,
            value:
                '${level.displayValue} ${(level.unit as Unit).localizedName}',
            onTap: () => open(BloodTestsChartPage(hormone: hormone)),
          ),
      for (final result in context.read<BloodTestProvider>().labResultsOf(test))
        ValueTile(
          key: ValueKey('labOfDay_${result.markerKey}'),
          title: result.localizedMarker,
          value: result.localizedValue,
          onTap: () => open(LabMarkerPage(result.markerKey)),
        ),
    ]);
  }
}

/// @agent claude-opus-5-6
class _EstradiolOfDay extends StatelessWidget {
  final Date date;

  const _EstradiolOfDay(this.date);

  @override
  Widget build(BuildContext context) {
    final bloodTests = context.watchOrNull<BloodTestProvider>();
    if (bloodTests == null) return const SizedBox.shrink();
    final preferences = context.watch<PreferencesService>();
    final intakes = context.watch<MedicationIntakeProvider>().intakes;
    final range = GraphCalculator().rangeOn(
      date,
      intakes,
      preferences.estradiolUnit,
      factor: calculateFactor(
        bloodTests.estradiolTestsSortedDesc,
        intakes,
        preferences.calibrationEnabled,
      ),
    );
    return range == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: _Card([
              EstradiolTile(
                range,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ChartPage()),
                ),
              ),
            ]),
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
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => NewDayValuesPage(date: day.date),
            )),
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
    void open(Widget page) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    Widget row(IconData icon, String name, String value, Widget page) =>
        ValueTile(
          icon: icon,
          title: name,
          value: value,
          onTap: () => open(page),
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
                  weightUnit.format(kg, locale), const WeightChartPage()),
              if (day.trendWeightKg case final trend?)
                row(Symbols.show_chart_rounded, t.bodyTrendWeight,
                    weightUnit.format(trend, locale), const WeightChartPage()),
            ],
          ),
        if (day.hasScaleValues)
          ScaleValues(
            days: [day],
            unit: weightUnit,
            locale: locale,
            onTap: () => open(const CompositionPage()),
          ),
        if (day.hasTapeValues)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: theme.colorScheme.surface,
            children: [
              for (final MapEntry(key: kind, value: cm) in day.tapeCm.entries)
                row(Symbols.straighten_rounded, kind.localizedName,
                    lengthUnit.format(cm, locale), const MeasurementsPage()),
            ],
          ),
      ],
    );
  }
}
