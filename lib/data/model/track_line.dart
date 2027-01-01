import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:mona/data/model/lab_result.dart';

/// @agent claude-opus-5-6
typedef TrackPoint = ({double x, double y, LabBound bound});

/// @agent claude-opus-5-6
class TrackLine {
  final List<List<TrackPoint>> _pieces;
  final Map<double, List<List<TrackPoint>>> _thinned = {};

  TrackLine(Iterable<TrackPoint> points, {double longestGap = double.infinity})
      : _pieces = points
            .splitBetween((a, b) =>
                b.x - a.x > longestGap ||
                a.bound != LabBound.exact ||
                b.bound != LabBound.exact)
            .toList();

  bool get hasBounds => _pieces
      .any((piece) => piece.any((point) => point.bound != LabBound.exact));

  List<List<TrackPoint>> between(
    double from,
    double to, {
    required double daysPerPoint,
  }) {
    final pieces = _thinnedTo(daysPerPoint);
    final first = _firstFrom(pieces, from, (piece) => piece.last.x);
    return [
      for (final piece
          in pieces.skip(first).takeWhile((it) => it.first.x <= to))
        piece.sublist(
          math.max(0, _firstFrom(piece, from, (it) => it.x) - 1),
          math.min(
            piece.length,
            _firstFrom(piece, to, (it) => it.x) + 1,
          ),
        ),
    ];
  }

  List<List<TrackPoint>> _thinnedTo(double daysPerPoint) {
    final size =
        math.pow(2, (math.log(daysPerPoint) / math.ln2).floor()).toDouble();
    return _thinned[size] ??= [
      for (final piece in _pieces)
        if (piece.length <= 4)
          piece
        else ...[
          _thinnedPiece(piece, size),
        ],
    ];
  }

  static List<TrackPoint> _thinnedPiece(List<TrackPoint> piece, double size) =>
      [
        piece.first,
        for (final near in piece
            .sublist(1, piece.length - 1)
            .splitBetween((a, b) => a.x ~/ size != b.x ~/ size))
          ..._extremesOf(near),
        piece.last,
      ];

  static List<TrackPoint> _extremesOf(List<TrackPoint> points) {
    if (points.length < 3) return points;
    final lowest = minBy(points, (it) => it.y)!;
    final highest = maxBy(points, (it) => it.y)!;
    if (lowest.y == highest.y) return [points.first, points.last];
    return lowest.x <= highest.x ? [lowest, highest] : [highest, lowest];
  }

  static int _firstFrom<T>(
    List<T> items,
    double x,
    double Function(T item) xOf,
  ) {
    var low = 0;
    var high = items.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (xOf(items[middle]) < x) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }
}
