import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/time_to_peak.dart';

/// @agent claude-opus-5-6
void main() {
  const range = 'The elimination half-life is approximately 5-6 days in';
  const single = 'has a plasma half-life of 13 hours after injection';
  final fiveToSix = HalfLife(from: 5, to: 6, unit: TimeUnit.days);

  test('hours of a range', () {
    expect(fiveToSix.shortestHours, 120);
    expect(fiveToSix.longestHours, 144);
    expect(HalfLife(from: 1, unit: TimeUnit.weeks).longestHours, 168);
  });

  test('stands in its quote with number and unit', () {
    expect(fiveToSix.isIn(range), isTrue);
    expect(HalfLife(from: 13).isIn(single), isTrue);
    expect(HalfLife(from: 6, unit: TimeUnit.days).isIn(range), isFalse);
    expect(HalfLife(from: 13, unit: TimeUnit.days).isIn(single), isFalse);
    expect(HalfLife(from: 3).isIn(single), isFalse);
    expect(HalfLife(from: 13).isIn('for 13 hours. The half-life'), isFalse);
    expect(HalfLife(from: 5).isIn('half-life of 1.5 hours'), isFalse);
  });

  for (final (name, quote, right, wrong) in [
    (
      'deviation, and a second substance',
      'the mean ±SD elimination half-lives (t 1/2 ) of isotretinoin and '
          '4- oxo -isotretinoin were 21 ± 8.2 hours and 24 ± 5.3 hours, '
          'respectively.',
      HalfLife(from: 21),
      [
        HalfLife(from: 8.2),
        HalfLife(from: 24),
        HalfLife(from: 5.3),
        HalfLife(from: 21, to: 24),
      ],
    ),
    (
      'the last of two phases',
      'declined biphasically with half-lives of 0.8 +/- 0.4 h and 54.0 +/- '
          '26.0 h, respectively.',
      HalfLife(from: 54),
      [HalfLife(from: 0.8), HalfLife(from: 26), HalfLife(from: 0.4)],
    ),
    (
      'number words',
      'The mean serum half-life (t1/2) of pioglitazone and its metabolites '
          '(M-III and M-IV) range from three to seven hours and 16 to 24 '
          'hours, respectively.',
      HalfLife(from: 3, to: 7),
      [HalfLife(from: 3), HalfLife(from: 7), HalfLife(from: 16, to: 24)],
    ),
    (
      'a cell of a table',
      'Mean Standard Deviation Time to Peak Concentration (hours) 31.3 14.6 '
          'Half-life (days) 5.8 2.29',
      HalfLife(from: 5.8, unit: TimeUnit.days),
      [
        HalfLife(from: 2.29, unit: TimeUnit.days),
        HalfLife(from: 31.3),
        HalfLife(from: 14.6, unit: TimeUnit.days),
        HalfLife(from: 5.8),
      ],
    ),
    (
      'h, and another substance in the next sentence',
      'Cagrilintide 0·16-4·5 mg had a half-life of 159-195 h, with a median '
          'tmax of 24-72 h.',
      HalfLife(from: 159, to: 195),
      [HalfLife(from: 24, to: 72), HalfLife(from: 159), HalfLife(from: 195)],
    ),
    (
      'd, and a name with digits',
      'The estimated half-life of CJC-1295 was 5.8-8.1 d.',
      HalfLife(from: 5.8, to: 8.1, unit: TimeUnit.days),
      [
        HalfLife(from: 1295, unit: TimeUnit.days),
        HalfLife(from: 8.1, unit: TimeUnit.days),
      ],
    ),
    (
      'T 1/2 behind other numbers',
      'The mean apparent terminal T 1/2 values in GHD patients receiving a SC '
          'dose of 0.024 mg/kg or 3 IU/m 2 was estimated to be approximately '
          '7 to 10 hr.',
      HalfLife(from: 7, to: 10),
      [HalfLife(from: 3), HalfLife(from: 10)],
    ),
    (
      'a time of something else',
      'With an elimination half-life of approximately 1 week, semaglutide '
          'will be present for about 5 to 7 weeks',
      HalfLife(from: 1, unit: TimeUnit.weeks),
      [HalfLife(from: 5, to: 7, unit: TimeUnit.weeks)],
    ),
    (
      'the time of the measurement',
      'The half-life, measured for 24 hours after 3 days, was 6 hours',
      HalfLife(from: 6),
      [HalfLife(from: 24), HalfLife(from: 3, unit: TimeUnit.days)],
    ),
    (
      'words left out',
      'a half-life of 3 hours […] was seen for 9 hours',
      HalfLife(from: 3),
      [HalfLife(from: 9)],
    ),
    (
      'two groups compared',
      'had a longer half-life than TU in tea seed oil (33.9+/-4.9 vs '
          '20.9+/-6.0 days (mean pm S.E.M.)).',
      HalfLife(from: 20.9, to: 33.9, unit: TimeUnit.days),
      [
        HalfLife(from: 4.9, to: 33.9, unit: TimeUnit.days),
        HalfLife(from: 20.9, unit: TimeUnit.days),
        HalfLife(from: 20.9, to: 33.9),
      ],
    ),
    (
      'a row of a table',
      'T max (hr) 5.6 ± 1.84 8.2 ± 6.43 t 1/2 (hr) 55.13 ± 28.04 28.05 ± '
          '16.87 34.8 ± 11.3 19.6 ± 6.0',
      HalfLife(from: 19.6, to: 28.05),
      [
        HalfLife(from: 16.87),
        HalfLife(from: 6),
        HalfLife(from: 8.2),
        HalfLife(from: 19.6, to: 28.05, unit: TimeUnit.days),
        HalfLife(from: 19.6, to: 30),
        HalfLife(from: 19, to: 28.05),
      ],
    ),
  ]) {
    test('reads $name', () {
      expect(right.isIn(quote), isTrue);
      for (final other in wrong) {
        expect(other.isIn(quote), isFalse,
            reason: '${other.from} to ${other.to} ${other.unit}');
      }
    });
  }

  test('minutes, words left out and a rate are no half-life in hours', () {
    expect(HalfLife(from: 8).isIn('half-life was 8 minutes'), isFalse);
    expect(HalfLife(from: 8).isIn('half-life […] in 8 hours'), isFalse);
    expect(HalfLife(from: 8).isIn('half-life and 8 h/l'), isFalse);
  });

  test('is positive and in order', () {
    for (final make in [
      () => HalfLife(from: 0),
      () => HalfLife(from: -1),
      () => HalfLife(from: double.nan),
      () => HalfLife(from: double.infinity),
      () => HalfLife(from: 6, to: 5),
    ]) {
      expect(make, throwsArgumentError);
    }
  });

  Fact fact({
    List<AdministrationRoute> routes = const [AdministrationRoute.injection],
    FactAspect aspect = FactAspect.halfLife,
    List<String> compounds = const ['liraglutide'],
    HalfLife? halfLife,
    TimeToPeak? timeToPeak,
    String quote = single,
  }) =>
      Fact(
        id: 'fact',
        aspect: aspect,
        compounds: compounds,
        halfLife: halfLife,
        timeToPeak: timeToPeak,
        routes: [for (final route in routes) route.name],
        text: LocalizedText(en: 'Text', de: 'Text'),
        sources: [
          FactSource(
            kind: SourceKind.medicineLabel,
            name: 'Label',
            setId: '5a9ef4ea-c76a-4d34-a604-27c5b505f5a4',
            quote: quote,
            checkedBy: QuoteCheck.openFda,
            checkedOn: DateTime.utc(2026, 12, 31),
          ),
        ],
      );

  test('a fact carries only the half-life of its quote', () {
    expect(fact(halfLife: HalfLife(from: 13)).halfLife!.longestHours, 13);
    expect(() => fact(halfLife: HalfLife(from: 14)), throwsArgumentError);
    expect(() => fact(halfLife: HalfLife(from: 13), aspect: FactAspect.studied),
        throwsArgumentError);
    expect(() => fact(halfLife: HalfLife(from: 13), compounds: const []),
        throwsArgumentError);
    expect(() => fact(halfLife: HalfLife(from: 13), routes: const []),
        throwsArgumentError);
  });

  test('a fact carries only the peak of its quote', () {
    const peak = 'maximum plasma concentrations are reached after 8 to 12 '
        'hours following a single injection in 12 healthy men';
    TimeToPeak eightToTwelve() => TimeToPeak(from: 8, to: 12);

    expect(fact(timeToPeak: eightToTwelve(), quote: peak).timeToPeak!.to, 12);
    expect(() => fact(timeToPeak: eightToTwelve()), throwsArgumentError);
    expect(() => fact(timeToPeak: TimeToPeak(from: 9, to: 12), quote: peak),
        throwsArgumentError);
    expect(
        () => fact(timeToPeak: eightToTwelve(), quote: peak, routes: const []),
        throwsArgumentError);
    expect(
        () => fact(
            timeToPeak: eightToTwelve(),
            quote: peak,
            aspect: FactAspect.studied),
        throwsArgumentError);
    expect(
        () => fact(
            halfLife: HalfLife(from: 13),
            timeToPeak: eightToTwelve(),
            quote: '$single, and $peak'),
        throwsArgumentError);
  });
}
