import 'package:decimal/decimal.dart';
import 'package:mona/data/model/calculator/elimination.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/course.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:rational/rational.dart';

const _peptide = Molecule(name: 'peptide', massUnit: 'mg');
const _vitaminD = Molecule(name: 'vitamin d3', massUnit: 'mg');

/// @agent claude-opus-5-6
extension LessonTextL10n on LessonText {
  String get localized =>
      LocaleSettings.currentLocale.languageCode == 'de' ? de : en;
}

/// @agent claude-opus-5-6
extension CoursePlaceL10n on CoursePlace {
  String get localizedName => switch (this) {
        CoursePlace.mixingCalculator => t.placeMixingCalculator,
        CoursePlace.halfLifeCalculator => t.placeHalfLifeCalculator,
        CoursePlace.newVial => t.placeNewVial,
        CoursePlace.newSchedule => t.placeNewSchedule,
        CoursePlace.doseCalendar => t.placeDoseCalendar,
        CoursePlace.sites => t.placeSites,
        CoursePlace.symptoms => t.placeSymptoms,
        CoursePlace.newBloodTest => t.placeNewBloodTest,
        CoursePlace.units => t.placeUnits,
        CoursePlace.measurements => t.placeMeasurements,
        CoursePlace.overview => t.placeOverview,
        CoursePlace.facts => t.placeFacts,
      };
}

/// @agent claude-opus-5-6
extension CourseExampleL10n on CourseExample {
  List<({String label, String value})> get localizedValues => switch (this) {
        CourseExample.halfLives => [
            for (var count = 1; count <= 3; count++)
              (
                label: t.exampleAfterHalfLives(count: count),
                value:
                    localizedPercent(shareLeft(count.toDouble(), 1), digits: 1),
              ),
          ],
        CourseExample.steadyState => _steadyState(
            const RepeatedDose(halfLifeHours: 24, intervalHours: 24),
          ),
        CourseExample.units => [
            _units(_vitaminD, '100', DoseUnit.iu, DoseUnit.ug),
            _units(_peptide, '1.5', DoseUnit.mg, DoseUnit.ug),
          ],
        CourseExample.mixing => _mixing(
            VialContents.powder(Decimal.ten),
            Rational.fromInt(2),
          ),
        CourseExample.drawing => _drawing(
            VialContents.powder(Decimal.ten),
            Decimal.one,
            [Rational.one, Rational.fromInt(2)],
          ),
      };

  List<({String label, String value})> _steadyState(RepeatedDose repeated) {
    String timesDose(double amount) =>
        t.halfLifeTimesDose(amount: localizedNumber(amount));
    return [
      (label: t.halfLife, value: localizedHours(repeated.halfLifeHours)),
      (
        label: t.halfLifeInterval,
        value: localizedHours(repeated.intervalHours)
      ),
      (
        label: t.halfLifeNearlyLevel,
        value: localizedHours(repeated.hoursUntilNearlyLevel),
      ),
      (label: t.halfLifeHighest, value: timesDose(repeated.highest)),
      (label: t.halfLifeLowest, value: timesDose(repeated.lowest)),
    ];
  }

  ({String label, String value}) _units(
    Molecule molecule,
    String amount,
    DoseUnit from,
    DoseUnit to,
  ) {
    final stored = toStoredDose(
      Decimal.parse(amount),
      from: from,
      storedMassUnit: molecule.massUnit,
      compoundKey: molecule.normalizedName,
    );
    final typed = molecule.localizedMass(stored, unit: from);
    return (
      label: molecule == _vitaminD ? t.exampleVitaminD(amount: typed) : typed,
      value: molecule.localizedMass(stored, unit: to),
    );
  }

  List<({String label, String value})> _mixing(
    VialContents powder,
    Rational liquid,
  ) =>
      [
        (
          label: t.examplePowder,
          value: _peptide.localizedMass(powder.amount, unit: DoseUnit.mg),
        ),
        (label: t.exampleLiquid, value: liquid.localizedVolume),
        (
          label: t.vialStrength,
          value: powder
              .withLiquid(liquid)
              .localizedStrength(_peptide, unit: DoseUnit.mg),
        ),
      ];

  List<({String label, String value})> _drawing(
    VialContents powder,
    Decimal dose,
    List<Rational> liquids,
  ) =>
      [
        (
          label: t.examplePowder,
          value: _peptide.localizedMass(powder.amount, unit: DoseUnit.mg),
        ),
        (
          label: t.exampleDose,
          value: _peptide.localizedMass(dose, unit: DoseUnit.mg),
        ),
        for (final liquid in liquids)
          (
            label: t.exampleDraw(liquid: liquid.localizedVolume),
            value: powder.withLiquid(liquid).draw(dose).localized(),
          ),
      ];
}
