import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/half_life.dart';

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
  }) =>
      Fact(
        id: 'fact',
        aspect: aspect,
        compounds: compounds,
        halfLife: halfLife,
        routes: routes,
        text: LocalizedText(en: 'Text', de: 'Text'),
        sources: [
          FactSource(
            kind: SourceKind.medicineLabel,
            name: 'Label',
            setId: '5a9ef4ea-c76a-4d34-a604-27c5b505f5a4',
            quote: single,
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
    expect(() => fact(), throwsArgumentError);
  });
}
