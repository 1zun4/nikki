import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/time_window.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/overview_page/track.dart';

const _dashLength = 4.0;

/// @agent claude-opus-5-6
typedef Shading = ({String name, List<DayRange> ranges});

/// @agent claude-opus-5-6
typedef DateSteps = ({int days, int months});

/// @agent claude-opus-5-6
DateSteps dateStepsFor(double days, {required double most}) {
  for (final step in const [1, 2, 7, 14]) {
    if (days / step <= most) return (days: step, months: 0);
  }
  for (final step in const [1, 2, 3, 6]) {
    if (days / 30.4 / step <= most) return (days: 0, months: step);
  }
  var years = 1;
  while (days / 365.25 / years > most) {
    years *= 2;
  }
  return (days: 0, months: 12 * years);
}

/// @agent claude-opus-5-6
List<Date> datesIn(TimeWindow window, DateSteps steps) {
  final first = dayAt(window.from);
  final dates = <Date>[];
  if (steps.days > 0) {
    final monday = dayX(first).round() - 4;
    var x = (monday ~/ steps.days * steps.days + 4).toDouble();
    for (; x <= window.to; x += steps.days) {
      if (x >= window.from) dates.add(dayAt(x));
    }
    return dates;
  }
  final months = first.year * 12 + first.month - 1;
  var date = Date(year: 0, month: months ~/ steps.months * steps.months + 1);
  while (dayX(date) <= window.to) {
    if (dayX(date) >= window.from) dates.add(date);
    date = Date(year: date.year, month: date.month + steps.months);
  }
  return dates;
}

/// @agent claude-opus-5-6
double plotTextScaleOf(BuildContext context) =>
    math.min(MediaQuery.textScalerOf(context).scale(10) / 10, 1.3);

/// @agent claude-opus-5-6
class PlotRow extends StatelessWidget {
  final Widget? labels;
  final Widget plot;
  final double height;

  const PlotRow({
    super.key,
    this.labels,
    required this.plot,
    required this.height,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 48 * plotTextScaleOf(context), child: labels),
            const SizedBox(width: 8),
            Expanded(child: plot),
            const SizedBox(width: 12),
          ],
        ),
      );
}

/// @agent claude-opus-5-6
class TimeAxis extends StatelessWidget {
  final ValueNotifier<TimeWindow> window;
  final GlobalKey plotKey;
  final double nowX;
  final Shading? shading;

  const TimeAxis({
    super.key,
    required this.window,
    required this.plotKey,
    required this.nowX,
    required this.shading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scale = plotTextScaleOf(context);
    final languageTag = context.intlLanguageTag;
    return Padding(
      padding: pagePadding,
      child: PlotRow(
        height: 40 * scale,
        plot: ExcludeSemantics(
          child: CustomPaint(
            key: plotKey,
            painter: _AxisPainter(
              window: window,
              nowX: nowX,
              shading: shading,
              style: theme.textTheme.labelSmall!,
              scaler: TextScaler.linear(scale),
              scheme: theme.colorScheme,
              languageTag: languageTag,
              direction: Directionality.of(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class TimeBackdrop extends StatelessWidget {
  final ValueNotifier<TimeWindow> window;
  final double nowX;
  final Shading? shading;

  const TimeBackdrop({
    super.key,
    required this.window,
    required this.nowX,
    required this.shading,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _BackdropPainter(
          window: window,
          nowX: nowX,
          shading: shading,
          scheme: Theme.of(context).colorScheme,
        ),
      );
}

/// @agent claude-opus-5-6
extension PlottedWindow on TimeWindow {
  double positionOf(double x, double width) => (x - from) / days * width;

  Iterable<Rect> rectsOf(List<DayRange> ranges, Size size) sync* {
    for (final (:first, :last) in ranges) {
      final start = dayX(first);
      final end = dayX(last) + 1;
      if (end <= from || start >= to) continue;
      yield Rect.fromLTRB(
        positionOf(math.max(start, from), size.width),
        0,
        positionOf(math.min(end, to), size.width),
        size.height,
      );
    }
  }
}

/// @agent claude-opus-5-6
abstract class _TimePainter extends CustomPainter {
  final ValueNotifier<TimeWindow> window;
  final double nowX;
  final Shading? shading;
  final ColorScheme scheme;

  _TimePainter({
    required this.window,
    required this.nowX,
    required this.shading,
    required this.scheme,
  }) : super(repaint: window);

  void paintShading(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = scheme.secondaryContainer.withValues(alpha: 0.55);
    final edge = Paint()
      ..color = scheme.secondary.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (final rect
        in window.value.rectsOf(shading?.ranges ?? const [], size)) {
      canvas.drawRect(rect, fill);
      if (rect.left > 0) canvas.drawLine(rect.topLeft, rect.bottomLeft, edge);
      if (rect.right < size.width) {
        canvas.drawLine(rect.topRight, rect.bottomRight, edge);
      }
    }
  }

  void paintNow(Canvas canvas, Size size, {double top = 0}) {
    final x = window.value.positionOf(nowX, size.width);
    if (x < 0 || x > size.width) return;
    final line = Paint()
      ..color = scheme.tertiary
      ..strokeWidth = 1.5;
    for (var y = top; y < size.height; y += 2 * _dashLength) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, math.min(y + _dashLength, size.height)),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_TimePainter oldDelegate) =>
      oldDelegate.window != window ||
      oldDelegate.nowX != nowX ||
      oldDelegate.shading != shading ||
      oldDelegate.scheme != scheme;
}

/// @agent claude-opus-5-6
class _BackdropPainter extends _TimePainter {
  _BackdropPainter({
    required super.window,
    required super.nowX,
    required super.shading,
    required super.scheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    paintShading(canvas, size);
    paintNow(canvas, size);
  }
}

/// @agent claude-opus-5-6
class _AxisPainter extends _TimePainter {
  final TextStyle style;
  final TextScaler scaler;
  final String languageTag;
  final TextDirection direction;

  _AxisPainter({
    required super.window,
    required super.nowX,
    required super.shading,
    required super.scheme,
    required this.style,
    required this.scaler,
    required this.languageTag,
    required this.direction,
  });

  TextPainter _laidOut(String text, Color color, {double? maxWidth}) =>
      TextPainter(
        text: TextSpan(text: text, style: style.copyWith(color: color)),
        textScaler: scaler,
        textDirection: direction,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth ?? double.infinity);

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.height / 2;
    final shown = window.value;
    canvas.save();
    canvas.translate(0, half);
    paintShading(canvas, Size(size.width, half));
    canvas.restore();

    final widest = _laidOut(
      DateFormat.yMMM(languageTag).format(DateTime(2026, 9)),
      scheme.onSurfaceVariant,
    );
    final steps = dateStepsFor(
      shown.days,
      most: math.max(1, size.width / (widest.width + 8)),
    );
    widest.dispose();
    final format = steps.days > 0
        ? DateFormat.MMMd(languageTag)
        : steps.months < 12
            ? DateFormat.yMMM(languageTag)
            : DateFormat.y(languageTag);
    final tick = Paint()..color = scheme.outline;
    for (final date in datesIn(shown, steps)) {
      final x = shown.positionOf(dayX(date), size.width);
      canvas.drawLine(Offset(x, 2), Offset(x, half), tick);
      final text = _laidOut(date.format(format), scheme.onSurfaceVariant);
      if (x + 4 + text.width <= size.width) {
        text.paint(canvas, Offset(x + 4, (half - text.height) / 2));
      }
      text.dispose();
    }

    final now = _laidOut(t.curveNow, scheme.tertiary);
    final nowAt = shown.positionOf(nowX, size.width);
    final showsNow = nowAt >= 0 && nowAt <= size.width;
    final bandEnd = shown
        .rectsOf(shading?.ranges ?? const [], size)
        .map((rect) => rect.right)
        .firstWhereOrNull((end) => end > nowAt && end < nowAt + 4 + now.width);
    final nowRight = (bandEnd ?? nowAt) + 4;
    final nowLeft =
        nowRight + now.width <= size.width ? nowRight : nowAt - 4 - now.width;
    final middle = half + (half - now.height) / 2;
    if (showsNow) {
      paintNow(canvas, size, top: half);
      now.paint(canvas, Offset(nowLeft, middle));
    }

    if (shading case (:final name, :final ranges)) {
      for (final rect in shown.rectsOf(ranges, size)) {
        final right = showsNow && nowLeft < rect.right && nowLeft > rect.left
            ? math.min(nowLeft, nowAt)
            : rect.right;
        final room = right - rect.left - 8;
        if (room < 24) continue;
        final text =
            _laidOut(name, scheme.onSecondaryContainer, maxWidth: room);
        text.paint(canvas, Offset(rect.left + 4, middle));
        text.dispose();
      }
    }
    now.dispose();
  }

  @override
  bool shouldRepaint(_AxisPainter oldDelegate) =>
      super.shouldRepaint(oldDelegate) ||
      oldDelegate.style != style ||
      oldDelegate.scaler != scaler ||
      oldDelegate.languageTag != languageTag;
}
