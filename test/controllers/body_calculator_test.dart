import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';

/// @agent gemini-4-neon
void main() {
  Measurement weight(DateTime time, double value, {String unit = 'kg'}) =>
      Measurement(
        time: time,
        kind: MeasurementKind.weight,
        value: value,
        unit: unit,
      );

  group('calendar day and daily average', () {
    tearDown(() => logicalDayStartMinutes = 240);

    test('weigh-in at 00:30 uses calendar day, not logical day', () {
      logicalDayStartMinutes = 240;
      final localEarly = weight(DateTime(2026, 6, 15, 0, 30), 74.2);
      final utcEarly = weight(DateTime.utc(2026, 6, 14, 22, 30), 74.4);

      expect(localEarly.calendarDay, Date(year: 2026, month: 6, day: 15));
      expect(utcEarly.calendarDay, Date(year: 2026, month: 6, day: 15));

      final report = buildBodyReport([localEarly, utcEarly]);
      expect(report.days, hasLength(1));
      expect(report.days.single.date, Date(year: 2026, month: 6, day: 15));
      expect(report.days.single.weightKg, closeTo(74.3, 1e-9));
      expect(report.days.single.weighInCount, 2);
    });

    test('averages several weigh-ins on one day across kg and lb', () {
      final report = buildBodyReport([
        weight(DateTime(2026, 6, 10, 7, 0), 80.0, unit: 'kg'),
        weight(DateTime(2026, 6, 10, 19, 30), 178.5744, unit: 'lb'),
      ]);

      expect(report.days, hasLength(1));
      expect(report.days.single.weightKg, closeTo(80.5, 1e-3));
      expect(report.days.single.weighInCount, 2);
    });
  });

  group('unit conversions', () {
    test('converts kg and lb cleanly', () {
      expect(WeightUnit.lb.toKg(176.3698), closeTo(80.0, 1e-3));
      expect(WeightUnit.lb.fromKg(80.0), closeTo(176.3698, 1e-3));
      expect(WeightUnit.kg.toKg(72.5), 72.5);
    });

    test('converts cm and inches cleanly', () {
      expect(LengthUnit.inch.toCm(70.0), closeTo(177.8, 1e-6));
      expect(LengthUnit.inch.fromCm(177.8), closeTo(70.0, 1e-6));
      expect(LengthUnit.cm.toCm(170.0), 170.0);
    });
  });

  group('EWMA trend weight', () {
    test('computes trend across gaps matching exponential formula', () {
      final d0 = DateTime(2026, 5, 1, 8, 0);
      final d1 = DateTime(2026, 5, 2, 8, 0);
      final d6 = DateTime(2026, 5, 7, 8, 0);
      final d20 = DateTime(2026, 5, 21, 8, 0);

      final report = buildBodyReport([
        weight(d0, 80.0),
        weight(d1, 79.0),
        weight(d6, 77.0),
        weight(d20, 75.0),
      ]);

      final t0 = 80.0;
      final t1 = t0 + (1.0 - math.exp(-1.0 / 10.0)) * (79.0 - t0);
      final t6 = t1 + (1.0 - math.exp(-5.0 / 10.0)) * (77.0 - t1);
      final t20 = t6 + (1.0 - math.exp(-14.0 / 10.0)) * (75.0 - t6);

      expect(report.days[0].trendWeightKg, closeTo(t0, 1e-9));
      expect(report.days[1].trendWeightKg, closeTo(t1, 1e-9));
      expect(report.days[2].trendWeightKg, closeTo(t6, 1e-9));
      expect(report.days[3].trendWeightKg, closeTo(t20, 1e-9));
      expect(report.trend!.rawKg, 75.0);
      expect(report.trend!.diffRawKg, closeTo(75.0 - t20, 1e-9));
      expect(report.trend!.delta7dKg, closeTo(t20 - t6, 1e-9));
    });
  });

  group('phases of loss', () {
    test('returns null with fewer than 16 weighted weeks', () {
      final start = DateTime(2026, 1, 5, 8, 0);
      final items = [
        for (var w = 0; w < 15; w++)
          weight(start.add(Duration(days: w * 7)), 90.0 - w * 0.5),
      ];
      expect(buildBodyReport(items).phases, isNull);
    });

    test('compares current and previous phases against hand-worked values', () {
      final start = DateTime(2025, 1, 6, 8, 0);
      final weeklyWeights = <double>[
        93.0,
        94.0,
        95.0,
        94.0,
        93.0,
        92.0,
        91.0,
        90.0,
        89.0,
        88.0,
        87.0,
        88.0,
        89.0,
        90.0,
        91.0,
        92.0,
        93.5,
        95.0,
        96.0,
        95.0,
        94.0,
        93.0,
        92.0,
        91.0,
        90.0,
        89.0,
      ];
      final items = [
        for (var w = 0; w < weeklyWeights.length; w++)
          weight(start.add(Duration(days: w * 7)), weeklyWeights[w]),
      ];

      final phases = buildBodyReport(items).phases;
      expect(phases, isNotNull);

      expect(phases!.current.weeks, 7);
      expect(phases.current.lossKg, closeTo(7.0, 1e-9));
      expect(phases.current.start, Date(year: 2025, month: 5, day: 12));
      expect(phases.current.end, Date(year: 2025, month: 6, day: 30));
      expect(phases.current.series.first.lossKg, closeTo(0.0, 1e-9));
      expect(phases.current.series.last.lossKg, closeTo(7.0, 1e-9));

      expect(phases.previous, isNotNull);
      expect(phases.previous!.weeks, 8);
      expect(phases.previous!.lossKg, closeTo(8.0, 1e-9));
      expect(phases.previous!.start, Date(year: 2025, month: 1, day: 20));
      expect(phases.previous!.end, Date(year: 2025, month: 3, day: 17));
    });
  });

  group('BMI, WHR, milestones and yearly coverage', () {
    test('computes BMI only when height is set', () {
      expect(computeBmi(72.0, null), isNull);
      expect(computeBmi(72.0, 0), isNull);
      expect(computeBmi(72.0, 175.0), closeTo(23.5102, 1e-4));
    });

    test('computes WHR strictly from waist_who and hip', () {
      final date = DateTime(2026, 6, 1, 12, 0);
      final wrongWaistReport = buildBodyReport([
        Measurement(
          time: date,
          kind: MeasurementKind.waistNavel,
          value: 84,
          unit: 'cm',
        ),
        Measurement(
          time: date,
          kind: MeasurementKind.waistNarrowest,
          value: 74,
          unit: 'cm',
        ),
        Measurement(
          time: date,
          kind: MeasurementKind.hip,
          value: 100,
          unit: 'cm',
        ),
      ]);
      expect(wrongWaistReport.tape.whr, isNull);

      final whoReport = buildBodyReport([
        Measurement(
          time: date,
          kind: MeasurementKind.waistWho,
          value: 80,
          unit: 'cm',
        ),
        Measurement(
          time: date,
          kind: MeasurementKind.hip,
          value: 100,
          unit: 'cm',
        ),
      ]);
      expect(whoReport.tape.whr, closeTo(0.80, 1e-9));
    });

    test('tracks milestones, goal progress, and yearly coverage', () {
      final report = buildBodyReport(
        [
          weight(DateTime(2025, 12, 1, 8, 0), 92.0),
          weight(DateTime(2026, 2, 1, 8, 0), 85.0),
          Measurement(
            time: DateTime(2026, 2, 1, 8, 0),
            kind: MeasurementKind.fatPct,
            value: 28.0,
            unit: '%',
          ),
          weight(DateTime(2026, 5, 1, 8, 0), 78.0),
          Measurement(
            time: DateTime(2026, 5, 1, 12, 0),
            kind: MeasurementKind.hip,
            value: 98.0,
            unit: 'cm',
          ),
        ],
        heightCm: 175.0,
        goalWeightKg: 70.0,
      );

      expect(report.goalProgress, isNotNull);
      expect(report.goalProgress!.goalKg, 70.0);
      expect(report.goalProgress!.startKg, 92.0);
      expect(report.goalProgress!.bmiAtGoal, closeTo(22.86, 1e-2));

      final reached90 = report.milestones.firstWhere(
          (m) => m.kind == MilestoneKind.step && m.targetKg == 90.0);
      expect(reached90.reached, isTrue);
      expect(reached90.reachedDate, Date(year: 2026, month: 2, day: 1));

      final goalMilestone =
          report.milestones.firstWhere((m) => m.kind == MilestoneKind.goal);
      expect(goalMilestone.reached, isFalse);
      expect(goalMilestone.remainingKg, closeTo(8.0, 1e-9));

      expect(report.yearlyCoverage, hasLength(2));
      expect(report.yearlyCoverage[0].year, 2026);
      expect(report.yearlyCoverage[0].weightDays, 2);
      expect(report.yearlyCoverage[0].scaleDays, 1);
      expect(report.yearlyCoverage[0].tapeDays, 1);
      expect(report.yearlyCoverage[1].year, 2025);
      expect(report.yearlyCoverage[1].weightDays, 1);
    });
  });

  group('US Navy body fat (NHRC 84-11 & 84-29)', () {
    test('matches worked examples for men (NHRC 84-11)', () {
      expect(
        computeNavyMen(heightCm: 180, neckCm: 39, waistNavelCm: 80).bodyFatPct,
        closeTo(11.19, 0.01),
      );
      expect(
        computeNavyMen(heightCm: 177, neckCm: 38, waistNavelCm: 90).bodyFatPct,
        closeTo(20.32, 0.01),
      );
      expect(
        computeNavyMen(heightCm: 175, neckCm: 40, waistNavelCm: 105).bodyFatPct,
        closeTo(29.08, 0.01),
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
        closeTo(20.37, 0.01),
      );
      expect(
        computeNavyWomen(
          heightCm: 165,
          neckCm: 33,
          waistNarrowestCm: 75,
          hipCm: 98,
        ).bodyFatPct,
        closeTo(28.44, 0.01),
      );
      expect(
        computeNavyWomen(
          heightCm: 162,
          neckCm: 35,
          waistNarrowestCm: 90,
          hipCm: 110,
        ).bodyFatPct,
        closeTo(41.13, 0.01),
      );
    });

    test('rejects invalid inputs and results outside 0-100%', () {
      final negative =
          computeNavyMen(heightCm: 180, neckCm: 39, waistNavelCm: 39.01);
      expect(negative.status, NavyStatus.inputError);
      expect(negative.bodyFatPct, isNull);

      final inverted =
          computeNavyMen(heightCm: 180, neckCm: 40, waistNavelCm: 38);
      expect(inverted.status, NavyStatus.inputError);
      expect(inverted.bodyFatPct, isNull);

      final overHundred = computeNavyWomen(
        heightCm: 150,
        neckCm: 25,
        waistNarrowestCm: 250,
        hipCm: 250,
      );
      expect(overHundred.status, NavyStatus.inputError);
      expect(overHundred.bodyFatPct, isNull);
    });

    test('never mixes waist landmarks across formulas', () {
      final d = DateTime(2026, 6, 1, 12, 0);
      final report = buildBodyReport(
        [
          Measurement(
              time: d, kind: MeasurementKind.neck, value: 35, unit: 'cm'),
          Measurement(
              time: d, kind: MeasurementKind.waistWho, value: 78, unit: 'cm'),
          Measurement(
              time: d, kind: MeasurementKind.hip, value: 98, unit: 'cm'),
        ],
        heightCm: 170,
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
}
