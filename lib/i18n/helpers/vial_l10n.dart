import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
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
const _breakAfterSlash = '\u200B';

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

  String get localizedInput => hasFinitePrecision && stored.scale <= 9
      ? stored.localizedInput
      : localized(digits: 4);

  String get localizedVolume =>
      '${localized(digits: 3)}$_noBreak${t.milliliters}';

  String get localizedUnits {
    final count = localized(digits: 1);
    return '$count$_noBreak${t.syringeUnits(count: count == '1' ? 1 : 2)}';
  }

  String localizedIn(Measure measure) {
    if (measure == Measure.milliliters) return localizedVolume;
    var digits = 2;
    while (digits < 9 &&
        !stored.isInteger &&
        stored.round(scale: digits).isInteger) {
      digits++;
    }
    final count = localized(digits: digits);
    return '$count ${measure.localizedUnit(count == '1' ? 1 : 2)}';
  }
}

/// @agent claude-opus-5-6
extension MeasureL10n on Measure {
  String localizedUnit(int count) => switch (this) {
        Measure.milliliters => t.milliliters,
        Measure.doses => t.unitDoses(count: count),
        Measure.clicks => t.unitClicks(count: count),
        Measure.sprays => t.unitSprays(count: count),
        Measure.pieces => t.unitPieces(count: count),
      };
}

/// @agent claude-opus-5-6
extension ContentsL10n on VialContents {
  String localizedStrength(Molecule molecule, {DoseUnit? unit}) =>
      countsOnly(molecule)
          ? t.countsOnly(unit: measure.localizedUnit(2))
          : strength.localizedBy((it) =>
              molecule.localizedStrength(it, unit: unit, measure: measure));

  String get localizedVolume =>
      volume.localizedBy((it) => it.localizedIn(measure));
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

  String strengthUnit({
    DoseUnit? unit,
    Measure measure = Measure.milliliters,
  }) =>
      '${localizedDisplayUnit(DosingBasis.mass, unit: unit)}'
      '/${measure == Measure.milliliters ? _noBreakAfterSlash : _breakAfterSlash}'
      '${measure.localizedUnit(1)}';

  String localizedStrength(
    Rational strength, {
    DoseUnit? unit,
    Measure measure = Measure.milliliters,
  }) =>
      '${localizedNumberOf(strength.stored, unit: unit, digits: 4)}$_noBreak'
      '${strengthUnit(unit: unit, measure: measure)}';
}

/// @agent claude-opus-5-6
extension SuppliedVialL10n on SupplyItemProvider {
  String _localizedStrength(MedicationSupplyItem item) =>
      contentsOf(item).localizedStrength(item.molecule);

  String _localizedLeft(MedicationSupplyItem item) {
    final contents = contentsOf(item);
    return contents.volume.localizedBy(
        (volume) => t.leftOf(left: volume.localizedIn(contents.measure)));
  }

  String localizedVial(MedicationSupplyItem item) => [
        _localizedStrength(item),
        _localizedLeft(item),
        if (stageOf(item) != VialStage.inUse) stageOf(item).localizedName,
      ].join(' • ');

  String localizedSummaryOf(SupplyItem item) => switch (item) {
        MedicationSupplyItem(:final id, :final molecule, :final ester)
            when historyOf(id) != null =>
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
        ((value: final volume?, problem: _), _)
            when measure != Measure.milliliters =>
          volume.localizedIn(measure),
        ((value: final volume?, problem: _), final units?) =>
          syringe == SyringeSize.ml3
              ? volume.localizedVolume
              : t.drawPair(
                  units: units.localizedUnits,
                  volume: volume.localizedVolume,
                ),
        _ => volume.problem?.localizedText ?? '–',
      };

  String? localizedMissing(Molecule molecule, {DoseUnit? unit}) =>
      switch (missing) {
        (:final amount, :final volume) => t.missingInSupply(
            amount: [
              volume.localizedIn(measure),
              if (measure == Measure.milliliters ||
                  molecule.massUnit != DoseUnit.pieces.symbol)
                '(${molecule.localizedMass(amount, unit: unit)})',
            ].join(' '),
          ),
        null => null,
      };

  String get localizedHint => volume.value == null
      ? localized()
      : measure == Measure.milliliters
          ? t.drawAmount(draw: localized())
          : t.thatIs(count: localized());
}

/// @agent claude-opus-5-6
extension PenKindL10n on PenKind {
  String get localizedName => switch (this) {
        PenKind.volume => t.penByVolume,
        PenKind.doses => t.penByDoses,
        PenKind.clicks => t.penByClicks,
      };

  String get localizedHint => switch (this) {
        PenKind.volume => t.penByVolumeHint,
        PenKind.doses => t.penByDosesHint,
        PenKind.clicks => t.penByClicksHint,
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
        VialProblem.noSprayVolume => t.problemNoSprayVolume,
        VialProblem.takesNoLiquid => t.problemTakesNoLiquid,
        VialProblem.notWhole => t.problemNotWhole,
        VialProblem.differentMeasures => t.problemDifferentMeasures,
        VialProblem.dosesInOtherUnit => t.unitWouldChange,
      };
}
