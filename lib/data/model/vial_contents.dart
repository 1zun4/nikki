import 'package:decimal/decimal.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/util/fractions.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
enum VialProblem {
  notMixed,
  noStrength,
  noDose,
  emptyWhenLiquidCame,
  empty,
  notPositive,
  takesLiquidAway,
  beforeMixing,
  bottleTooEmpty,
  vialTooEmpty,
  moreThanItHeld,
  syringeTooSmall,
  differentUnits,
  dosesToAnswer,
  noSprayVolume,
  takesNoLiquid,
  notWhole,
  differentMeasures,
  dosesInOtherUnit,
}

typedef Count = ({Measure measure, Rational? volume});

const Count _inMilliliters = (measure: Measure.milliliters, volume: null);

typedef Calculated = ({Rational? value, VialProblem? problem});

typedef Missing = ({Decimal amount, Rational volume});

Calculated _value(Rational value) => (value: value, problem: null);

Calculated _unknown(VialProblem problem) => (value: null, problem: problem);

Missing? _missing(Rational taken, Decimal held, Rational strength) {
  final missing = held > Decimal.zero ? taken - held.toRational() : taken;
  return missing > Rational.zero
      ? (amount: missing.stored, volume: missing / strength)
      : null;
}

bool _isWhole(Rational count) => count.stored.round(scale: 9).isInteger;

Rational unitsIn(Rational volume) => volume * Rational.fromInt(100);

/// @agent claude-opus-5-6
class VialContents {
  final Decimal amount;
  final Calculated strength;
  final Count count;

  const VialContents._(this.amount, this.strength, this.count);

  VialContents.powder(this.amount)
      : strength = _unknown(VialProblem.notMixed),
        count = _inMilliliters;

  VialContents.unknown(
    this.amount,
    VialProblem problem, {
    this.count = _inMilliliters,
  }) : strength = _unknown(problem);

  factory VialContents.ofStrength(
    Decimal amount,
    Rational strength, {
    Count count = _inMilliliters,
  }) =>
      VialContents._(
        amount,
        strength > Rational.zero
            ? _value(strength)
            : _unknown(VialProblem.noStrength),
        count,
      );

  factory VialContents.filled(Decimal volume, {required Decimal strength}) =>
      VialContents.ofStrength(volume * strength, strength.toRational());

  VialContents withAmount(Decimal amount) =>
      VialContents._(amount, strength, count);

  Measure get measure => count.measure;

  bool countsOnly(Molecule molecule) =>
      measure != Measure.milliliters &&
      molecule.massUnit == DoseUnit.pieces.symbol;

  Rational? get _countVolume =>
      measure == Measure.milliliters ? Rational.one : count.volume;

  Calculated get volume => switch (strength) {
        (value: final strength?, problem: _) =>
          _value(amount.toRational() / strength),
        (value: _, problem: VialProblem.notMixed) => _value(Rational.zero),
        _ => strength,
      };

  VialContents withLiquid(Rational added) {
    if (added <= Rational.zero) {
      return VialContents.unknown(amount, VialProblem.notPositive,
          count: count);
    }
    final before = volume.value;
    if (before == null) return this;
    if (amount <= Decimal.zero) {
      return VialContents.unknown(amount, VialProblem.emptyWhenLiquidCame,
          count: count);
    }
    final countVolume = _countVolume;
    if (countVolume == null) {
      return VialContents.unknown(amount, VialProblem.noSprayVolume,
          count: count);
    }
    return VialContents.ofStrength(
        amount, amount.toRational() / (before + added / countVolume),
        count: count);
  }

  Decimal? amountIn(Rational volume) =>
      switch ((strength.value, this.volume.value)) {
        (_, final all?)
            when (volume - all).stored.round(scale: 9) == Decimal.zero =>
          amount,
        (final strength?, _) => (volume * strength).stored,
        _ => null,
      };

  Calculated get liquid => switch ((volume.value, _countVolume)) {
        (null, _) => volume,
        (final volume?, final countVolume?) => _value(volume * countVolume),
        _ => _unknown(VialProblem.noSprayVolume),
      };

  Calculated liquidForVolume(Rational wanted) {
    final before = liquid.value;
    if (before == null) return liquid;
    if (amount <= Decimal.zero) return _unknown(VialProblem.empty);
    if (wanted <= Rational.zero) return _unknown(VialProblem.notPositive);
    if (wanted <= before) return _unknown(VialProblem.takesLiquidAway);
    return _value(wanted - before);
  }

  Calculated liquidForStrength(Rational wanted) => wanted <= Rational.zero
      ? _unknown(VialProblem.notPositive)
      : liquidForVolume(
          amount.toRational() / wanted * (_countVolume ?? Rational.one));

  int? fullDoses(Decimal dose) => dose <= Decimal.zero || strength.value == null
      ? null
      : (amount.toRational() / dose.toRational())
          .stored
          .round(scale: 9)
          .floor()
          .toBigInt()
          .toInt();

  Draw draw(Decimal dose, {Decimal? lost, SyringeSize? syringe}) {
    final strength = this.strength.value;
    if (strength == null) return Draw._(this.strength, const {}, measure);
    if (dose <= Decimal.zero || (lost ?? Decimal.zero) < Decimal.zero) {
      return Draw._(_unknown(VialProblem.notPositive), const {}, measure);
    }
    final volume = dose.toRational() / strength;
    final taken =
        dose.toRational() + (lost ?? Decimal.zero).toRational() * strength;
    final missing = _missing(taken, amount, strength);
    return Draw._(
        _value(volume),
        {
          if (syringe != null && volume > syringe.volume)
            VialProblem.syringeTooSmall,
          if (measure.isWhole && !_isWhole(volume)) VialProblem.notWhole,
          if (missing != null) VialProblem.vialTooEmpty,
        },
        measure,
        missing: missing);
  }
}

/// @agent claude-opus-5-6
class Draw {
  final Calculated volume;
  final Set<VialProblem> doesNotFit;
  final Measure measure;
  final Missing? missing;

  const Draw._(this.volume, this.doesNotFit, this.measure, {this.missing});

  Calculated get units => switch (volume.value) {
        final volume? => _value(unitsIn(volume)),
        null => volume,
      };

  double partOf(SyringeSize syringe) => switch (volume.value) {
        final volume? => (volume / syringe.volume).toDouble().clamp(0, 1),
        null => 0,
      };
}

/// @agent claude-opus-5-6
extension SuppliedContents on MedicationSupplyItem {
  Measure measureOf(PenKind? pen) => switch ((pen, administrationRoute)) {
        (PenKind.doses, _) => Measure.doses,
        (PenKind.clicks, _) => Measure.clicks,
        (PenKind.volume, _) ||
        (_, AdministrationRoute.injection) ||
        (_, AdministrationRoute.transdermalDrops) =>
          Measure.milliliters,
        (_, AdministrationRoute.intranasal) ||
        (_, AdministrationRoute.transdermalSpray) =>
          Measure.sprays,
        _ => Measure.pieces,
      };

  Count countIn(Vial? vial) =>
      (measure: measureOf(vial?.pen), volume: vial?.sprayVolume);

  VialContents get contents => VialContents.ofStrength(
        remainingDose,
        dosePerUnit.toRational(),
        count: countIn(null),
      );
}

/// @agent claude-opus-5-6
class SplitDraw {
  final Decimal fromFirst;
  final Decimal fromSecond;
  final Draw draw;

  factory SplitDraw(
    Decimal dose, {
    required VialContents first,
    required VialContents second,
    Decimal? lost,
    SyringeSize? syringe,
  }) {
    final fromFirst = dose < first.amount ? dose : first.amount;
    final fromSecond = dose - fromFirst;
    SplitDraw unknown(Calculated why) => SplitDraw._(
        fromFirst, fromSecond, Draw._(why, const {}, second.measure));
    if (dose <= Decimal.zero || (lost ?? Decimal.zero) < Decimal.zero) {
      return unknown(_unknown(VialProblem.notPositive));
    }
    final firstStrength = first.strength.value;
    final secondStrength = second.strength.value;
    if (firstStrength == null) return unknown(first.strength);
    if (secondStrength == null) return unknown(second.strength);
    final isSame = first.measure == second.measure;
    final firstVolume = fromFirst.toRational() / firstStrength;
    final secondVolume = fromSecond.toRational() / secondStrength;
    final volume = firstVolume + secondVolume;
    final taken = fromSecond.toRational() +
        (lost ?? Decimal.zero).toRational() * secondStrength;
    final missing = _missing(taken, second.amount, secondStrength);
    return SplitDraw._(
      fromFirst,
      fromSecond,
      Draw._(
        isSame ? _value(volume) : _unknown(VialProblem.differentMeasures),
        {
          if (isSame && syringe != null && volume > syringe.volume)
            VialProblem.syringeTooSmall,
          if (first.measure.isWhole && !_isWhole(firstVolume) ||
              second.measure.isWhole && !_isWhole(secondVolume))
            VialProblem.notWhole,
          if (missing != null) VialProblem.vialTooEmpty,
        },
        second.measure,
        missing: missing,
      ),
    );
  }

  const SplitDraw._(this.fromFirst, this.fromSecond, this.draw);
}

/// @agent claude-opus-5-6
({Decimal? value, VialProblem? problem}) blendTotal(List<CompoundPart> parts) {
  if (parts.isEmpty) return (value: null, problem: VialProblem.noDose);
  if (parts.map((part) => part.rawUnit).toSet().length > 1) {
    return (value: null, problem: VialProblem.differentUnits);
  }
  if (parts.any((part) => !part.hasAmount)) {
    return (value: null, problem: VialProblem.noDose);
  }
  return (
    value: parts.fold(Decimal.zero, (sum, part) => sum! + part.amount),
    problem: null,
  );
}
