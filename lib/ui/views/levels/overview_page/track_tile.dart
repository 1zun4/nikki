import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/time_window.dart';
import 'package:mona/data/model/track_line.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/views/levels/lab_values/lab_chart.dart';
import 'package:mona/ui/views/levels/overview_page/time_plot.dart';
import 'package:mona/ui/views/levels/overview_page/track.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';

/// @agent claude-opus-5-6
class TrackTile extends StatelessWidget {
  final Track track;
  final ValueNotifier<TimeWindow> window;
  final ValueNotifier<TimeWindow> settled;
  final ValueNotifier<Date> day;
  final double nowX;
  final Shading? shading;

  const TrackTile({
    super.key,
    required this.track,
    required this.window,
    required this.settled,
    required this.day,
    required this.nowX,
    required this.shading,
  });

  void _open(BuildContext context, Date day) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => DayPage(day)));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final track = this.track;
    final note = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(track),
        _DaySteps(
          track: track,
          day: day,
          window: window,
          settled: settled,
          onOpen: (day) => _open(context, day),
          child: switch (track) {
            LineTrack() => _LinePlot(
                track: track,
                window: window,
                settled: settled,
                backdrop: _backdrop,
                onTap: (day) => _open(context, day),
              ),
            MarkTrack() => PlotRow(
                height: 52 * plotTextScaleOf(context),
                plot: _Tappable(
                  track: track,
                  window: window,
                  onTap: (day) => _open(context, day),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _backdrop,
                      CustomPaint(
                        painter: _MarksPainter(
                          track: track,
                          window: window,
                          scheme: theme.colorScheme,
                          size: _markSizeOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          },
        ),
        if (track is LineTrack) ...[
          if (track.lines.any((it) => it.name != null))
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(contentInset, 8, contentInset, 0),
              child: BodyChartLegend(items: [
                for (final (index, line) in track.lines.indexed)
                  if (line.name case final name?)
                    (
                      label: name,
                      color: _colorOf(index, theme.colorScheme),
                      style: line.style,
                    ),
              ]),
            ),
          _BoundLegend(track, settled),
          if (track.isEstradiol)
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: CurveLabel(),
            ),
          if (track.note case final text?)
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(contentInset, 8, contentInset, 0),
              child: Text(text, style: note),
            ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  Widget get _backdrop =>
      TimeBackdrop(window: window, nowX: nowX, shading: shading);
}

/// @agent claude-opus-5-6
double _markSizeOf(BuildContext context) => 16 * plotTextScaleOf(context);

/// @agent claude-opus-5-6
Color _colorOf(int index, ColorScheme scheme) =>
    index == 0 ? scheme.primary : scheme.tertiary;

/// @agent claude-opus-5-6
class _Header extends StatelessWidget {
  final Track track;

  const _Header(this.track);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final page = track.page;
    return Semantics(
      header: true,
      button: page != null,
      child: InkWell(
        key: ValueKey('trackPage_${track.key}'),
        onTap: page == null
            ? null
            : () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: page)),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: page == null ? 40 : 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: contentInset, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: DottedText(
                    colors: track.colors,
                    child: Text.rich(
                      TextSpan(
                        text: track.name,
                        style: theme.textTheme.titleSmall,
                        children: [
                          if (track.unit.isNotEmpty)
                            TextSpan(
                              text: '  ${track.unit.replaceAll(' ', ' ')}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (page != null) const Icon(Symbols.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _DaySteps extends StatelessWidget {
  final Track track;
  final ValueNotifier<Date> day;
  final ValueNotifier<TimeWindow> window;
  final ValueNotifier<TimeWindow> settled;
  final ValueChanged<Date> onOpen;
  final Widget child;

  const _DaySteps({
    required this.track,
    required this.day,
    required this.window,
    required this.settled,
    required this.onOpen,
    required this.child,
  });

  void _show(Date date) {
    day.value = date;
    final x = dayX(date);
    final shown = window.value;
    if (x < shown.from || x + 1 > shown.to) {
      settled.value =
          window.value = shown.moved(x + 0.5 - (shown.from + shown.to) / 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: day,
      builder: (context, date, child) {
        String textOf(Date date) => '${context.doseDate(date)}: '
            '${track.valueOn(date) ?? t.trackedNothing}';
        final later = track.dayAfter(date);
        final earlier = track.dayBefore(date);
        return Semantics(
          key: ValueKey('days_${track.key}'),
          container: true,
          excludeSemantics: true,
          label: track.title,
          value: textOf(date),
          hint: t.dayTitle,
          increasedValue: later == null ? null : textOf(later),
          decreasedValue: earlier == null ? null : textOf(earlier),
          onIncrease: later == null ? null : () => _show(later),
          onDecrease: earlier == null ? null : () => _show(earlier),
          onTap: () => onOpen(date),
          child: child,
        );
      },
      child: child,
    );
  }
}

/// @agent claude-opus-5-6
class _Tappable extends StatelessWidget {
  final Track track;
  final ValueNotifier<TimeWindow> window;
  final ValueChanged<Date> onTap;
  final Widget child;

  const _Tappable({
    required this.track,
    required this.window,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          key: ValueKey('plot_${track.key}'),
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final shown = window.value;
            final daysPerPixel = shown.days / constraints.maxWidth;
            final x = shown.from + details.localPosition.dx * daysPerPixel;
            final day = track.dayNear(
              x,
              reach: 16 * daysPerPixel,
              daysPerMark: daysPerMark(
                shown.days,
                constraints.maxWidth,
                _markSizeOf(context),
              ),
            );
            onTap(day ?? dayAt(x));
          },
          child: ClipRect(child: child),
        ),
      );
}

/// @agent claude-opus-5-6
class _LinePlot extends StatefulWidget {
  final LineTrack track;
  final ValueNotifier<TimeWindow> window;
  final ValueNotifier<TimeWindow> settled;
  final Widget backdrop;
  final ValueChanged<Date> onTap;

  const _LinePlot({
    required this.track,
    required this.window,
    required this.settled,
    required this.backdrop,
    required this.onTap,
  });

  @override
  State<_LinePlot> createState() => _LinePlotState();
}

/// @agent claude-opus-5-6
class _LinePlotState extends State<_LinePlot> {
  ({double minY, double maxY, double interval}) _axis =
      (minY: 0, maxY: 1, interval: 0.5);

  @override
  void initState() {
    super.initState();
    widget.settled.addListener(_rescale);
    _axis = _axisOf(widget.settled.value);
  }

  @override
  void didUpdateWidget(_LinePlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _axis = _axisOf(widget.settled.value);
  }

  @override
  void dispose() {
    widget.settled.removeListener(_rescale);
    super.dispose();
  }

  void _rescale() => setState(() => _axis = _axisOf(widget.settled.value));

  List<List<TrackPoint>> _shownOf(DrawnLine line, TimeWindow shown) =>
      line.line.between(shown.from, shown.to, daysPerPoint: shown.days / 150);

  ({double minY, double maxY, double interval}) _axisOf(TimeWindow shown) {
    final values = [
      for (final line in widget.track.lines)
        for (final piece in _shownOf(line, shown))
          for (final point in piece) point.y,
    ];
    if (values.isEmpty) return _axis;
    return roundedAxis(
      widget.track.startsAtZero ? 0 : values.min,
      values.max,
      clampMinZero: true,
      minInterval: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final languageTag = context.intlLanguageTag;
    final textScale = plotTextScaleOf(context);
    final decimals =
        math.max(0, -(math.log(_axis.interval) / math.ln10 + 1e-9).floor());
    Widget label(double value) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            formatDecimal(value, languageTag, decimals: decimals),
            style: theme.textTheme.labelSmall
                ?.copyWith(color: scheme.onSurfaceVariant),
            textScaler: TextScaler.linear(textScale),
          ),
        );
    return PlotRow(
      height: 96 * textScale,
      labels: Padding(
        padding: const EdgeInsetsDirectional.only(start: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [label(_axis.maxY), label(_axis.minY)],
        ),
      ),
      plot: _Tappable(
        track: widget.track,
        window: widget.window,
        onTap: widget.onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.backdrop,
            IgnorePointer(
              child: ValueListenableBuilder(
                valueListenable: widget.window,
                builder: (context, shown, _) => LineChart(
                  duration: Duration.zero,
                  _dataOf(shown, scheme),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  LineChartData _dataOf(TimeWindow shown, ColorScheme scheme) => LineChartData(
        minX: shown.from,
        maxX: shown.to,
        minY: _axis.minY,
        maxY: _axis.maxY,
        clipData: const FlClipData.none(),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: _axis.interval,
          getDrawingHorizontalLine: (_) => FlLine(
            color: scheme.outlineVariant,
            strokeWidth: 0.5,
            dashArray: const [6, 4],
          ),
        ),
        borderData: FlBorderData(
          border: Border.symmetric(
            horizontal: BorderSide(color: scheme.outlineVariant),
          ),
        ),
        titlesData: const FlTitlesData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        betweenBarsData: [
          if (widget.track.isBand)
            BetweenBarsData(
              fromIndex: 0,
              toIndex: 1,
              color: scheme.primary.withValues(alpha: 0.3),
            ),
        ],
        lineBarsData: [
          for (final (index, line) in widget.track.lines.indexed)
            _barOf(
              line,
              _shownOf(line, shown),
              widget.track.isBand ? scheme.primary : _colorOf(index, scheme),
              scheme,
            ),
        ],
      );

  LineChartBarData _barOf(
    DrawnLine line,
    List<List<TrackPoint>> pieces,
    Color color,
    ColorScheme scheme,
  ) {
    final points = [
      for (final piece in pieces) ...[...piece, null],
    ];
    final areDots = line.style == ChartLineStyle.dots;
    final showsAll = areDots ||
        widget.track.group != TrackGroup.curves && points.length <= 50;
    final alone = {
      for (final piece in pieces)
        if (piece.length == 1) FlSpot(piece.single.x, piece.single.y),
    };
    return LineChartBarData(
      spots: [
        for (final point in points)
          point == null ? FlSpot.nullSpot : FlSpot(point.x, point.y),
      ],
      color: areDots ? scheme.tertiary : color,
      barWidth: areDots
          ? 0
          : widget.track.isBand
              ? 1.5
              : 2,
      dashArray: line.style == ChartLineStyle.dashed ? const [6, 4] : null,
      dotData: FlDotData(
        checkToShowDot: (spot, _) =>
            spot.isNotNull() && (showsAll || alone.contains(spot)),
        getDotPainter: (_, __, ___, index) => switch (points[index]?.bound) {
          null || LabBound.exact => FlDotCirclePainter(
              radius: areDots ? 4 : 2.5,
              color: areDots ? scheme.tertiary : color,
              strokeWidth: areDots ? 1.5 : 0,
              strokeColor: scheme.surface,
            ),
          final bound => LabBoundPainter(bound: bound, color: scheme.tertiary),
        },
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _BoundLegend extends StatelessWidget {
  final LineTrack track;
  final ValueNotifier<TimeWindow> settled;

  const _BoundLegend(this.track, this.settled);

  @override
  Widget build(BuildContext context) {
    if (!track.hasBounds) return const SizedBox.shrink();
    return ValueListenableBuilder(
      valueListenable: settled,
      builder: (context, shown, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: contentInset),
        child: LabChartLegend(bounds: {
          for (final line in track.lines)
            for (final piece in line.line
                .between(shown.from, shown.to, daysPerPoint: shown.days / 150))
              for (final point in piece) point.bound,
        }),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _MarksPainter extends CustomPainter {
  final MarkTrack track;
  final ValueNotifier<TimeWindow> window;
  final ColorScheme scheme;
  final double size;

  _MarksPainter({
    required this.track,
    required this.window,
    required this.scheme,
    required this.size,
  }) : super(repaint: window);

  final Map<TrackMark, TextPainter> _glyphs = {};

  TextPainter _glyphOf(TrackMark mark) => _glyphs[mark] ??= TextPainter(
        text: TextSpan(
          text: String.fromCharCode(mark.icon.codePoint),
          style: TextStyle(
            inherit: false,
            fontSize: size,
            fontFamily: mark.icon.fontFamily,
            package: mark.icon.fontPackage,
            fontVariations: const [FontVariation('wght', 700)],
            height: 1,
            color: mark.color(scheme),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  void paint(Canvas canvas, Size plot) {
    final shown = window.value;
    final band = Paint()..color = scheme.outlineVariant.withValues(alpha: 0.35);
    final edge = Paint()
      ..color = scheme.outline
      ..style = PaintingStyle.stroke;
    for (final rect in shown.rectsOf(track.running, plot)) {
      final shape = RRect.fromRectAndRadius(
        Rect.fromLTRB(rect.left, 1, rect.right, plot.height - 1),
        const Radius.circular(4),
      );
      canvas
        ..drawRRect(shape, band)
        ..drawRRect(shape, edge);
    }

    final bin = daysPerMark(shown.days, plot.width, size);
    for (final (:x, days: _, :marks) in track.marksPer(bin)) {
      if (x + bin / 2 <= shown.from) continue;
      if (x - bin / 2 >= shown.to) break;
      final center = shown.positionOf(x, plot.width);
      var top = (plot.height - math.min(marks.length, 3) * size) / 2;
      for (final mark in marks.take(3)) {
        _glyphOf(mark).paint(canvas, Offset(center - size / 2, top));
        top += size;
      }
    }
  }

  @override
  bool shouldRepaint(_MarksPainter oldDelegate) =>
      oldDelegate.track != track ||
      oldDelegate.window != window ||
      oldDelegate.scheme != scheme ||
      oldDelegate.size != size;
}

/// @agent claude-opus-5-6
class MarkLegend extends StatelessWidget {
  final List<Track> tracks;

  const MarkLegend(this.tracks, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = {
      for (final track in tracks)
        if (track is MarkTrack)
          for (final marks in track.marks.values) ...marks,
    }.sortedBy<num>((it) => it.rank);
    if (shown.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(contentInset, 16, contentInset, 0),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          for (final mark in shown)
            Text.rich(
              TextSpan(
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(
                      mark.icon,
                      size: 16,
                      weight: 700,
                      color: mark.color(theme.colorScheme),
                    ),
                  ),
                  TextSpan(text: '  ${mark.name()}'),
                ],
              ),
              style: theme.textTheme.labelMedium,
            ),
        ],
      ),
    );
  }
}

/// @agent claude-opus-5-6
int daysPerMark(double days, double width, double size) {
  var bin = 1;
  while (bin * width / days < size) {
    bin *= 2;
  }
  return bin;
}
