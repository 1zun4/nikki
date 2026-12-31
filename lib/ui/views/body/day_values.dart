import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/titled_card.dart';

/// @agent claude-opus-5-6
IconData iconOf(MeasurementKind kind) => switch (kind) {
      MeasurementKind.sleep => Symbols.bedtime_rounded,
      MeasurementKind.heartRate => Symbols.favorite_rounded,
      MeasurementKind.restingHeartRate => Symbols.ecg_heart_rounded,
      MeasurementKind.hrv => Symbols.vital_signs_rounded,
      MeasurementKind.systolic ||
      MeasurementKind.diastolic =>
        Symbols.blood_pressure_rounded,
      _ => Symbols.monitoring_rounded,
    };

/// @agent claude-opus-5-6
class BodyValuesSection extends StatefulWidget {
  static const charts = [
    [MeasurementKind.sleep],
    [MeasurementKind.heartRate],
    [MeasurementKind.restingHeartRate],
    [MeasurementKind.hrv],
    [MeasurementKind.systolic, MeasurementKind.diastolic],
    [MeasurementKind.steps],
    [MeasurementKind.activeEnergy],
    [MeasurementKind.water],
  ];

  const BodyValuesSection({super.key});

  @override
  State<BodyValuesSection> createState() => _BodyValuesSectionState();
}

/// @agent claude-opus-5-6
class _BodyValuesSectionState extends State<BodyValuesSection> {
  BodyChartRange _range = BodyChartRange.twelveWeeks;

  @override
  Widget build(BuildContext context) {
    final report = context.watchFoodReport();
    final cards = [
      for (final kinds in BodyValuesSection.charts)
        if ([
          for (final day in report.days)
            if (!day.date.isAfter(report.today) &&
                kinds.any((kind) => day[kind] != null))
              day,
        ]
            case final days when days.isNotEmpty)
          _ValueCard(
            key: ValueKey('${kinds.first.dbName}Card'),
            kinds: kinds,
            days: days,
            today: report.today,
            range: _range,
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cards.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(t.dayValuesEmpty, textAlign: TextAlign.center),
          )
        else ...[
          BodyRangeSelector(
            selected: _range,
            onChanged: (range) => setState(() => _range = range),
          ),
          ...cards,
        ],
        const SizedBox(height: 88),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _ValueCard extends StatelessWidget {
  final List<MeasurementKind> kinds;
  final List<FoodDay> days;
  final Date today;
  final BodyChartRange range;

  const _ValueCard({
    super.key,
    required this.kinds,
    required this.days,
    required this.today,
    required this.range,
  });

  String _valueOf(FoodDay day, String locale) {
    if (kinds.length == 1) {
      return kinds.single.formatTotal(day[kinds.single]!, locale);
    }
    final values = [
      for (final kind in kinds)
        if (day[kind] case final value?)
          formatDecimal(value, locale, decimals: 0)
        else
          '–',
    ];
    return '${values.join('/')} ${kinds.first.dayTotalUnit}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = context.intlLanguageTag;
    final isSleep = kinds.first == MeasurementKind.sleep;
    final isRunning = !kinds.first.isVital;
    final whole = [
      for (final day in days)
        if (!isRunning || day.date.isBefore(today)) day,
    ];
    final shown = filterByBodyRange(whole, range, (day) => day.date);
    final latest = whole.lastOrNull ?? days.last;
    return TitledCard(
      title: kinds.length == 1 ? kinds.first.localizedName : t.bloodPressure,
      subtitle: whole.isEmpty
          ? t.soFarToday
          : t.lastOn(date: latest.date.format(DateFormat.yMMMd(locale))),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => DayPage(latest.date))),
      children: [
        Text(
          _valueOf(latest, locale),
          style: theme.textTheme.headlineMedium
              ?.copyWith(color: colorScheme.tertiary),
        ),
        if (shown.isNotEmpty) ...[
          const SizedBox(height: 12),
          DatedChart(
            origin: shown.first.date,
            locale: locale,
            series: [
              for (final (index, kind) in kinds.indexed)
                if (shown.any((day) => day[kind] != null))
                  BodyChartSeries(
                    label: kind.localizedName,
                    color:
                        index == 0 ? colorScheme.primary : colorScheme.tertiary,
                    style: index == 0
                        ? ChartLineStyle.solid
                        : ChartLineStyle.dashed,
                    unit: isSleep ? 'h' : kind.dayTotalUnit,
                    decimals: isSleep ? 1 : 0,
                    spots: [
                      for (final day in shown)
                        if (day[kind] case final value?)
                          FlSpot(
                            day.date
                                .differenceInDays(shown.first.date)
                                .toDouble(),
                            isSleep ? value / 60 : value,
                          ),
                    ],
                  ),
            ],
          ),
        ],
      ],
    );
  }
}
