import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/night_sky.dart';

const _columns = 8;
const _rows = 4;

/// @agent claude-opus-5-6
Offset placeOf(Date date) {
  var seed = date.year * 12 + date.month;
  int next(int below) {
    seed = seed * 48271 % 2147483647;
    return seed % below;
  }

  final cells = List.generate(_columns * _rows, (it) => it);
  for (var i = cells.length - 1; i > 0; i--) {
    cells.swap(i, next(i + 1));
  }
  final cell = cells[date.day - 1];
  seed += date.day;
  next(1);
  return Offset(
    (cell % _columns + 0.2 + next(601) / 1000) / _columns,
    (cell ~/ _columns + 0.2 + next(601) / 1000) / _rows,
  );
}

/// @agent claude-opus-5-6
@immutable
class SkyColors {
  final Color night;
  final Color star;
  final Color text;

  SkyColors.of(ColorScheme scheme)
      : night = switch (scheme.brightness) {
          Brightness.light => scheme.inverseSurface,
          Brightness.dark => scheme.surfaceContainerLowest,
        },
        star = switch (scheme.brightness) {
          Brightness.light => scheme.inversePrimary,
          Brightness.dark => scheme.primary,
        },
        text = switch (scheme.brightness) {
          Brightness.light => scheme.onInverseSurface,
          Brightness.dark => scheme.onSurfaceVariant,
        };

  @override
  bool operator ==(Object other) =>
      other is SkyColors &&
      other.night == night &&
      other.star == star &&
      other.text == text;

  @override
  int get hashCode => Object.hash(night, star, text);
}

/// @agent claude-opus-5-6
class MonthSky extends StatelessWidget {
  static const height = 176.0;

  final List<Star> stars;
  final Date? selected;
  final String Function(Star star) labelOf;
  final ValueChanged<Star> onSelected;

  const MonthSky({
    super.key,
    required this.stars,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final places = [for (final star in stars) placeOf(star.date)];
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, height);
        return GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            double distanceTo(int index) =>
                (_scaled(places[index], size) - details.localPosition).distance;
            final nearest = minBy(
              Iterable<int>.generate(stars.length),
              distanceTo,
            );
            if (nearest != null && distanceTo(nearest) <= 32) {
              onSelected(stars[nearest]);
            }
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: MonthSkyPainter(
                stars: stars,
                places: places,
                selected: selected,
                colors: SkyColors.of(Theme.of(context).colorScheme),
                labelOf: labelOf,
                onSelected: onSelected,
                textDirection: Directionality.of(context),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// @agent claude-opus-5-6
Offset _scaled(Offset place, Size size) =>
    Offset(place.dx * size.width, place.dy * size.height);

/// @agent claude-opus-5-6
Rect _cellAround(Offset place, Size size) {
  final cell = Size(size.width / _columns, size.height / _rows);
  return Offset(
        (place.dx * _columns).floor() * cell.width,
        (place.dy * _rows).floor() * cell.height,
      ) &
      cell;
}

/// @agent claude-opus-5-6
class MonthSkyPainter extends CustomPainter {
  final List<Star> stars;
  final List<Offset> places;
  final Date? selected;
  final SkyColors colors;
  final String Function(Star star) labelOf;
  final ValueChanged<Star> onSelected;
  final TextDirection textDirection;

  const MonthSkyPainter({
    required this.stars,
    required this.places,
    required this.selected,
    required this.colors,
    required this.labelOf,
    required this.onSelected,
    required this.textDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final (index, star) in stars.indexed) {
      _paintStar(canvas, _scaled(places[index], size), star);
    }
  }

  void _paintStar(Canvas canvas, Offset center, Star star) {
    final brightness = star.brightness;
    final radius = 1.8 + 2.7 * brightness;
    final paint = Paint();
    Color shade(double alpha) => colors.star.withValues(alpha: alpha);

    canvas
      ..drawCircle(
          center, radius * 2.6, paint..color = shade(0.14 * brightness))
      ..drawCircle(
          center, radius * 1.7, paint..color = shade(0.22 * brightness))
      ..drawCircle(
          center, radius, paint..color = shade(0.65 + 0.35 * brightness));
    if (star.run >= 30) {
      final ray = Paint()
        ..color = shade(0.8)
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round;
      final reach = radius * 2.6;
      canvas
        ..drawLine(center - Offset(reach, 0), center + Offset(reach, 0), ray)
        ..drawLine(center - Offset(0, reach), center + Offset(0, reach), ray);
    }
    if (star.date == selected) {
      canvas.drawCircle(
        center,
        16,
        Paint()
          ..color = colors.text
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(MonthSkyPainter oldDelegate) =>
      !const ListEquality<Star>().equals(oldDelegate.stars, stars) ||
      oldDelegate.selected != selected ||
      oldDelegate.colors != colors;

  @override
  bool shouldRebuildSemantics(MonthSkyPainter oldDelegate) => true;

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) => [
        for (final (index, star) in stars.indexed)
          CustomPainterSemantics(
            key: ValueKey(star.date),
            rect: _cellAround(places[index], size),
            properties: SemanticsProperties(
              label: labelOf(star),
              button: true,
              selected: star.date == selected,
              sortKey: OrdinalSortKey(star.date.day.toDouble()),
              textDirection: textDirection,
              onTap: () => onSelected(star),
            ),
          ),
      ];
}
