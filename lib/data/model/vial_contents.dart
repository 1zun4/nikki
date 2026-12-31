import 'package:decimal/decimal.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/medication_supply_item.dart';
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
}

typedef Calculated = ({Rational? value, VialProblem? problem});

Calculated _value(Rational value) => (value: value, problem: null);

Calculated _unknown(VialProblem problem) => (value: null, problem: problem);

Rational unitsIn(Rational volume) => volume * Rational.fromInt(100);

/// @agent claude-opus-5-6
class VialContents {
  final Decimal amount;
  final Calculated strength;

  const VialContents._(this.amount, this.strength);

  VialContents.powder(this.amount) : strength = _unknown(VialProblem.notMixed);

  VialContents.unknown(this.amount, VialProblem problem)
      : strength = _unknown(problem);

  factory VialContents.ofStrength(Decimal amount, Rational strength) =>
      VialContents._(
        amount,
        strength > Rational.zero
            ? _value(strength)
            : _unknown(VialProblem.noStrength),
      );

  factory VialContents.filled(Decimal volume, {required Decimal strength}) =>
      VialContents.ofStrength(volume * strength, strength.toRational());

  VialContents withAmount(Decimal amount) => VialContents._(amount, strength);

  Calculated get volume => switch (strength) {
        (value: final strength?, problem: _) =>
          _value(amount.toRational() / strength),
        (value: _, problem: VialProblem.notMixed) => _value(Rational.zero),
        _ => strength,
      };

  VialContents withLiquid(Rational added) {
    if (added <= Rational.zero) {
      return VialContents.unknown(amount, VialProblem.notPositive);
    }
    final before = volume.value;
    if (before == null) return this;
    if (amount <= Decimal.zero) {
      return VialContents.unknown(amount, VialProblem.emptyWhenLiquidCame);
    }
    return VialContents.ofStrength(
        amount, amount.toRational() / (before + added));
  }

  Decimal? amountIn(Rational volume) => switch (strength.value) {
        final strength? => (volume * strength).stored,
        null => null,
      };

  Calculated liquidForVolume(Rational wanted) {
    final before = volume.value;
    if (before == null) return volume;
    if (amount <= Decimal.zero) return _unknown(VialProblem.empty);
    if (wanted <= Rational.zero) return _unknown(VialProblem.notPositive);
    if (wanted <= before) return _unknown(VialProblem.takesLiquidAway);
    return _value(wanted - before);
  }

  Calculated liquidForStrength(Rational wanted) => wanted <= Rational.zero
      ? _unknown(VialProblem.notPositive)
      : liquidForVolume(amount.toRational() / wanted);

  Draw draw(Decimal dose, {Decimal? lost, SyringeSize? syringe}) {
    final strength = this.strength.value;
    if (strength == null) return Draw._(this.strength, const {});
    if (dose <= Decimal.zero || (lost ?? Decimal.zero) < Decimal.zero) {
      return Draw._(_unknown(VialProblem.notPositive), const {});
    }
    final volume = dose.toRational() / strength;
    final taken =
        dose.toRational() + (lost ?? Decimal.zero).toRational() * strength;
    return Draw._(_value(volume), {
      if (syringe != null && volume > syringe.volume)
        VialProblem.syringeTooSmall,
      if (taken > amount.toRational()) VialProblem.vialTooEmpty,
    });
  }
}

/// @agent claude-opus-5-6
class Draw {
  final Calculated volume;
  final Set<VialProblem> doesNotFit;

  const Draw._(this.volume, this.doesNotFit);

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
  VialContents get contents =>
      VialContents.ofStrength(remainingDose, dosePerUnit.toRational());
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
    SplitDraw unknown(Calculated why) =>
        SplitDraw._(fromFirst, fromSecond, Draw._(why, const {}));
    if (dose <= Decimal.zero || (lost ?? Decimal.zero) < Decimal.zero) {
      return unknown(_unknown(VialProblem.notPositive));
    }
    final firstStrength = first.strength.value;
    final secondStrength = second.strength.value;
    if (firstStrength == null) return unknown(first.strength);
    if (secondStrength == null) return unknown(second.strength);
    final volume = fromFirst.toRational() / firstStrength +
        fromSecond.toRational() / secondStrength;
    final taken = fromSecond.toRational() +
        (lost ?? Decimal.zero).toRational() * secondStrength;
    return SplitDraw._(
      fromFirst,
      fromSecond,
      Draw._(_value(volume), {
        if (syringe != null && volume > syringe.volume)
          VialProblem.syringeTooSmall,
        if (taken > second.amount.toRational()) VialProblem.vialTooEmpty,
      }),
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
  return (
    value: parts.fold(Decimal.zero, (sum, part) => sum! + part.amount),
    problem: null,
  );
}
