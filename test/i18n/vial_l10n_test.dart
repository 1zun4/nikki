import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/util/fractions.dart';

/// @agent claude-opus-5-6
void main() {
  const molecule = Molecule(name: 'tirzepatide', massUnit: 'mg');

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  test('numbers with a comma in German, never grouped', () {
    LocaleSettings.setLocaleRawSync('de');
    expect('0.525'.toFraction.localizedVolume, '0,525\u00A0mL');
    expect('12500'.toFraction.localized(), '12500');
    expect('52.5'.toFraction.localizedUnits, '52,5\u00A0Einheiten');
    expect('1'.toFraction.localizedUnits, '1\u00A0Einheit');
    expect(Decimal.parse('1234.5').localizedInput, '1234,5');
    expect(molecule.localizedStrength('80/21'.toFraction),
        '3,8095\u00A0mg/\u2060mL');
  });

  test('rounded, but nothing small becomes 0', () {
    LocaleSettings.setLocaleRawSync('en');
    expect('200/3'.toFraction.localizedUnits, '66.7\u00A0units');
    expect('0.99999'.toFraction.localizedUnits, '1\u00A0unit');
    expect('0.00004'.toFraction.localized(digits: 3), '0.00004');
    expect('0'.toFraction.localized(), '0');
    expect('-0.0004'.toFraction.localized(digits: 2), '-0.0004');
  });

  test('mg and µg', () {
    LocaleSettings.setLocaleRawSync('en');
    final half = Decimal.parse('0.5');
    expect(molecule.localizedMass(half), '0.5\u00A0mg');
    expect(molecule.localizedMass(half, unit: DoseUnit.ug), '500\u00A0µg');
    expect(
      molecule.localizedStrength('0.5'.toFraction, unit: DoseUnit.ug),
      '500\u00A0µg/\u2060mL',
    );
  });

  test('a draw in units, on a 3 mL syringe in mL', () {
    LocaleSettings.setLocaleRawSync('en');
    final draw = VialContents.ofStrength(Decimal.ten, '5'.toFraction)
        .draw(Decimal.fromInt(2));
    expect(draw.localized(), '40\u00A0units (0.4\u00A0mL)');
    expect(draw.localized(syringe: SyringeSize.ml3), '0.4\u00A0mL');
    expect(
      VialContents.powder(Decimal.ten).draw(Decimal.one).localized(),
      'No liquid yet',
    );
  });
}
