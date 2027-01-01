import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/schedule_color.dart';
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
typedef DaySpot = ({double x, Date day});

/// @agent claude-opus-5-6
typedef MarkGroup = ({double x, List<Date> days, List<TrackMark> marks});

/// @agent claude-opus-5-6
sealed class Track {
  final String key;
  final TrackGroup group;
  final String name;
  final String unit;
  final List<Date> days;
  final String? Function(Date day) valueOn;
  final WidgetBuilder? page;
  final List<ScheduleColor> colors;

  const Track({
    required this.key,
    required this.group,
    required this.name,
    this.unit = '',
    required this.days,
    required this.valueOn,
    this.page,
    this.colors = const [],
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

  Iterable<DaySpot> spotsPer(int days);

  Date? dayNear(double x, {required double reach, required int daysPerMark}) {
    final near = spotsPer(daysPerMark).where((it) => (it.x - x).abs() <= reach);
    return minBy(
      near,
      (it) => ((it.x - x).abs(), (dayX(it.day) + 0.5 - x).abs()),
      compare: (a, b) =>
          a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1),
    )?.day;
  }

  static int _byDate(Date a, Date b) => a.value.compareTo(b.value);

  static Date _next(Date date) => date.add(const Duration(days: 1));
}

/// @agent claude-opus-5-6
class LineTrack extends Track {
  final List<DrawnLine> Function() _draw;
  final List<DaySpot>? _spots;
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
    List<DaySpot>? spots,
  })  : _draw = lines,
        _spots = spots;

  late final List<DrawnLine> lines = _draw();

  late final bool hasBounds = lines.any((it) => it.line.hasBounds);

  @override
  Iterable<DaySpot> spotsPer(int days) =>
      _spots ?? [for (final day in this.days) (x: dayX(day) + 0.5, day: day)];

  bool get startsAtZero => isBand || isEstradiol || note != null;
}

/// @agent claude-opus-5-6
class MarkTrack extends Track {
  final Map<Date, Set<TrackMark>> marks;
  final List<DayRange> running;
  final String? compound;
  final Map<int, List<MarkGroup>> _grouped = {};

  MarkTrack({
    required super.key,
    required super.group,
    required super.name,
    super.unit,
    required super.valueOn,
    super.page,
    super.colors,
    required this.marks,
    this.running = const [],
    this.compound,
  }) : super(days: marks.keys.sorted(Track._byDate));

  List<MarkGroup> marksPer(int days) => _grouped[days] ??= _groupsOf(days);

  List<MarkGroup> _groupsOf(int length) {
    final groups = groupBy(days, (day) => dayX(day).floor() ~/ length * length);
    return [
      for (final MapEntry(key: start, value: days) in groups.entries)
        (
          x: groups.containsKey(start - length) ||
                  groups.containsKey(start + length)
              ? start + length / 2
              : (dayX(days.first) + dayX(days.last) + 1) / 2,
          days: days,
          marks: {for (final day in days) ...marks[day]!}
              .sortedBy<num>((it) => it.rank),
        ),
    ];
  }

  @override
  Iterable<DaySpot> spotsPer(int days) => [
        for (final group in marksPer(days))
          for (final day in group.days) (x: group.x, day: day),
      ];
}
