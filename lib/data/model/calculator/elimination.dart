import 'dart:math' as math;

/// @agent claude-opus-5-6
typedef AmountAt = ({DateTime time, double amount});

/// @agent claude-opus-5-6
double shareLeft(double hours, double halfLifeHours) =>
    math.pow(0.5, hours / halfLifeHours).toDouble();

/// @agent claude-opus-5-6
class Elimination {
  final double halfLifeHours;
  final List<AmountAt> _doses;

  Elimination(this.halfLifeHours, Iterable<AmountAt> doses)
      : _doses = [...doses]..sort((a, b) => a.time.compareTo(b.time));

  AmountAt _later(AmountAt before, DateTime time) => (
        time: time,
        amount: before.amount *
            shareLeft(_hours(time.difference(before.time)), halfLifeHours),
      );

  double leftAt(DateTime time) => between(time, time, samples: 1).last.amount;

  List<AmountAt> between(
    DateTime from,
    DateTime to, {
    required int samples,
  }) {
    if (_doses.isEmpty) return const [];
    var last = (time: _doses.first.time, amount: 0.0);
    final coming = <AmountAt>[];
    for (final dose in _doses) {
      if (dose.time.isAfter(from)) {
        coming.add(dose);
      } else {
        last = _withDose(_later(last, dose.time), dose);
      }
    }
    last = last.time.isAfter(from)
        ? (time: from, amount: 0.0)
        : _later(last, from);

    final points = [last];
    final step = to.difference(from) ~/ samples;
    var next = 0;
    for (var i = 1; i <= samples; i++) {
      final time = i == samples ? to : from.add(step * i);
      while (next < coming.length && !coming[next].time.isAfter(time)) {
        final dose = coming[next++];
        points.add(last = _later(last, dose.time));
        points.add(last = _withDose(last, dose));
      }
      if (time.isAfter(last.time)) points.add(last = _later(last, time));
    }
    return points;
  }

  AmountAt _withDose(AmountAt before, AmountAt dose) =>
      (time: before.time, amount: before.amount + dose.amount);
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
