import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/controllers/compound_curves.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/calculator/elimination.dart';
import 'package:mona/data/model/calculator/hormone_simulation.dart';
import 'package:mona/data/model/calculator/intake_params.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/hormone.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/track_line.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/helpers/units_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/composition_page.dart';
import 'package:mona/ui/views/body/day_values.dart';
import 'package:mona/ui/views/body/food_values_page.dart';
import 'package:mona/ui/views/body/measurements_page.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/weight_chart_page.dart';
import 'package:mona/ui/views/home/dose_calendar_page.dart';
import 'package:mona/ui/views/levels/blood_test_chart_page/blood_tests_chart_page.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/compound_curve_page/compound_curve_page.dart';
import 'package:mona/ui/views/levels/compound_curve_page/compound_curves_card.dart';
import 'package:mona/ui/views/levels/compound_curve_page/diary_curves.dart';
import 'package:mona/ui/views/levels/graph_calculator.dart';
import 'package:mona/ui/views/levels/lab_values/lab_marker_page.dart';
import 'package:mona/ui/views/levels/level_calibration.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_page.dart';
import 'package:mona/ui/views/levels/overview_page/track.dart';
import 'package:mona/ui/views/symptoms/symptoms_page.dart';
import 'package:mona/ui/widgets/estradiol_tile.dart';
import 'package:provider/provider.dart';

const _day = Duration(days: 1);
const _shownAhead = Duration(days: 7);
const _longestGapDays = 7.0;

/// @agent claude-opus-5-6
mixin DiaryTracks<T extends StatefulWidget> on State<T> {
  List<Track>? _tracks;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.watchOrNull<TodayProvider>();
    context.watch<MedicationIntakeProvider>();
    context.watch<MedicationScheduleProvider>();
    context.watchOrNull<ScheduleStateProvider>();
    context.watchOrNull<SupplyItemProvider>();
    context.watch<BloodTestProvider>();
    context.watch<MeasurementProvider>();
    context.watch<MealProvider>();
    context.watchOrNull<SymptomProvider>();
    context.watchOrNull<FactProvider>();
    _tracks = null;
  }

  bool get isLoading =>
      context.read<MedicationIntakeProvider>().isLoading ||
      context.read<MedicationScheduleProvider>().isLoading ||
      context.read<BloodTestProvider>().isLoading ||
      context.read<MeasurementProvider>().isLoading ||
      context.read<MealProvider>().isLoading ||
      (context.readOrNull<SymptomProvider>()?.isLoading ?? false) ||
      (context.readOrNull<SupplyItemProvider>()?.isLoading ?? false) ||
      (context.readOrNull<FactProvider>()?.isLoading ?? false) ||
      (context.readOrNull<ScheduleStateProvider>()?.isLoading ?? false);

  List<Track> watchTracks() {
    final (weightUnit, lengthUnit, estradiolUnit, testosteroneUnit) =
        context.select((PreferencesService p) => (
              p.weightUnit,
              p.lengthUnit,
              p.estradiolUnit,
              p.testosteroneUnit,
            ));
    final isCalibrated =
        context.select((PreferencesService p) => p.calibrationEnabled);
    context.select((PreferencesService p) => p.allCompounds);
    final body = context.watchBodyReport();
    final food = context.watchFoodReport();
    final languageTag = context.intlLanguageTag;
    return _tracks ??= [
      ...hormoneTracks(
        context.read<BloodTestProvider>(),
        context.read<MedicationIntakeProvider>().intakes,
        estradiolUnit: estradiolUnit,
        testosteroneUnit: testosteroneUnit,
        isCalibrated: isCalibrated,
        languageTag: languageTag,
      ),
      if (context.readOrNull<SupplyItemProvider>() case final supplies?)
        ...curveTracks(compoundCurves(
          intakes: context.read<MedicationIntakeProvider>().intakes,
          supplies: supplies,
          schedules: context.read<MedicationScheduleProvider>().schedules,
          regimenOf: context.regimens,
          compoundFor: context.read<PreferencesService>().compoundFor,
          facts: context.readOrNull<FactProvider>()?.allFacts ?? const [],
        )),
      ...doseTracks(
        context.read<MedicationScheduleProvider>().schedules,
        context.read<MedicationIntakeProvider>().takenIntakesSortedDesc,
        regimenOf: context.regimens,
      ),
      ...bodyTracks(body.days, weightUnit, lengthUnit, languageTag),
      ...foodTracks(food, languageTag),
      ...symptomTracks(
        context.readOrNull<SymptomProvider>()?.symptoms ?? const [],
      ),
      ...labTracks(context.read<BloodTestProvider>().labEntriesSortedDesc),
    ];
  }
}

/// @agent claude-opus-5-6
List<Track> shownTracks(List<Track> tracks, List<String>? rows) => rows == null
    ? suggestedTracks(tracks)
    : [
        for (final key in rows) ...tracks.where((track) => track.key == key),
      ];

/// @agent claude-opus-5-6
List<String> rowsWith(
  List<Track> shown, {
  required List<Track> tracks,
  List<String>? before,
}) {
  final known = {for (final track in tracks) track.key};
  final rows = [for (final track in shown) track.key];
  for (final (index, key) in (before ?? const <String>[]).indexed) {
    if (known.contains(key) || rows.contains(key)) continue;
    final neighbour = before!.take(index).lastWhereOrNull(rows.contains);
    rows.insert(neighbour == null ? 0 : rows.indexOf(neighbour) + 1, key);
  }
  return rows;
}

/// @agent claude-opus-5-6
List<Track> suggestedTracks(List<Track> tracks) {
  final since = Date.today().subtract(const Duration(days: 42));
  final compounds = [
    for (final track in tracks)
      if (track is MarkTrack && track.compound != null) track,
  ];
  final current = [
    for (final track in compounds)
      if (track.entriesSince(since) > 0) track,
  ];
  final shownCompounds = current.isEmpty ? compounds : current;
  final first = [
    ...tracks.where((it) => it.key == 'estradiol'),
    if (shownCompounds.length <= 4)
      ...shownCompounds
    else
      ...tracks.where((it) => it.key == 'doses'),
    ...tracks.where((it) => it.key == 'weight'),
  ];
  final others = [
    for (final track in tracks)
      if (track.group != TrackGroup.doses &&
          track.group != TrackGroup.curves &&
          !track.key.startsWith('symptom:') &&
          !first.contains(track))
        track,
  ];
  final recent = others.where((it) => it.entriesSince(since) > 0);
  final written = recent.isNotEmpty || first.isNotEmpty ? recent : others;
  int entriesOf(Track track) =>
      recent.isEmpty ? track.days.length : track.entriesSince(since);
  final mostWritten = [
    for (final group in groupBy(written, (it) => it.group).values)
      group.reduce((a, b) => entriesOf(b) > entriesOf(a) ? b : a),
  ].sortedByCompare(entriesOf, (a, b) => b.compareTo(a));
  return [
    ...first,
    ...mostWritten.take(3),
    if (first.isEmpty && others.isEmpty)
      ...tracks.where((it) => it.group == TrackGroup.curves),
  ];
}

/// @agent claude-opus-5-6
List<Track> hormoneTracks(
  BloodTestProvider bloodTests,
  List<MedicationIntake> intakes, {
  required EstradiolUnit estradiolUnit,
  required TestosteroneUnit testosteroneUnit,
  required bool isCalibrated,
  required String languageTag,
}) {
  final now = clock.now();
  final doses = intakes
      .where((it) => isSimulated(it) && !it.takenDateTime!.isAfter(now))
      .map((it) => it.takenDateTime!)
      .toList();
  final estradiol = bloodTests.estradiolTestsSortedDesc.reversed.toList();
  final testosterone = bloodTests.testosteroneTestsSortedDesc.reversed.toList();
  final estradiolValues = _valuesOfTests(
    estradiol,
    (test) => test.estradiolLevels!.convertTo(estradiolUnit),
    estradiolUnit.localizedName,
  );
  final testosteroneValues = _valuesOfTests(
    testosterone,
    (test) => test.testosteroneLevels!.convertTo(testosteroneUnit),
    testosteroneUnit.localizedName,
  );

  late final factor = calculateFactor(
    bloodTests.estradiolTestsSortedDesc,
    intakes,
    isCalibrated,
  );

  return [
    if (doses.isNotEmpty || estradiol.isNotEmpty)
      LineTrack(
        key: 'estradiol',
        group: TrackGroup.curves,
        name: t.estradiol,
        unit: estradiolUnit.localizedName,
        days: {
          for (final dose in doses) dose.toLocal().toDate,
          ...estradiolValues.keys,
        }.sortedBy((it) => it.value),
        valueOn: (day) {
          final range = GraphCalculator()
              .rangeOn(day, intakes, estradiolUnit, factor: factor);
          final texts = [
            if (range != null) EstradiolTile.textOf(range, estradiolUnit),
            if (estradiolValues[day] case final tested?)
              '${t.bloodTest}: $tested',
          ];
          return texts.isEmpty ? null : texts.join(', ');
        },
        page: doses.isEmpty
            ? (_) => const BloodTestsChartPage(hormone: Hormone.estradiol)
            : (_) => ChartPage(),
        isEstradiol: doses.isNotEmpty,
        spots: _spotsOf(estradiol),
        lines: () => [
          if (doses.isNotEmpty)
            (
              line: TrackLine(_estradiolCurve(
                intakes,
                from: doses.min,
                to: now,
                unit: estradiolUnit,
                factor: factor,
              )),
              style: ChartLineStyle.solid,
              name: null,
            ),
          _tests(
            estradiol,
            (test) => test.estradiolLevels!.convertTo(estradiolUnit),
          ),
        ],
      ),
    if (testosterone.isNotEmpty)
      LineTrack(
        key: 'testosterone',
        group: TrackGroup.curves,
        name: t.testosterone,
        unit: testosteroneUnit.localizedName,
        days: testosteroneValues.keys.sortedBy((it) => it.value),
        spots: _spotsOf(testosterone),
        valueOn: (day) => testosteroneValues[day],
        page: (_) => const BloodTestsChartPage(hormone: Hormone.testosterone),
        lines: () => [
          _tests(
            testosterone,
            (test) => test.testosteroneLevels!.convertTo(testosteroneUnit),
          ),
        ],
      ),
  ];
}

/// @agent claude-opus-5-6
Map<Date, String> _valuesOfTests(
  List<BloodTest> tests,
  UnitValue Function(BloodTest test) valueOf,
  String unit,
) =>
    groupBy(tests, (test) => test.localDate).map(
      (day, tests) => MapEntry(
        day,
        [for (final test in tests) '${valueOf(test).displayValue} $unit']
            .join(', '),
      ),
    );

/// @agent claude-opus-5-6
List<DaySpot> _spotsOf(Iterable<BloodTest> tests) => [
      for (final test in tests)
        (x: wallClockX(test.localDateTime), day: test.localDate),
    ].sortedBy<num>((it) => it.x);

/// @agent claude-opus-5-6
DrawnLine _tests(
  List<BloodTest> tests,
  UnitValue Function(BloodTest test) valueOf,
) =>
    (
      line: TrackLine(
        [
          for (final test in tests)
            (
              x: wallClockX(test.localDateTime),
              y: valueOf(test).value.toDouble(),
              bound: switch (valueOf(test).comparison) {
                ValueComparison.equal => LabBound.exact,
                ValueComparison.below => LabBound.below,
                ValueComparison.above => LabBound.above,
              },
            ),
        ].sortedBy<num>((it) => it.x),
        longestGap: -1,
      ),
      style: ChartLineStyle.dots,
      name: null,
    );

/// @agent claude-opus-5-6
List<TrackPoint> _estradiolCurve(
  List<MedicationIntake> intakes, {
  required DateTime from,
  required DateTime to,
  required EstradiolUnit unit,
  required double factor,
}) {
  final times = {
    for (var time = from;
        time.isBefore(to);
        time = time.add(const Duration(hours: 3)))
      time,
    for (final intake in intakes)
      if (isSimulated(intake))
        for (final minutes in const [0, 20, 40, 60, 90, 120, 150, 240, 300])
          if (intake.takenDateTime!.add(Duration(minutes: minutes))
              case final time when time.isBefore(to))
            time,
    to.toUtc(),
  }.sorted((a, b) => a.compareTo(b));
  final unitFactor =
      EstradiolUnit.pg_mL.convert(Decimal.fromInt(1000000), unit).toDouble() /
          1e6;
  final levels = HormoneSimulation(intakes, defaultInjectionParams)
      .levelsAt(Hormone.estradiol, times);
  if (levels.max * factor < 10) return const [];
  return _forward([
    for (final (index, level) in levels.indexed)
      (
        x: wallClockX(times[index].toLocal()),
        y: level * factor * unitFactor,
        bound: LabBound.exact,
      ),
  ]);
}

/// @agent claude-opus-5-6
List<TrackPoint> _forward(List<TrackPoint> points) {
  var x = double.negativeInfinity;
  return [
    for (final point in points)
      (x: x = math.max(x, point.x), y: point.y, bound: point.bound),
  ];
}

/// @agent claude-opus-5-6
List<Track> curveTracks(List<CompoundCurve> curves) {
  final now = clock.now();
  return [
    for (final curve in curves)
      if (curve.halfLife case final halfLife?)
        LineTrack(
          key: [
            'curve',
            curve.key.compound,
            curve.key.unit,
            curve.key.route.name,
            if (curve.ester case final ester?) ester.name,
            if (curve.injectionType case final type?) type.name,
          ].join(':'),
          group: TrackGroup.curves,
          name: '${curves.titleOf(curve)}, ${t.curveLeft.toLowerCase()}',
          unit: curve.molecule.localizedUnitOfLeft,
          days: {
            for (final dose in curve.taken)
              if (!dose.time.isAfter(now)) dose.time.toLocal().toDate,
          }.sortedBy((it) => it.value),
          valueOn: (day) => _leftOn(curve, halfLife, day, now),
          page: (_) => CompoundCurvePage(curveKey: curve.key),
          note: estimateOf(curve, halfLife),
          spots: const [],
          isBand: halfLife.isRange,
          lines: () => [
            for (final hours in {halfLife.shortestHours, halfLife.longestHours})
              (
                line: TrackLine(_leftBetween(curve, hours, now)),
                style: ChartLineStyle.solid,
                name: null,
              ),
          ],
        ),
  ];
}

/// @agent claude-opus-5-6
String? _leftOn(
  CompoundCurve curve,
  HalfLife halfLife,
  Date day,
  DateTime now,
) {
  final evening = day.toDateTimeAt(const TimeOfDay(hour: 23, minute: 59));
  if (day.isAfterToday || curve.taken.first.time.isAfter(evening)) return null;
  final (low, high) =
      curve.leftAt(halfLife, evening.isAfter(now) ? now : evening);
  return curve.molecule.localizedLeft(low, high);
}

/// @agent claude-opus-5-6
List<TrackPoint> _leftBetween(CompoundCurve curve, double hours, DateTime now) {
  final doses = [
    for (final dose in curve.taken)
      if (!dose.time.isAfter(now)) dose,
  ];
  if (doses.isEmpty) return const [];
  final from = doses.first.time;
  return _forward([
    for (final point in Elimination(hours, doses).between(
      from,
      now,
      samples: math.max(1, now.difference(from).inHours ~/ 3),
    ))
      (
        x: wallClockX(point.time.toLocal()),
        y: point.amount * curve.molecule.shownPerStored,
        bound: LabBound.exact,
      ),
  ]);
}

/// @agent claude-opus-5-6
List<Track> doseTracks(
  List<MedicationSchedule> schedules,
  List<MedicationIntake> taken, {
  required Regimen Function(MedicationSchedule schedule) regimenOf,
}) {
  final today = Date.today();
  final known = {for (final schedule in schedules) schedule.id};
  final bySchedule = taken.groupListsBy((it) => it.scheduleId);
  final histories = [
    for (final schedule in schedules)
      DoseHistory(regimenOf(schedule), bySchedule[schedule.id] ?? const []),
  ];
  final unplanned = [
    for (final intake in taken)
      if (!known.contains(intake.scheduleId)) intake,
  ];
  final molecules = <String, Molecule>{
    for (final schedule in schedules)
      schedule.molecule.normalizedName: schedule.molecule,
    for (final intake in unplanned)
      intake.molecule.normalizedName: intake.molecule,
  };
  final all = <Date, List<DoseState>>{};
  final tracks = <MarkTrack>[];

  for (final MapEntry(key: compound, value: molecule) in molecules.entries) {
    final states = <Date, List<DoseState>>{};
    final running = <Date>{};
    for (final history in histories) {
      if (history.regimen.schedule.molecule.normalizedName != compound) {
        continue;
      }
      for (final record
          in history.between(history.firstDate, today.add(_shownAhead))) {
        (states[record.date] ??= []).add(record.state);
        if (record.isAsNeeded) running.add(record.date);
      }
      for (var day = history.firstDate;
          !day.isAfter(today);
          day = day.add(_day)) {
        if (history.regimen.runsOn(day)) running.add(day);
      }
    }
    for (final intake in unplanned) {
      if (intake.molecule.normalizedName != compound) continue;
      final day = intake.takenLocalDate!;
      (states[day] ??= []).add(DoseState.taken);
      running.add(day);
    }
    if (states.isEmpty) continue;
    for (final MapEntry(key: day, value: more) in states.entries) {
      (all[day] ??= []).addAll(more);
    }
    tracks.add(_doseTrack(
      key: 'doses:$compound',
      name: molecule.localizedName,
      states: states,
      running: _rangesOf(running),
      compound: compound,
      colors: {
        for (final history in histories)
          if (history.regimen.schedule.molecule.normalizedName == compound)
            if (history.regimen.state.color case final color?) color,
      }.toList(),
      page: (_) => DoseCalendarPage(
        scheduleId: schedules
            .where((it) => it.molecule.normalizedName == compound)
            .singleOrNull
            ?.id,
      ),
    ));
  }
  return [
    ...tracks.sorted((a, b) => b.days.last.value.compareTo(a.days.last.value)),
    if (tracks.length > 1)
      _doseTrack(
        key: 'doses',
        name: t.allDoses,
        states: all,
        page: (_) => const DoseCalendarPage(),
      ),
  ];
}

/// @agent claude-opus-5-6
MarkTrack _doseTrack({
  required String key,
  required String name,
  required Map<Date, List<DoseState>> states,
  required WidgetBuilder page,
  List<DayRange> running = const [],
  String? compound,
  List<ScheduleColor> colors = const [],
}) =>
    MarkTrack(
      key: key,
      group: TrackGroup.doses,
      name: name,
      unit: compound == null ? '' : t.doses,
      marks: {
        for (final MapEntry(key: day, :value) in states.entries)
          day: {for (final state in value) markOfDose(state)},
      },
      valueOn: (day) => states[day]?.localizedCounts,
      running: running,
      compound: compound,
      page: page,
      colors: colors,
    );

/// @agent claude-opus-5-6
List<DayRange> _rangesOf(Set<Date> days) => [
      for (final range in days
          .sortedBy((it) => it.value)
          .splitBetween((a, b) => b.daysSince(a) > 1))
        (first: range.first, last: range.last),
    ];

/// @agent claude-opus-5-6
LineTrack _dayValues<D>({
  required String key,
  required TrackGroup group,
  required String name,
  required String unit,
  required List<D> days,
  required Date Function(D day) dateOf,
  required List<(double? Function(D day), String?)> values,
  required String Function(D day) format,
  WidgetBuilder? page,
}) {
  final byDate = {for (final day in days) dateOf(day): day};
  return LineTrack(
    key: key,
    group: group,
    name: name,
    unit: unit,
    days: [...byDate.keys],
    valueOn: (date) => switch (byDate[date]) {
      null => null,
      final day => format(day),
    },
    page: page,
    lines: () => [
      for (final (index, (valueOf, label)) in values.indexed)
        (
          line: TrackLine(
            [
              for (final day in days)
                if (valueOf(day) case final value?)
                  (
                    x: dayX(dateOf(day)) + 0.5,
                    y: value,
                    bound: LabBound.exact,
                  ),
            ],
            longestGap: _longestGapDays,
          ),
          style: index == 0 ? ChartLineStyle.solid : ChartLineStyle.dashed,
          name: label,
        ),
    ],
  );
}

/// @agent claude-opus-5-6
List<Track> bodyTracks(
  List<BodyDay> days,
  WeightUnit weightUnit,
  LengthUnit lengthUnit,
  String languageTag,
) {
  Track? track(
    String key,
    String name,
    String unit,
    double? Function(BodyDay day) valueOf,
    WidgetBuilder page,
  ) {
    final entered = [
      for (final day in days)
        if (valueOf(day) != null) day,
    ];
    return entered.isEmpty
        ? null
        : _dayValues(
            key: key,
            group: TrackGroup.body,
            name: name,
            unit: unit,
            days: entered,
            dateOf: (day) => day.date,
            values: [(valueOf, null)],
            format: (day) =>
                '${formatDecimal(valueOf(day)!, languageTag)} $unit'.trim(),
            page: page,
          );
  }

  double? inWeightUnit(double? kg) => kg == null ? null : weightUnit.fromKg(kg);
  double? inLengthUnit(double? cm) => cm == null ? null : lengthUnit.fromCm(cm);

  return [
    track('weight', t.bodyWeight, weightUnit.symbol,
        (day) => inWeightUnit(day.weightKg), (_) => const WeightChartPage()),
    for (final (kind, unit, valueOf)
        in <(MeasurementKind, String, double? Function(BodyDay day))>[
      (MeasurementKind.fatPct, '%', (day) => day.fatPct),
      (
        MeasurementKind.muscle,
        weightUnit.symbol,
        (day) => inWeightUnit(day.muscleKg)
      ),
      (MeasurementKind.waterPct, '%', (day) => day.waterPct),
      (MeasurementKind.visceralFat, '', (day) => day.visceralFat),
      (
        MeasurementKind.bone,
        weightUnit.symbol,
        (day) => inWeightUnit(day.boneKg)
      ),
    ])
      track(kind.dbName, kind.localizedName, unit, valueOf,
          (_) => const CompositionPage()),
    for (final kind in MeasurementKind.tapeKinds)
      track(
          kind.dbName,
          kind.localizedName,
          lengthUnit.symbol,
          (day) => inLengthUnit(day.tapeCm[kind]),
          (_) => const MeasurementsPage()),
  ].nonNulls.toList();
}

/// @agent claude-opus-5-6
List<Track> foodTracks(FoodReport report, String languageTag) {
  final days = [
    for (final day in report.days)
      if (!day.date.isAfter(report.today)) day,
  ].sortedBy((it) => it.date.value);

  Track? track({
    required String key,
    required TrackGroup group,
    required String name,
    required String unit,
    required List<(double? Function(FoodDay day), String?)> values,
    required String Function(FoodDay day) format,
    bool isRunning = true,
    WidgetBuilder? page,
  }) {
    final entered = [
      for (final day in days)
        if (values.any((it) => it.$1(day) != null)) day,
    ];
    final whole = [
      for (final day in entered)
        if (!isRunning || day.date.isBefore(report.today)) day,
    ];
    final shown = whole.isEmpty ? entered : whole;
    return shown.isEmpty
        ? null
        : _dayValues(
            key: key,
            group: group,
            name: name,
            unit: unit,
            days: shown,
            dateOf: (day) => day.date,
            values: values,
            format: format,
            page: page,
          );
  }

  double? shown(FoodDay day, MeasurementKind kind) =>
      switch ((kind, day[kind])) {
        (MeasurementKind.sleep, final minutes?) => minutes / 60,
        (_, final value) => value,
      };

  double? eaten(FoodDay day, String nutrient) {
    if (day.meals.isEmpty) return null;
    final (:value, :without) = sumOf(day.meals, nutrient);
    return without == 0 ? value : null;
  }

  Widget foodPage(BuildContext _) => const FoodValuesPage();

  return [
    for (final kinds in BodyValuesSection.charts)
      track(
        key: kinds.first.dbName,
        group: TrackGroup.dayValues,
        name: kinds.length == 1 ? kinds.first.localizedName : t.bloodPressure,
        unit: kinds.first == MeasurementKind.sleep
            ? 'h'
            : kinds.first.dayTotalUnit,
        values: [
          for (final kind in kinds)
            (
              (day) => shown(day, kind),
              kinds.length == 1 ? null : kind.localizedName,
            ),
        ],
        format: (day) => [
          for (final kind in kinds)
            if (day[kind] case final value?)
              kinds.length == 1
                  ? kind.formatTotal(value, languageTag)
                  : '${kind.localizedName} '
                      '${kind.formatTotal(value, languageTag)}',
        ].join(', '),
        isRunning: !kinds.first.isVital,
      ),
    for (final kind in const [
      MeasurementKind.energy,
      MeasurementKind.carbs,
      MeasurementKind.protein,
      MeasurementKind.fat,
    ])
      track(
        key: kind.dbName,
        group: TrackGroup.food,
        name: kind.localizedName,
        unit: kind.dayTotalUnit,
        values: [((day) => day[kind], null)],
        format: (day) => kind.formatTotal(day[kind]!, languageTag),
        page: foodPage,
      ),
    for (final MapEntry(key: nutrient, value: name) in furtherNutrients.entries)
      track(
        key: nutrient,
        group: TrackGroup.food,
        name: name,
        unit: 'g',
        values: [((day) => eaten(day, nutrient), null)],
        format: (day) =>
            '${formatDecimal(eaten(day, nutrient)!, languageTag)} g',
        page: foodPage,
      ),
  ].nonNulls.toList();
}

/// @agent claude-opus-5-6
List<Track> symptomTracks(List<Symptom> symptoms) {
  MarkTrack track(String key, String name, List<Symptom> symptoms) {
    final byDay = <Date, List<Symptom>>{};
    for (final symptom in symptoms) {
      for (final day in symptom.days) {
        (byDay[day] ??= []).add(symptom);
      }
    }
    return MarkTrack(
      key: key,
      group: TrackGroup.symptoms,
      name: name,
      marks: {
        for (final MapEntry(key: day, :value) in byDay.entries)
          day: {for (final symptom in value) markOfSymptom(symptom.impact)},
      },
      valueOn: (day) => byDay[day]
          ?.map((it) => [
                it.localizedName,
                if (it.impact case final impact?) impact.localizedName,
              ].join(': '))
          .join(', '),
      page: (_) => const SymptomsPage(),
    );
  }

  final withDays = symptoms.where((it) => it.days.isNotEmpty).toList();
  final byName = groupBy(withDays, (it) => it.name);
  return [
    if (withDays.isNotEmpty) track('symptoms', t.symptoms, withDays),
    if (byName.length > 1)
      for (final MapEntry(key: name, value: same) in byName.entries)
        track('symptom:$name', same.first.localizedName, same),
  ];
}

/// @agent claude-opus-5-6
List<Track> labTracks(Map<String, List<LabEntry>> entriesSortedDesc) => [
      for (final MapEntry(key: marker, value: entries)
          in entriesSortedDesc.entries)
        for (final MapEntry(key: unit, value: same)
            in groupBy(entries.reversed, (it) => it.result.unitKey).entries)
          _labTrack(marker, unit, same),
    ];

/// @agent claude-opus-5-6
LineTrack _labTrack(String marker, String unit, List<LabEntry> entries) {
  final byDay = groupBy(entries, (entry) => entry.test.localDate);
  return LineTrack(
    key: 'lab:$marker:$unit',
    group: TrackGroup.labValues,
    name: entries.first.result.shortMarker,
    unit: entries.first.result.unit.trim(),
    days: byDay.keys.sortedBy((it) => it.value),
    spots: _spotsOf(entries.map((it) => it.test)),
    valueOn: (day) =>
        byDay[day]?.map((it) => it.result.localizedValue).join(', '),
    page: (_) => LabMarkerPage(marker),
    lines: () => [
      (
        line: TrackLine([
          for (final (:test, :result) in entries)
            (
              x: wallClockX(test.localDateTime),
              y: result.number,
              bound: result.bound,
            ),
        ].sortedBy<num>((it) => it.x)),
        style: ChartLineStyle.solid,
        name: null,
      ),
    ],
  );
}
