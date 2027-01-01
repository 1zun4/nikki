import 'dart:math' as math;

/// @agent claude-opus-5-6
typedef AmountAt = ({DateTime time, double amount});

/// @agent claude-opus-5-6
double shareLeft(double hours, double halfLifeHours) =>
    math.pow(0.5, hours / halfLifeHours).toDouble();

/// @agent claude-opus-5-6
class Absorption {
  final double halfLifeHours;
  final double timeToPeakHours;

  Absorption({required this.halfLifeHours, required this.timeToPeakHours});

  late final double eliminationRate = math.ln2 / halfLifeHours;

  late final double absorptionRate = eliminationRate *
      math.exp(_logRatioFor(timeToPeakHours * eliminationRate));

  double shareAt(double hours) {
    if (hours <= 0) return 0;
    if (!absorptionRate.isFinite || absorptionRate <= 0) {
      return shareLeft(hours, halfLifeHours);
    }
    final spread = (absorptionRate - eliminationRate).abs();
    final slower = math.min(absorptionRate, eliminationRate);
    final grown = spread * hours;
    final rising = grown == 0 ? 1.0 : -_expMinusOne(-grown) / grown;
    return absorptionRate * math.exp(-slower * hours) * hours * rising;
  }
}

double _logRatioFor(double peakTimesRate) {
  if (!peakTimesRate.isFinite || peakTimesRate <= 0) return double.infinity;
  double share(double logRatio) =>
      logRatio == 0 ? 1 : logRatio / _expMinusOne(logRatio);
  var low = peakTimesRate < 1 ? 0.0 : -1.0;
  var high = peakTimesRate < 1 ? 1.0 : 0.0;
  while (share(high) > peakTimesRate) {
    low = high;
    high *= 2;
    if (high > 700) return double.infinity;
  }
  while (share(low) < peakTimesRate) {
    high = low;
    low *= 2;
    if (low < -700) return double.negativeInfinity;
  }
  for (var step = 0; step < 200; step++) {
    final middle = (low + high) / 2;
    if (middle == low || middle == high) break;
    if (share(middle) > peakTimesRate) {
      low = middle;
    } else {
      high = middle;
    }
  }
  return (low + high) / 2;
}

double _expMinusOne(double value) {
  if (value.abs() >= 1e-5) return math.exp(value) - 1;
  return value * (1 + value / 2 * (1 + value / 3 * (1 + value / 4)));
}

/// @agent claude-opus-5-6
class Elimination {
  final double halfLifeHours;
  final Absorption? absorption;
  final List<AmountAt> _doses;

  Elimination(
    this.halfLifeHours,
    Iterable<AmountAt> doses, {
    double? timeToPeakHours,
  })  : absorption = timeToPeakHours == null
            ? null
            : Absorption(
                halfLifeHours: halfLifeHours,
                timeToPeakHours: timeToPeakHours,
              ),
        _doses = [...doses]..sort((a, b) => a.time.compareTo(b.time));

  bool get rises => absorption != null;

  double _shareAfter(double hours) =>
      absorption?.shareAt(hours) ?? shareLeft(hours, halfLifeHours);

  double _amountAt(DateTime time, {required bool withDosesNow}) {
    var amount = 0.0;
    for (final dose in _doses) {
      if (withDosesNow ? dose.time.isAfter(time) : !dose.time.isBefore(time)) {
        break;
      }
      amount += dose.amount * _shareAfter(_hours(time.difference(dose.time)));
    }
    return amount;
  }

  double leftAt(DateTime time) => _amountAt(time, withDosesNow: true);

  AmountAt _at(DateTime time) => (time: time, amount: leftAt(time));

  List<AmountAt> between(
    DateTime from,
    DateTime to, {
    required int samples,
  }) {
    if (_doses.isEmpty) return const [];
    final coming = [
      for (final dose in _doses)
        if (dose.time.isAfter(from)) dose,
    ];
    final points = [_at(from)];
    final step = to.difference(from) ~/ samples;
    var next = 0;
    for (var i = 1; i <= samples; i++) {
      final time = i == samples ? to : from.add(step * i);
      while (next < coming.length && !coming[next].time.isAfter(time)) {
        final at = coming[next++].time;
        if (rises) {
          if (at.isAfter(points.last.time)) points.add(_at(at));
        } else {
          points.add((time: at, amount: _amountAt(at, withDosesNow: false)));
          points.add(_at(at));
        }
      }
      if (time.isAfter(points.last.time)) points.add(_at(time));
    }
    return points;
  }
}

double _hours(Duration duration) =>
    duration.inMicroseconds / Duration.microsecondsPerHour;

/// @agent claude-opus-5-6
class RepeatedDose {
  static const countedHalfLives = 5;
  static const _drawnDoses = 200;
  static const _samples = 300;

  final double halfLifeHours;
  final double intervalHours;

  const RepeatedDose({
    required this.halfLifeHours,
    required this.intervalHours,
  });

  double get shareLeftAtNext => shareLeft(intervalHours, halfLifeHours);

  double get highest => 1 / (1 - shareLeftAtNext);

  double get lowest => highest * shareLeftAtNext;

  double get highestToLowest => 1 / shareLeftAtNext;

  double get hoursUntilNearlyLevel => halfLifeHours * countedHalfLives;

  static double get shareOfLevelReached =>
      1 - shareLeft(countedHalfLives.toDouble(), 1);

  bool get canBeDrawn => highest.isFinite && _drawnHours / intervalHours < 1e9;

  double get _drawnHours =>
      math.max(hoursUntilNearlyLevel * 1.5, intervalHours * 4);

  double _leftAfter(int doses, double sinceLast) =>
      highest *
      (1 - shareLeft(doses * intervalHours, halfLifeHours)) *
      shareLeft(sinceLast, halfLifeHours);

  List<({double hours, double amount})> get curve {
    final count = _drawnHours ~/ intervalHours;
    final stride = math.max(1, (count / _drawnDoses).ceil());
    final samples = math.max(1, _samples ~/ math.min(count, _drawnDoses));
    return [
      for (var dose = 0; dose < count; dose += stride) ...[
        if (dose > 0)
          (
            hours: dose * intervalHours,
            amount: _leftAfter(dose, intervalHours),
          ),
        (hours: dose * intervalHours, amount: _leftAfter(dose + 1, 0)),
        if (stride == 1)
          for (var i = 1; i <= samples; i++)
            (
              hours: (dose + i / (samples + 1)) * intervalHours,
              amount: _leftAfter(dose + 1, intervalHours * i / (samples + 1)),
            ),
      ],
      (hours: count * intervalHours, amount: _leftAfter(count, intervalHours)),
    ];
  }
}
