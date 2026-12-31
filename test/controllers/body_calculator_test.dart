import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/controllers/body_formulas.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';

/// @agent gemini-4-neon
void main() {
  Measurement w(int year, int month, int day, double kg,
          {int hour = 8, int minute = 0, String unit = 'kg'}) =>
      Measurement(
        time: DateTime(year, month, day, hour, minute),
        kind: MeasurementKind.weight,
        value: kg,
        unit: unit,
      );

  group('daily aggregation and calendar day', () {
    test('uses calendar day even before 04:00 logical day start', () {
      logicalDayStartMinutes = 240;
      final lateNight = w(2026, 6, 15, 74.2, hour: 0, minute: 30);
      expect(lateNight.calendarDay, Date(year: 2026, month: 6, day: 15));

      final report = buildBodyReport([lateNight]);
      expect(report.days, hasLength(1));
      expect(report.days.single.date, Date(year: 2026, month: 6, day: 15));
    });

    test('averages multiple weigh-ins on one day and converts lb and in', () {
      final report = buildBodyReport([
        w(2026, 6, 1, 80.0, hour: 7),
        w(2026, 6, 1, WeightUnit.lb.fromKg(82.0), hour: 21, unit: 'lb'),
        Measurement(
          time: DateTime(2026, 6, 1, 7),
          kind: MeasurementKind.fatPct,
          value: 25.0,
          unit: '%',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 7),
          kind: MeasurementKind.bone,
          value: WeightUnit.lb.fromKg(3.0),
          unit: 'lb',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8),
          kind: MeasurementKind.waistWho,
          value: LengthUnit.inch.fromCm(80.0),
          unit: 'in',
        ),
      ]);

      final day = report.days.single;
      expect(day.weighInCount, 2);
      expect(day.weightKg, closeTo(81.0, 1e-6));
      expect(day.fatMassKg, closeTo(81.0 * 0.25, 1e-6));
      expect(day.leanMassKg, closeTo(81.0 * 0.75, 1e-6));
      expect(day.boneKg, closeTo(3.0, 1e-6));
      expect(day.tapeCm[MeasurementKind.waistWho], closeTo(80.0, 1e-6));
    });

    test('keeps muscle in kg/lb separate from muscle in %', () {
      final report = buildBodyReport([
        Measurement(
          time: DateTime(2026, 6, 1, 7),
          kind: MeasurementKind.muscle,
          value: WeightUnit.lb.fromKg(54.0),
          unit: 'lb',
        ),
        Measurement(
          time: DateTime(2026, 6, 1, 8),
          kind: MeasurementKind.muscle,
          value: 72.0,
          unit: '%',
        ),
      ]);

      final day = report.days.single;
      expect(day.muscleKg, closeTo(54.0, 1e-6));
      expect(day.muscleIn(WeightUnit.lb),
          closeTo(WeightUnit.lb.fromKg(54.0), 1e-6));
      expect(day.musclePct, closeTo(72.0, 1e-6));
      expect(report.weeks.single.muscleKg, closeTo(54.0, 1e-6));
      expect(report.weeks.single.musclePct, closeTo(72.0, 1e-6));
    });
  });

  group('EWMA trend weight, deltas, pace and change from peak', () {
    test('handles first value, gaps, 7d/30d deltas, 8w pace and peak', () {
      final start = DateTime(2026, 1, 5);
      final items = <Measurement>[];
      for (var d = 0; d <= 70; d++) {
        final date = start.add(Duration(days: d));
        items.add(w(date.year, date.month, date.day, 90.0 - d * 0.1));
      }
      final report = buildBodyReport(items);
      expect(report.trend, isNotNull);
      expect(report.trend!.delta7dKg, lessThan(-0.5));
      expect(report.trend!.delta30dKg, lessThan(-2.0));
      expect(report.pace8wKgPerWeek, closeTo(-0.7, 0.05));
      expect(report.changeFromPeakKg, closeTo(-7.0, 1e-6));

      final gapReport = buildBodyReport([
        w(2026, 1, 1, 80.0),
        w(2026, 1, 2, 79.0),
        w(2026, 1, 12, 78.0),
      ]);
      expect(gapReport.days[0].trendWeightKg, closeTo(80.0, 1e-9));
      expect(gapReport.days[1].trendWeightKg, closeTo(79.9048374, 1e-6));
      expect(gapReport.days[2].trendWeightKg, closeTo(78.7007505, 1e-6));
      expect(gapReport.trend!.diffRawKg, closeTo(78.0 - 78.7007505, 1e-6));
    });

    test('computes positive 8w pace when gaining weight', () {
      final start = DateTime(2026, 1, 5);
      final items = [
        for (var i = 0; i < 10; i++)
          w(
            start.add(Duration(days: i * 7)).year,
            start.add(Duration(days: i * 7)).month,
            start.add(Duration(days: i * 7)).day,
            60.0 + i * 0.5,
          ),
      ];
      final report = buildBodyReport(items);
      expect(report.pace8wKgPerWeek, closeTo(0.5, 1e-6));
    });

    test('groups weeks by Monday', () {
      final report = buildBodyReport([
        w(2026, 1, 4, 80.0),
        w(2026, 1, 5, 78.0),
        w(2026, 1, 7, 76.0),
      ]);
      expect(report.weeks, hasLength(2));
      expect(report.weeks[0].monday, Date(year: 2025, month: 12, day: 29));
      expect(report.weeks[0].weightKg, closeTo(80.0, 1e-9));
      expect(report.weeks[1].monday, Date(year: 2026, month: 1, day: 5));
      expect(report.weeks[1].weightKg, closeTo(77.0, 1e-9));
    });
  });

  group('loss phases', () {
    test('returns null under 16 weeks or under 4 weeks since peak', () {
      final start = DateTime(2026, 1, 5);
      final shortList = [
        for (var i = 0; i < 15; i++)
          w(
            start.add(Duration(days: i * 7)).year,
            start.add(Duration(days: i * 7)).month,
            start.add(Duration(days: i * 7)).day,
            90.0 - i * 0.5,
          ),
      ];
      expect(buildBodyReport(shortList).phases, isNull);

      final latePeak = [
        for (var i = 0; i < 18; i++)
          w(
            start.add(Duration(days: i * 7)).year,
            start.add(Duration(days: i * 7)).month,
            start.add(Duration(days: i * 7)).day,
            i == 15 ? 95.0 : 90.0 - (i > 15 ? (i - 15) * 0.5 : 0.0),
          ),
      ];
      expect(buildBodyReport(latePeak).phases, isNull);
    });

    test('detects current and previous phases and requires > 5 kg prior loss',
        () {
      final start = DateTime(2025, 1, 6);
      final weightsWithBigPrev = [
        92.0,
        95.0,
        94.0,
        92.5,
        91.0,
        89.5,
        88.0,
        86.5,
        85.0,
        83.5,
        82.0,
        83.0,
        85.0,
        87.0,
        89.0,
        91.0,
        93.0,
        96.0,
        94.5,
        93.0,
        91.5,
        90.0,
        88.5,
        87.0,
        86.0,
        85.0,
      ];
      final bigReport = buildBodyReport([
        for (var i = 0; i < weightsWithBigPrev.length; i++)
          w(
            start.add(Duration(days: i * 7)).year,
            start.add(Duration(days: i * 7)).month,
            start.add(Duration(days: i * 7)).day,
            weightsWithBigPrev[i],
          ),
      ]);
      expect(bigReport.phases, isNotNull);
      expect(bigReport.phases!.current.lossKg, closeTo(11.0, 1e-6));
      expect(bigReport.phases!.previous, isNotNull);
      expect(bigReport.phases!.previous!.lossKg, closeTo(13.0, 1e-6));

      final weightsWithSmallPrev = [
        90.0,
        92.0,
        91.5,
        91.0,
        90.5,
        90.0,
        89.5,
        89.0,
        88.5,
        88.2,
        88.0,
        89.0,
        90.0,
        91.0,
        92.0,
        93.0,
        94.0,
        96.0,
        94.5,
        93.0,
        91.5,
        90.0,
        88.5,
        87.0,
        86.0,
        85.0,
      ];
      final smallReport = buildBodyReport([
        for (var i = 0; i < weightsWithSmallPrev.length; i++)
          w(
            start.add(Duration(days: i * 7)).year,
            start.add(Duration(days: i * 7)).month,
            start.add(Duration(days: i * 7)).day,
            weightsWithSmallPrev[i],
          ),
      ]);
      expect(smallReport.phases, isNotNull);
      expect(smallReport.phases!.previous, isNull);
    });
  });

  group('BMI and WHR', () {
    test('returns null without height and computes weightForBmi', () {
      expect(computeBmi(70.0, null), isNull);
      expect(computeBmi(70.0, 0), isNull);
      expect(computeBmi(70.0, 175.0), closeTo(22.8571428, 1e-6));
      expect(weightForBmi(25.0, 175.0), closeTo(76.5625, 1e-6));
      expect(weightForBmi(25.0, null), isNull);
    });

    test('computes WHR only from waist_who and hip, and computes tape deltas',
        () {
      final report = buildBodyReport([
        Measurement(
          time: DateTime(2026, 5, 1),
          kind: MeasurementKind.waistWho,
          value: 80.0,
          unit: 'cm',
        ),
        Measurement(
          time: DateTime(2026, 5, 1),
          kind: MeasurementKind.hip,
          value: 98.0,
          unit: 'cm',
        ),
        Measurement(
          time: DateTime(2026, 6, 1),
          kind: MeasurementKind.waistWho,
          value: 76.0,
          unit: 'cm',
        ),
        Measurement(
          time: DateTime(2026, 6, 1),
          kind: MeasurementKind.hip,
          value: 100.0,
          unit: 'cm',
        ),
      ]);
      expect(report.tape.whr, closeTo(0.76, 1e-9));
      expect(
          report.tape.deltasCm[MeasurementKind.waistWho], closeTo(-4.0, 1e-9));
      expect(report.tape.deltasCm[MeasurementKind.hip], closeTo(2.0, 1e-9));

      final navelOnly = buildBodyReport([
        Measurement(
          time: DateTime(2026, 6, 1),
          kind: MeasurementKind.waistNavel,
          value: 80.0,
          unit: 'cm',
        ),
        Measurement(
          time: DateTime(2026, 6, 1),
          kind: MeasurementKind.hip,
          value: 100.0,
          unit: 'cm',
        ),
      ]);
      expect(navelOnly.tape.whr, isNull);
    });
  });

  group('goals and milestones', () {
    test('gaining 55 -> 65: before, on the way, reached, and passed', () {
      final before = buildBodyReport(
        [w(2026, 1, 1, 55.0)],
        goalWeightKg: 65.0,
        goalStartKg: 55.0,
        heightCm: 170.0,
      );
      expect(before.goalProgress!.isGaining, isTrue);
      expect(before.goalProgress!.pctDone, closeTo(0.0, 1e-6));
      expect(before.goalProgress!.remainingKg, closeTo(10.0, 1e-6));
      expect(
        before.milestones.map((m) => (m.kind, m.targetKg, m.reached)),
        [
          (MilestoneKind.step, 60.0, false),
          (MilestoneKind.goal, 65.0, false),
        ],
      );

      final mid = buildBodyReport(
        [w(2026, 1, 1, 55.0), w(2026, 2, 1, 60.0)],
        goalWeightKg: 65.0,
        goalStartKg: 55.0,
      );
      expect(mid.goalProgress!.isGaining, isTrue);
      expect(mid.goalProgress!.pctDone, greaterThan(40.0));
      expect(mid.goalProgress!.remainingKg, greaterThan(4.0));
      expect(mid.milestones[0].reached, isTrue);
      expect(mid.milestones[1].reached, isFalse);

      final reached = buildBodyReport(
        [w(2026, 1, 1, 55.0), w(2026, 2, 1, 60.0), w(2026, 4, 1, 65.0)],
        goalWeightKg: 65.0,
        goalStartKg: 55.0,
      );
      expect(reached.milestones.every((m) => m.reached), isTrue);

      final passed = buildBodyReport(
        [
          w(2026, 1, 1, 55.0),
          w(2026, 2, 1, 60.0),
          w(2026, 4, 1, 65.0),
          w(2026, 6, 1, 67.0),
        ],
        goalWeightKg: 65.0,
        goalStartKg: 55.0,
      );
      expect(passed.goalProgress!.isGaining, isTrue);
      expect(passed.goalProgress!.pctDone, closeTo(100.0, 1e-6));
      expect(passed.goalProgress!.remainingKg, closeTo(0.0, 1e-6));
      expect(
        passed.milestones.map((m) => (m.kind, m.targetKg)),
        [(MilestoneKind.step, 60.0), (MilestoneKind.goal, 65.0)],
      );
    });

    test('82 -> 85 gaining omits BMI 25 and downward steps', () {
      final report = buildBodyReport(
        [w(2026, 1, 1, 82.0)],
        goalWeightKg: 85.0,
        goalStartKg: 82.0,
        heightCm: 170.0,
      );
      expect(report.goalProgress!.isGaining, isTrue);
      expect(report.goalProgress!.remainingKg, closeTo(3.0, 1e-6));
      expect(
        report.milestones.map((m) => (m.kind, m.targetKg)),
        [(MilestoneKind.goal, 85.0)],
      );
    });

    test('88 -> 68 losing and passed keeps direction and stops at goal', () {
      final report = buildBodyReport(
        [
          w(2026, 1, 1, 88.0),
          w(2026, 3, 1, 78.0),
          w(2026, 6, 1, 68.0),
          w(2026, 8, 1, 66.0),
        ],
        goalWeightKg: 68.0,
        goalStartKg: 88.0,
        heightCm: 170.0,
      );
      expect(report.goalProgress!.isGaining, isFalse);
      expect(report.goalProgress!.pctDone, closeTo(100.0, 1e-6));
      expect(report.goalProgress!.remainingKg, closeTo(0.0, 1e-6));
      expect(
          report.milestones.any((m) => m.kind == MilestoneKind.bmi25), isTrue);
      expect(report.milestones.any((m) => m.targetKg == 75.0), isTrue);
      expect(report.milestones.any((m) => m.targetKg == 70.0), isTrue);
      expect(report.milestones.last.kind, MilestoneKind.goal);
      expect(report.milestones.last.targetKg, 68.0);
      expect(report.milestones.any((m) => m.targetKg < 68.0), isFalse);
    });

    test('no goal shows only reached steps since highest weight, nothing left',
        () {
      final single = buildBodyReport([w(2026, 1, 1, 75.0)]);
      expect(single.milestones, isEmpty);

      final loss = buildBodyReport(
        [w(2026, 1, 1, 88.0), w(2026, 3, 1, 74.0)],
        heightCm: 172.0,
      );
      expect(loss.milestones, isNotEmpty);
      expect(loss.milestones.every((m) => m.reached), isTrue);
      expect(loss.milestones.every((m) => m.remainingKg == 0.0), isTrue);
      expect(loss.milestones.any((m) => m.targetKg == 80.0), isTrue);
      expect(loss.milestones.any((m) => m.targetKg == 75.0), isTrue);
      expect(loss.milestones.any((m) => m.targetKg == 70.0), isFalse);
    });

    test('goal before first weight and new goal in opposite direction', () {
      final beforeFirst = buildBodyReport(
        [w(2026, 1, 1, 55.0), w(2026, 6, 1, 67.0)],
        goalWeightKg: 65.0,
        goalStartKg: null,
      );
      expect(beforeFirst.goalProgress!.isGaining, isTrue);

      final switched = buildBodyReport(
        [w(2026, 1, 1, 88.0), w(2026, 6, 1, 66.0)],
        goalWeightKg: 72.0,
        goalStartKg: 66.0,
      );
      expect(switched.goalProgress!.isGaining, isTrue);
      expect(switched.goalProgress!.remainingKg, greaterThan(0));
      expect(switched.milestones.last.kind, MilestoneKind.goal);
      expect(switched.milestones.last.targetKg, 72.0);
    });

    test(
        'reviewer edge cases for gaining with spike, old peak, and start==goal',
        () {
      final spike = buildBodyReport(
        [
          w(2026, 1, 1, 60.0),
          w(2026, 3, 1, 70.5),
          w(2026, 4, 1, 68.0),
        ],
        goalWeightKg: 70.0,
        goalStartKg: 60.0,
      );
      expect(spike.goalProgress!.isGaining, isTrue);
      expect(spike.goalProgress!.pctDone, lessThan(100.0));
      expect(spike.goalProgress!.remainingKg, greaterThan(1.0));

      final oldPeak = buildBodyReport(
        [w(2025, 1, 1, 75.0), w(2026, 1, 1, 58.0)],
        goalWeightKg: 65.0,
        goalStartKg: 58.0,
      );
      expect(oldPeak.goalProgress!.isGaining, isTrue);
      expect(oldPeak.goalProgress!.remainingKg, closeTo(7.0, 1e-6));
      expect(oldPeak.goalProgress!.pctDone, closeTo(0.0, 1e-6));

      final equalToFirst = buildBodyReport(
        [w(2026, 1, 1, 70.0), w(2026, 3, 1, 65.0)],
        goalWeightKg: 70.0,
        goalStartKg: null,
      );
      expect(equalToFirst.goalProgress!.isGaining, isTrue);
      expect(equalToFirst.goalProgress!.remainingKg, greaterThan(4.0));
      expect(equalToFirst.goalProgress!.pctDone, lessThan(10.0));
    });

    test('goal wins over BMI 25, lb steps, no 50 kg floor, and later peak wins',
        () {
      final collision = buildBodyReport(
        [w(2026, 1, 1, 88.0), w(2026, 3, 1, 82.0)],
        heightCm: 175.0,
        goalWeightKg: 76.2,
        goalStartKg: 88.0,
      );
      expect(
        collision.milestones.where((m) => m.kind == MilestoneKind.goal),
        hasLength(1),
      );
      expect(
        collision.milestones.where((m) => m.kind == MilestoneKind.bmi25),
        isEmpty,
      );

      final lbReport = buildBodyReport(
        [w(2026, 1, 1, 80.0), w(2026, 3, 1, 74.0)],
        goalWeightKg: 65.0,
        goalStartKg: 80.0,
        weightUnit: WeightUnit.lb,
      );
      expect(
        lbReport.milestones
            .where((m) => m.kind == MilestoneKind.step)
            .map((m) => m.stepValueInUnit),
        [170.0, 160.0, 150.0],
      );

      final smallUser = buildBodyReport(
        [w(2026, 1, 1, 56.0), w(2026, 3, 1, 52.0)],
        goalWeightKg: 45.0,
        goalStartKg: 56.0,
      );
      expect(
        smallUser.milestones.map((m) => (m.kind, m.targetKg)),
        [
          (MilestoneKind.step, 50.0),
          (MilestoneKind.goal, 45.0),
        ],
      );

      final tiedPeak = buildBodyReport(
        [
          w(2026, 1, 1, 90.0),
          w(2026, 1, 15, 84.0),
          w(2026, 2, 1, 90.0),
          w(2026, 2, 15, 87.0),
        ],
        goalWeightKg: 80.0,
        goalStartKg: 90.0,
      );
      expect(tiedPeak.peakDay!.date, Date(year: 2026, month: 2, day: 1));
      final goal80 = tiedPeak.milestones.firstWhere((m) => m.targetKg == 80.0);
      expect(goal80.reached, isFalse);
      expect(tiedPeak.goalProgress!.pctDone, greaterThan(0));
    });

    test('tracks yearly coverage and memoizes report cleanly', () {
      final items = [
        w(2025, 12, 30, 88.0),
        w(2026, 1, 5, 86.0),
        Measurement(
          time: DateTime(2026, 1, 5, 8),
          kind: MeasurementKind.fatPct,
          value: 25.0,
          unit: '%',
        ),
        Measurement(
          time: DateTime(2026, 1, 5, 9),
          kind: MeasurementKind.hip,
          value: 98.0,
          unit: 'cm',
        ),
      ];
      final r1 = cachedBodyReport(items, heightCm: 170.0, goalWeightKg: 70.0);
      final r2 = cachedBodyReport(items, heightCm: 170.0, goalWeightKg: 70.0);
      final r3 = cachedBodyReport(items, heightCm: 172.0, goalWeightKg: 70.0);
      expect(identical(r1, r2), isTrue);
      expect(identical(r1, r3), isFalse);
      expect(r1.yearlyCoverage.first.year, 2026);
      expect(r1.yearlyCoverage.first.weightDays, 1);
      expect(r1.yearlyCoverage.first.scaleDays, 1);
      expect(r1.yearlyCoverage.first.tapeDays, 1);
      expect(r1.yearlyCoverage.last.year, 2025);
    });
  });

  group('US Navy body fat (NHRC 84-11 & 84-29)', () {
    test('matches worked examples for men (NHRC 84-11)', () {
      expect(
        computeNavyMen(heightCm: 180, neckCm: 39, waistNavelCm: 80).bodyFatPct,
        closeTo(11.19, 0.02),
      );
      expect(
        computeNavyMen(heightCm: 177, neckCm: 38, waistNavelCm: 90).bodyFatPct,
        closeTo(20.32, 0.02),
      );
      expect(
        computeNavyMen(heightCm: 175, neckCm: 40, waistNavelCm: 105).bodyFatPct,
        closeTo(29.08, 0.02),
      );
    });

    test('matches worked examples for women (NHRC 84-29)', () {
      expect(
        computeNavyWomen(
          heightCm: 168,
          neckCm: 32,
          waistNarrowestCm: 66,
          hipCm: 92,
        ).bodyFatPct,
        closeTo(20.37, 0.02),
      );
      expect(
        computeNavyWomen(
          heightCm: 165,
          neckCm: 33,
          waistNarrowestCm: 75,
          hipCm: 98,
        ).bodyFatPct,
        closeTo(28.44, 0.02),
      );
      expect(
        computeNavyWomen(
          heightCm: 162,
          neckCm: 35,
          waistNarrowestCm: 90,
          hipCm: 110,
        ).bodyFatPct,
        closeTo(41.13, 0.02),
      );
    });

    test(
        'rejects invalid inputs, non-positive values, and results outside 0-100%',
        () {
      expect(
        computeNavyMen(heightCm: 180, neckCm: 40, waistNavelCm: 38).status,
        NavyStatus.inputError,
      );
      expect(
        computeNavyMen(heightCm: 180, neckCm: -5, waistNavelCm: 80).status,
        NavyStatus.inputError,
      );
      expect(
        computeNavyMen(heightCm: 200, neckCm: 40, waistNavelCm: 42).status,
        NavyStatus.inputError,
      );
      expect(
        computeNavyMen(heightCm: 120, neckCm: 25, waistNavelCm: 5000).status,
        NavyStatus.inputError,
      );
      expect(
        computeNavyWomen(
          heightCm: 165,
          neckCm: 0,
          waistNarrowestCm: 70,
          hipCm: 95,
        ).status,
        NavyStatus.inputError,
      );
      final missing = computeNavyWomen(
        heightCm: null,
        neckCm: 32,
        waistNarrowestCm: 68,
        hipCm: null,
      );
      expect(missing.status, NavyStatus.missingInputs);
      expect(missing.missingHeight, isTrue);
      expect(missing.missingKinds, [MeasurementKind.hip]);
    });

    test('never mixes waist landmarks across formulas', () {
      final report = buildBodyReport(
        [
          Measurement(
            time: DateTime(2026, 6, 1),
            kind: MeasurementKind.neck,
            value: 34.0,
            unit: 'cm',
          ),
          Measurement(
            time: DateTime(2026, 6, 1),
            kind: MeasurementKind.waistWho,
            value: 76.0,
            unit: 'cm',
          ),
          Measurement(
            time: DateTime(2026, 6, 1),
            kind: MeasurementKind.hip,
            value: 98.0,
            unit: 'cm',
          ),
        ],
        heightCm: 170.0,
      );
      expect(report.tape.navy!.men.status, NavyStatus.missingInputs);
      expect(report.tape.navy!.men.missingKinds, [MeasurementKind.waistNavel]);
      expect(report.tape.navy!.women.status, NavyStatus.missingInputs);
      expect(
        report.tape.navy!.women.missingKinds,
        [MeasurementKind.waistNarrowest],
      );
    });
  });

  group('locale formatting', () {
    test('clamps -0.0 and uses locale decimal separator', () {
      expect(WeightUnit.kg.formatSigned(-0.0, 'en'), '0.0 kg');
      expect(WeightUnit.kg.formatSigned(-0.001, 'en'), '0.0 kg');
      expect(LengthUnit.cm.formatSigned(-0.0, 'de'), '0,0 cm');
      expect(WeightUnit.kg.format(74.8, 'de'), '74,8 kg');
      expect(formatDecimal(-0.72, 'de', decimals: 2, signed: true), '-0,72');
    });
  });

  test('one source per day and value counts, never their sum or average', () {
    Measurement of(String source, double value,
            {int day = 2,
            MeasurementKind kind = MeasurementKind.weight,
            String unit = 'kg'}) =>
        Measurement(
          time: DateTime(2026, 6, day, 7),
          kind: kind,
          value: value,
          unit: unit,
          source: source,
        );
    final report = buildBodyReport([
      of('yazio', 80),
      of('scale', 74),
      of('scale', 75),
      of('csv', 90),
      of('yazio', 30, kind: MeasurementKind.fatPct, unit: '%'),
      of('scale', 74, day: 3),
      of('manual', 73, day: 3),
      of('yazio', 72, day: 4),
      of('csv', 71, day: 4),
      of('yazio', 1800, day: 5, kind: MeasurementKind.energy, unit: 'kcal'),
    ]);
    expect([for (final day in report.days) (day.weightKg, day.fatPct)],
        [(74.5, 30.0), (73.0, null), (71.0, null)]);
  });
}
