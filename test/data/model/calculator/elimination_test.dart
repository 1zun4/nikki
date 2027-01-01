import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/calculator/elimination.dart';

/// @agent claude-opus-5-6
void main() {
  final start = DateTime.utc(2026, 6, 1, 8);
  DateTime after(num hours) =>
      start.add(Duration(minutes: (hours * 60).round()));
  AmountAt dose(num hours, double amount) =>
      (time: after(hours), amount: amount);

  test('one dose of 8 mg after none, one, two and five half-lives', () {
    final elimination = Elimination(24, [dose(0, 8)]);

    expect(elimination.leftAt(after(-1)), 0);
    expect(elimination.leftAt(after(0)), 8);
    expect(elimination.leftAt(after(24)), closeTo(4, 1e-12));
    expect(elimination.leftAt(after(48)), closeTo(2, 1e-12));
    expect(elimination.leftAt(after(120)), closeTo(0.25, 1e-12));
  });

  test('weekly doses with a half-life of one week level off at 2 and 1', () {
    final weekly =
        Elimination(168, [for (var i = 0; i < 60; i++) dose(168 * i, 1)]);

    expect(weekly.leftAt(after(0)), 1);
    expect(weekly.leftAt(after(168)), closeTo(1.5, 1e-12));
    expect(weekly.leftAt(after(336)), closeTo(1.75, 1e-12));
    expect(weekly.leftAt(after(168 * 59)), closeTo(2, 1e-12));
    expect(weekly.leftAt(after(168 * 60)), closeTo(1, 1e-12));
  });

  test('a titration adds each dose with its own amount', () {
    final titration = Elimination(
        168, [dose(0, 2.5), dose(168, 2.5), dose(336, 5), dose(504, 5)]);

    expect(titration.leftAt(after(336)), closeTo(6.875, 1e-12));
    expect(titration.leftAt(after(504)), closeTo(8.4375, 1e-12));
  });

  test('two doses in the same minute add up, in any order', () {
    final doses = [dose(24, 1), dose(0, 4), dose(0, 4)];

    expect(Elimination(24, doses).leftAt(after(24)), closeTo(5, 1e-12));
    expect(Elimination(24, doses).leftAt(after(0)), 8);
  });

  test('a curve jumps at a dose and ends at its end', () {
    final points = Elimination(24, [dose(0, 8), dose(24, 2)])
        .between(after(-12), after(48), samples: 5);

    expect(points.first, (time: after(-12), amount: 0.0));
    final atSecond = points.where((it) => it.time == after(24)).toList();
    expect(atSecond.first.amount, closeTo(4, 1e-12));
    expect(atSecond.last.amount, closeTo(6, 1e-12));
    expect(points.last.time, after(48));
    expect(points.last.amount, closeTo(3, 1e-12));
  });

  test('doses before the window count, doses after it do not', () {
    final elimination = Elimination(24, [dose(0, 8), dose(100, 8)]);
    final points = elimination.between(after(24), after(48), samples: 3);

    expect(points.first.amount, closeTo(4, 1e-12));
    expect(points.last.amount, closeTo(2, 1e-12));
    expect(points, hasLength(4));
  });

  test('without doses there is no curve', () {
    expect(Elimination(24, const []).between(after(0), after(1), samples: 3),
        isEmpty);
  });

  test('a repeated dose: 7 days and 7 days', () {
    const weekly = RepeatedDose(halfLifeHours: 168, intervalHours: 168);

    expect(weekly.shareLeftAtNext, 0.5);
    expect(weekly.highest, 2);
    expect(weekly.lowest, 1);
    expect(weekly.highestToLowest, 2);
    expect(weekly.hoursUntilNearlyLevel, 840);
    expect(RepeatedDose.shareOfLevelReached, 0.96875);
  });

  test('a repeated dose: every day with a half-life of 12 hours', () {
    const daily = RepeatedDose(halfLifeHours: 12, intervalHours: 24);

    expect(daily.shareLeftAtNext, 0.25);
    expect(daily.highest, closeTo(4 / 3, 1e-12));
    expect(daily.lowest, closeTo(1 / 3, 1e-12));
    expect(daily.highestToLowest, 4);
    expect(daily.curve.last.hours, 96);
    expect(daily.curve.last.amount, closeTo(0.25 * 85 / 64, 1e-12));
  });

  test('the drawing is the curve of doses of one', () {
    for (final (halfLife, interval) in [
      (168.0, 168.0),
      (5.0, 24.0),
      (1000.0, 24.0),
      (3000.0, 8.0),
    ]) {
      final curve =
          RepeatedDose(halfLifeHours: halfLife, intervalHours: interval).curve;
      final doses = [
        for (var t = 0.0; t < curve.last.hours; t += interval) dose(t, 1),
      ];
      final elimination = Elimination(halfLife, doses);
      expect(curve.length, lessThan(1000));
      for (final (index, point) in curve.indexed) {
        if (index > 0 && point.hours == curve[index - 1].hours) continue;
        final isBefore =
            index + 1 < curve.length && curve[index + 1].hours == point.hours;
        final expected =
            elimination.leftAt(after(point.hours)) - (isBefore ? 1 : 0);
        expect(point.amount, closeTo(expected, 1e-3),
            reason: '$halfLife $interval at ${point.hours}');
      }
    }
  });

  test('times too far apart are not drawn', () {
    expect(const RepeatedDose(halfLifeHours: 1e30, intervalHours: 1).canBeDrawn,
        isFalse);
    expect(const RepeatedDose(halfLifeHours: 1, intervalHours: 1e30).canBeDrawn,
        isTrue);
    expect(
        const RepeatedDose(halfLifeHours: 1, intervalHours: 1e30)
            .curve
            .every((it) => it.amount.isFinite),
        isTrue);
    expect(
        const RepeatedDose(halfLifeHours: 876000, intervalHours: 1)
            .curve
            .length,
        lessThan(1000));
  });

  test('doses in any order, one of them where the curve begins', () {
    final noon = DateTime.utc(2026, 6, 12, 12);
    final elimination = Elimination(24, [
      (time: noon, amount: 1),
      (time: noon.subtract(const Duration(days: 1)), amount: 4),
    ]);
    final points = elimination.between(noon, noon.add(const Duration(days: 1)),
        samples: 1);

    expect(points.map((it) => it.amount),
        [closeTo(3, 1e-12), closeTo(1.5, 1e-12)]);
  });

  test('later doses in any order', () {
    final points = Elimination(24, [dose(48, 1), dose(24, 4)])
        .between(after(0), after(48), samples: 2);

    expect(points.map((it) => it.amount),
        [0, 0, 4, closeTo(2, 1e-12), closeTo(3, 1e-12)]);
  });

  test('the peak lies at the time the source gives', () {
    for (final (halfLife, peak) in [
      (168.0, 48.0),
      (168.0, 1.0),
      (1.4, 2.6),
      (2.65, 4.0),
      (192.0, 71.7),
      (5.5, 1.3),
      (2.0, 2.0),
    ]) {
      final elimination =
          Elimination(halfLife, [dose(0, 1)], timeToPeakHours: peak);
      final highest = elimination.leftAt(after(peak));

      for (final step in [-0.5, -0.1, -0.01, 0.01, 0.1, 0.5]) {
        expect(elimination.leftAt(after(peak + step)), lessThan(highest),
            reason: '$halfLife $peak $step');
      }
      expect(highest, lessThan(1));
      expect(highest, greaterThan(0));
    }
  });

  test('a rising dose keeps the area under the curve', () {
    for (final (halfLife, peak) in [
      (168.0, 48.0),
      (13.0, 10.0),
      (1.4, 2.6),
      (192.0, 71.7),
    ]) {
      final rising = Elimination(halfLife, [dose(0, 1)], timeToPeakHours: peak);
      final jumping = Elimination(halfLife, [dose(0, 1)]);
      var areaOfRising = 0.0;
      var areaOfJumping = 0.0;
      const step = 0.002;
      for (var hours = 0.0; hours < halfLife * 30; hours += step) {
        areaOfRising += rising.leftAt(after(hours)) * step;
        areaOfJumping += jumping.leftAt(after(hours)) * step;
      }

      expect(areaOfRising / areaOfJumping, closeTo(1, 1e-3),
          reason: '$halfLife $peak');
    }
  });

  test('a dose long ago is still a number', () {
    for (final (halfLife, peak) in [
      (1.4, 2.6),
      (1.4, 26.0),
      (168.0, 48.0),
      (2.7, 1.0),
      (13.0, 10.0),
    ]) {
      final rising = Elimination(halfLife, [dose(0, 1)], timeToPeakHours: peak);
      for (final hours in [72.0, 720.0, 8760.0, 26280.0]) {
        final left = rising.leftAt(after(hours));
        expect(left.isFinite, isTrue, reason: '$halfLife $peak after $hours');
        expect(left, greaterThanOrEqualTo(0),
            reason: '$halfLife $peak after $hours');
        expect(left, lessThanOrEqualTo(1), reason: '$halfLife $peak $hours');
      }
    }
  });

  test('an absorption of no time is the jump of before', () {
    final jumping = Elimination(24, [dose(0, 8)]);
    final rising = Elimination(24, [dose(0, 8)], timeToPeakHours: 1e-9);

    for (final hours in [0.5, 1, 24, 48, 120]) {
      expect(rising.leftAt(after(hours)),
          closeTo(jumping.leftAt(after(hours)), 1e-6),
          reason: '$hours');
    }
    expect(rising.leftAt(after(0)), 0);

    final none = Elimination(24, [dose(0, 8)], timeToPeakHours: 0);
    for (final hours in [0.5, 1, 24, 48, 120]) {
      expect(none.leftAt(after(hours)), jumping.leftAt(after(hours)),
          reason: '$hours');
    }
  });

  test('rising doses add up', () {
    final one = Elimination(168, [dose(0, 0.25)], timeToPeakHours: 48);
    final two =
        Elimination(168, [dose(0, 0.25), dose(168, 0.25)], timeToPeakHours: 48);

    for (final hours in [0, 24, 48, 168, 216, 336]) {
      expect(
        two.leftAt(after(hours)),
        closeTo(
          one.leftAt(after(hours)) + one.leftAt(after(hours - 168)),
          1e-12,
        ),
        reason: '$hours',
      );
    }
  });

  test('a dose in the future counts from its own moment', () {
    final elimination =
        Elimination(24, [dose(0, 1), dose(48, 1)], timeToPeakHours: 6);
    final points = elimination.between(after(0), after(96), samples: 96);

    expect(
        elimination.leftAt(after(47.9)),
        closeTo(
            Elimination(24, [dose(0, 1)], timeToPeakHours: 6)
                .leftAt(after(47.9)),
            1e-12));
    expect(points.first.amount, 0);
    expect(points.any((it) => it.time == after(48)), isTrue);
    expect(points.map((it) => it.time).toSet().length, points.length);
  });

  test('a rising curve counts the hours of the clock change', () {
    final taken = DateTime(2026, 10, 25, 1);
    final before = DateTime(2026, 10, 25, 2);
    final after = DateTime(2026, 10, 25, 3);
    final elimination =
        Elimination(24, [(time: taken, amount: 1)], timeToPeakHours: 6);

    expect(after.difference(before), const Duration(hours: 2));
    expect(
      elimination.leftAt(after),
      closeTo(
        Elimination(24, [(time: DateTime.utc(2026), amount: 1)],
                timeToPeakHours: 6)
            .leftAt(DateTime.utc(2026).add(const Duration(hours: 3))),
        1e-12,
      ),
    );
    final points = elimination.between(taken, after, samples: 3);
    expect(points.first.amount, 0);
    expect(points.last.amount, closeTo(elimination.leftAt(after), 1e-12));
    for (final (index, point) in points.indexed) {
      if (index == 0) continue;
      expect(point.amount, greaterThan(points[index - 1].amount),
          reason: '$index');
    }
  });

  test('a rising curve is sampled without the jump of a dose', () {
    final rising =
        Elimination(24, [dose(0, 1), dose(12, 1)], timeToPeakHours: 6)
            .between(after(0), after(24), samples: 24);
    final jumping = Elimination(24, [dose(0, 1), dose(12, 1)])
        .between(after(0), after(24), samples: 24);

    expect(rising.where((it) => it.time == after(12)).length, 1);
    expect(jumping.where((it) => it.time == after(12)).length, 2);
  });
}
