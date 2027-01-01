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
}
