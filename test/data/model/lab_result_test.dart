import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/lab_marker.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

LabResult _result({
  String marker = 'ferritin',
  LabBound bound = LabBound.exact,
  String value = '5.0',
  String unit = 'µg/L',
  String? referenceRange,
}) =>
    LabResult(
      id: 1,
      marker: marker,
      bound: bound,
      value: value,
      unit: unit,
      referenceRange: referenceRange,
    );

/// @agent claude-opus-5-6
void main() {
  setUp(() => LocaleSettings.setLocaleRawSync('en'));
  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  test('a value is kept with the digits that were typed', () {
    expect(LabResult.valueFrom('5,0'), '5.0');
    expect(LabResult.valueFrom(' 0.60 '), '0.60');
    expect(LabResult.valueFrom('0'), '0');
    expect(LabResult.valueFrom('0.000000010'), '0.000000010');
    expect(LabResult.valueFrom('٢٫٥٠'), '2.50');
    expect(LabResult.valueFrom('۱۸'), '18');
    expect(LabResult.valueFrom('9' * 15), '9' * 15);
    expect(LabResult.valueFrom('9' * 16), isNull);
    expect(LabResult.valueFrom('1.${'0' * 15}'), isNull);
    for (final typed in ['', '-1', '1.234,5', '5,', ',5', '<5', '1e3', 'x']) {
      expect(LabResult.valueFrom(typed), isNull, reason: typed);
    }
  });

  test('a shown value can be typed again in every language', () {
    for (final locale in AppLocale.values) {
      LocaleSettings.setLocaleSync(locale);
      for (final value in ['0.60', '1.234', '1234.5', '1234', '0']) {
        final shown = _result(value: value).localizedNumber;
        expect(labValueError(shown), isNull, reason: '$locale $shown');
        expect(LabResult.valueFrom(shown), value, reason: '$locale $shown');
      }
    }
  });

  test('a number that could mean two things is not taken', () {
    for (final (language, unclear, clear) in [
      ('en', ['1,234', '1,234.5', '1,234,567'], ['1.234', '0,123', '12,5']),
      ('de', ['1.234', '1.234,5', '1.234.567'], ['1,234', '0.123', '12.5']),
    ]) {
      LocaleSettings.setLocaleRawSync(language);
      for (final typed in unclear) {
        expect(
            labValueError(typed), t.labThousands(separator: decimalSeparator),
            reason: '$language $typed');
      }
      for (final typed in clear) {
        expect(labValueError(typed), isNull, reason: '$language $typed');
      }
      for (final typed in ['10 mg/dL', '1e3', '-5', '12-15', '9' * 16]) {
        expect(labValueError(typed), t.labOnlyNumber, reason: typed);
      }
      expect(labValueError(' '), isNull);
    }
  });

  test('a value below or above the limit of measurement says so', () {
    expect(_result().localizedValue, '5.0\u00A0µg/L');
    expect(
        _result(bound: LabBound.below).localizedValue, '<\u00A05.0\u00A0µg/L');
    expect(
        _result(bound: LabBound.above).localizedValue, '>\u00A05.0\u00A0µg/L');

    LocaleSettings.setLocaleRawSync('de');
    expect(
        _result(bound: LabBound.below).localizedValue, '<\u00A05,0\u00A0µg/L');
    expect(_result(unit: '').localizedValue, '5,0');
  });

  test('only another spelling of a unit is the same unit', () {
    String key(String unit) => _result(unit: unit).unitKey;

    expect(key('mg/dl'), key('mg/dL'));
    expect(key('mmol/l'), key(' mmol/L '));
    expect(key('μg/l'), key('µg/L'));
    expect(key('ml/min/1.73 m²'), key('mL/min/1.73 m²'));
    expect(key('l/l'), key('L/L'));
    expect(key('mg / dl'), key('mg/dL'));
    expect(key('mmol/mol'), 'mmol/mol');
    expect({
      for (final unit in [
        'mU/L',
        'MU/L',
        'mIU/L',
        'U/L',
        'IU/L',
        'µIU/mL',
        'ng/mL',
        'µg/L',
        'mg/L',
        'mg/dL',
        'mmol/L',
        '%',
        '',
      ])
        key(unit),
    }, hasLength(13));
  });

  test('every marker has units, and none is there twice under one spelling',
      () {
    for (final marker in LabMarker.values) {
      expect(marker.units, isNotEmpty, reason: marker.name);
      expect({
        for (final unit in marker.units) _result(unit: unit).unitKey
      }, hasLength(marker.units.length), reason: marker.name);
    }
  });

  test('a typed name finds its marker in English and German', () {
    for (final locale in ['en', 'de']) {
      LocaleSettings.setLocaleRawSync(locale);
      for (final marker in LabMarker.values) {
        for (final name in marker.names) {
          expect(labMarkerFrom(' ${name.toUpperCase()} '), marker.name);
        }
      }
      expect(labMarkerFrom('gpt'), 'alt');
      expect(labMarkerFrom('Natrium'), 'sodium');
      expect(labMarkerFrom('IGF-1'), 'igf1');
      expect(labMarkerFrom('Gamma-GT'), 'ggt');
      expect(labMarkerFrom('Alanin-Aminotransferase'), 'alt');
      expect(labMarkerFrom('Triglyceride'), 'triglycerides');
      expect(labMarkerFrom('PSA'), 'psa');
      expect(
          labMarkerFrom(' Anti-Müllerian hormone '), 'Anti-Müllerian hormone');
    }
  });

  test("Mona's two values are not taken as other markers", () {
    for (final name in [
      'Estradiol',
      ' östradiol',
      'E2',
      'TESTOSTERON',
      'Estradiol (E2)',
      '17β-Estradiol',
      '17-beta-Östradiol',
      'Gesamt-Testosteron',
      'Testosterone, total',
    ]) {
      expect(isMonasHormone(name), isTrue, reason: name);
    }
    for (final name in [
      '',
      '-',
      'Free testosterone',
      'Freies Östradiol',
      'Estrone (E1)',
      'Total cholesterol',
      'total',
    ]) {
      expect(isMonasHormone(name), isFalse, reason: name);
    }
    expect(startsMonasHormone('estra'), isTrue);
    expect(startsMonasHormone('es'), isFalse);
    expect(startsMonasHormone('estro'), isFalse);
  });

  test('a row of a backup that makes no sense is refused', () {
    final row = {..._result(referenceRange: '15 - 150').toMap(), 'position': 0};
    expect(LabResult.checked(row), row);
    expect(LabResult.fromMap(row).toMap(), {...row}..remove('position'));
    for (final broken in [
      {'value': 'five'},
      {'value': '9' * 16},
      {'bound': 'around'},
      {'marker': ' '},
    ]) {
      expect(() => LabResult.checked({...row, ...broken}),
          throwsA(isA<ArgumentError>()));
    }
  });
}
