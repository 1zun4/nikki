import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/track_line.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/extensions/dose_state_look.dart';
import 'package:mona/ui/extensions/symptom_impact_icon.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';

/// @agent claude-opus-5-6
enum TrackGroup { curves, doses, body, dayValues, food, symptoms, labValues }

/// @agent claude-opus-5-6
typedef DrawnLine = ({TrackLine line, ChartLineStyle style, String? name});

/// @agent claude-opus-5-6
typedef TrackMark = ({
  int rank,
  IconData icon,
  Color Function(ColorScheme scheme) color,
  String Function() name,
});

final _doseMarks = {
  for (final (rank, state) in const [
    DoseState.missed,
    DoseState.skipped,
    DoseState.open,
    DoseState.taken,
    DoseState.planned,
  ].indexed)
    state: (
      rank: rank,
      icon: state.icon,
      color: state.markColor,
      name: () => state.localizedName
    ),
};

/// @agent claude-opus-5-6
TrackMark markOfDose(DoseState state) => _doseMarks[state]!;

final Map<SymptomImpact?, TrackMark> _symptomMarks = {
  for (final (rank, impact)
      in <SymptomImpact?>[...SymptomImpact.values.reversed, null].indexed)
    impact: (
      rank: rank,
      icon: impact.icon,
      color: _symptomColor,
      name: () => impact?.localizedName ?? t.symptoms
    ),
};

/// @agent claude-opus-5-6
TrackMark markOfSymptom(SymptomImpact? impact) => _symptomMarks[impact]!;

/// @agent claude-opus-5-6
Color _symptomColor(ColorScheme scheme) => scheme.primary;

/// @agent claude-opus-5-6
typedef DayRange = ({Date first, Date last});

/// @agent claude-opus-5-6
sealed class Track {
  final String key;
  final TrackGroup group;
  final String name;
  final String unit;
  final List<Date> days;
  final String? Function(Date day) valueOn;
  final WidgetBuilder? page;

  const Track({
    required this.key,
    required this.group,
    required this.name,
    this.unit = '',
    required this.days,
    required this.valueOn,
    this.page,
  });

  String get title => unit.isEmpty ? name : '$name, $unit';

  int entriesSince(Date date) =>
      days.length - lowerBound(days, date, compare: _byDate);

  Date? dayAfter(Date date) =>
      days.elementAtOrNull(lowerBound(days, _next(date), compare: _byDate));

  Date? dayBefore(Date date) =>
      switch (lowerBound(days, date, compare: _byDate)) {
        0 => null,
        final index => days[index - 1],
      };

  Date? dayNear(double x, {required double reach}) {
    final day = dayAt(x);
    if (days.isEmpty) return null;
    final index = lowerBound(days, day, compare: _byDate);
    final nearest = minBy(
      [
        if (index > 0) days[index - 1],
        if (index < days.length) days[index],
      ],
      (it) => it.differenceInDays(day),
    )!;
    return nearest.differenceInDays(day) <= reach ? nearest : null;
  }

  static int _byDate(Date a, Date b) => a.value.compareTo(b.value);

  static Date _next(Date date) => date.add(const Duration(days: 1));
}

/// @agent claude-opus-5-6
class LineTrack extends Track {
  final List<DrawnLine> Function() _draw;
  final bool isBand;
  final bool isEstradiol;
  final String? note;

  LineTrack({
    required super.key,
    required super.group,
    required super.name,
    super.unit,
    required super.days,
    required super.valueOn,
    super.page,
    required List<DrawnLine> Function() lines,
    this.isBand = false,
    this.isEstradiol = false,
    this.note,
  }) : _draw = lines;

  late final List<DrawnLine> lines = _draw();

  late final bool hasBounds = lines.any((it) => it.line.hasBounds);

  bool get startsAtZero => isBand || isEstradiol || note != null;
}

/// @agent claude-opus-5-6
class MarkTrack extends Track {
  final Map<Date, Set<TrackMark>> marks;
  final List<DayRange> running;
  final String? compound;
  final Map<int, List<(int, List<TrackMark>)>> _binned = {};

  MarkTrack({
    required super.key,
    required super.group,
    required super.name,
    super.unit,
    required super.valueOn,
    super.page,
    required this.marks,
    this.running = const [],
    this.compound,
  }) : super(days: marks.keys.sorted(Track._byDate));

  List<(int, List<TrackMark>)> marksPer(int days) => _binned[days] ??= [
        for (final MapEntry(:key, :value) in groupBy(
          this.days,
          (day) => dayX(day).floor() ~/ days * days,
        ).entries)
          (
            key,
            {for (final day in value) ...marks[day]!}
                .sortedBy<num>((it) => it.rank),
          ),
      ];
}
