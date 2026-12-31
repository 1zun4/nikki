import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/util/fractions.dart';
import 'package:rational/rational.dart';

const _noBreak = '\u00A0';
const _noBreakAfterSlash = '\u2060';

String? get _numberLocale => Intl.verifiedLocale(
      LocaleSettings.currentLocale.languageTag,
      NumberFormat.localeExists,
      onFailure: (_) => 'en',
    );

/// @agent claude-opus-5-6
extension FractionL10n on Rational {
  String localized({int digits = 2}) {
    var places = digits;
    if (this != Rational.zero) {
      final ten = Rational.fromInt(10);
      var scaled = abs() * ten.pow(places);
      while (scaled < ten && places < 12) {
        scaled *= ten;
        places++;
      }
    }
    final format = NumberFormat.decimalPattern(
      _numberLocale,
    )
      ..turnOffGrouping()
      ..minimumFractionDigits = 0
      ..maximumFractionDigits = places;
    return format.format(stored.round(scale: places).toDouble());
  }

  String get localizedVolume =>
      '${localized(digits: 3)}$_noBreak${t.milliliters}';

  String get localizedUnits {
    final count = localized(digits: 1);
    return '$count$_noBreak${t.syringeUnits(count: count == '1' ? 1 : 2)}';
  }
}

/// @agent claude-opus-5-6
extension DecimalInputL10n on Decimal {
  String get localizedInput => '$this'.replaceAll(
        '.',
        NumberFormat.decimalPattern(
          _numberLocale,
        ).symbols.DECIMAL_SEP,
      );
}

/// @agent claude-opus-5-6
extension VialAmountL10n on Molecule {
  String localizedNumberOf(Decimal amount, {DoseUnit? unit, int digits = 3}) =>
      toDisplayAmount(amount, DosingBasis.mass, unit: unit)
          .toRational()
          .localized(digits: digits);

  String localizedMass(Decimal amount, {DoseUnit? unit}) =>
      '${localizedNumberOf(amount, unit: unit)}$_noBreak${localizedDisplayUnit(
        DosingBasis.mass,
        unit: unit,
        count: toDisplayAmount(amount, DosingBasis.mass, unit: unit),
      )}';

  String strengthUnit({DoseUnit? unit}) =>
      '${localizedDisplayUnit(DosingBasis.mass, unit: unit)}'
      '/$_noBreakAfterSlash${t.milliliters}';

  String localizedStrength(Rational strength, {DoseUnit? unit}) =>
      '${localizedNumberOf(strength.stored, unit: unit, digits: 4)}$_noBreak'
      '${strengthUnit(unit: unit)}';
}

/// @agent claude-opus-5-6
extension SuppliedVialL10n on SupplyItemProvider {
  String _localizedStrength(MedicationSupplyItem item) =>
      contentsOf(item).strength.localizedBy(item.molecule.localizedStrength);

  String _localizedLeft(MedicationSupplyItem item) => contentsOf(item)
      .volume
      .localizedBy((volume) => t.leftOf(left: volume.localizedVolume));

  String localizedVial(MedicationSupplyItem item) => [
        _localizedStrength(item),
        _localizedLeft(item),
        if (stageOf(item) != VialStage.inUse) stageOf(item).localizedName,
      ].join(' • ');

  String localizedSummaryOf(SupplyItem item) => switch (item) {
        MedicationSupplyItem(
          administrationRoute: AdministrationRoute.injection,
          :final molecule,
          :final ester
        ) =>
          '${molecule.localizedNameWithEster(ester)} • '
              '${_localizedStrength(item)}\n${_localizedLeft(item)}',
        _ => item.localizedSummary,
      };
}

/// @agent claude-opus-5-6
extension CalculatedL10n on Calculated {
  String localizedBy(String Function(Rational value) format) => switch (this) {
        (value: final value?, problem: _) => format(value),
        (value: _, problem: final problem?) => problem.localizedText,
        _ => '–',
      };
}

/// @agent claude-opus-5-6
extension DrawL10n on Draw {
  String localized({SyringeSize? syringe}) => switch ((volume, units.value)) {
        ((value: final volume?, problem: _), final units?) =>
          syringe == SyringeSize.ml3
              ? volume.localizedVolume
              : t.drawPair(
                  units: units.localizedUnits,
                  volume: volume.localizedVolume,
                ),
        _ => volume.problem?.localizedText ?? '–',
      };
}

/// @agent claude-opus-5-6
extension PowderL10n on Vial {
  String get localizedPowder => '${molecule!.localizedNameWithEster(ester)} • '
      '${molecule!.localizedMass(amount ?? Decimal.zero)}';
}

/// @agent claude-opus-5-6
extension CompoundPartL10n on CompoundPart {
  Molecule get molecule => Molecule(name: compound, massUnit: rawUnit);

  String localizedShare(Rational share) =>
      molecule.localizedMass(share.stored, unit: effectiveDisplayUnit);
}

/// @agent claude-opus-5-6
extension SyringeSizeL10n on SyringeSize {
  String get localizedName => switch (units) {
        final units? => t.drawPair(
            units: volume.localizedVolume,
            volume: Rational.fromInt(units).localizedUnits,
          ),
        null => volume.localizedVolume,
      };
}

/// @agent claude-opus-5-6
extension VialStageL10n on VialStage {
  String get localizedName => switch (this) {
        VialStage.powder => t.stagePowder,
        VialStage.reserve => t.stageReserve,
        VialStage.inUse => t.stageInUse,
        VialStage.empty => t.stageEmpty,
        VialStage.discarded => t.stageDiscarded,
      };
}

/// @agent claude-opus-5-6
extension AdjustmentReasonL10n on AdjustmentReason {
  String get localizedName => switch (this) {
        AdjustmentReason.spilled => t.reasonSpilled,
        AdjustmentReason.counted => t.reasonCounted,
        AdjustmentReason.other => t.reasonOther,
      };
}

/// @agent claude-opus-5-6
extension SupplyAdjustmentL10n on SupplyAdjustment {
  String get localizedReason => switch (reason) {
        'edited' => t.reasonEdited,
        'import' => t.reasonImport,
        _ => AdjustmentReason.values.asNameMap()[reason]?.localizedName ??
            t.reasonOther,
      };
}

/// @agent claude-opus-5-6
extension VialProblemL10n on VialProblem {
  String get localizedText => switch (this) {
        VialProblem.notMixed => t.problemNotMixed,
        VialProblem.noStrength => t.problemNoStrength,
        VialProblem.noDose => t.problemNoDose,
        VialProblem.emptyWhenLiquidCame => t.problemEmptyWhenLiquidCame,
        VialProblem.empty => t.problemEmpty,
        VialProblem.notPositive => t.problemNotPositive,
        VialProblem.takesLiquidAway => t.problemTakesLiquidAway,
        VialProblem.beforeMixing => t.problemBeforeMixing,
        VialProblem.bottleTooEmpty => t.problemBottleTooEmpty,
        VialProblem.vialTooEmpty => t.problemVialTooEmpty,
        VialProblem.moreThanItHeld => t.problemMoreThanItHeld,
        VialProblem.syringeTooSmall => t.problemSyringeTooSmall,
        VialProblem.differentUnits => t.problemDifferentUnits,
        VialProblem.dosesToAnswer => t.problemDosesToAnswer,
      };
}
