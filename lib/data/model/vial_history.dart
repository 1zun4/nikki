import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class VialDose {
  final int id;
  final int intakeId;
  final DateTime? time;
  final Decimal amount;
  final Decimal lost;
  final Decimal? strength;

  VialDose({
    required this.id,
    required this.intakeId,
    required this.time,
    required this.amount,
    Decimal? lost,
    this.strength,
  }) : lost = lost ?? Decimal.zero;
}

/// @agent claude-opus-5-6
class VialStep {
  final VialLiquid? liquid;
  final SupplyAdjustment? adjustment;
  final VialDose? dose;
  final Decimal change;
  final VialContents after;

  const VialStep._({
    this.liquid,
    this.adjustment,
    this.dose,
    required this.change,
    required this.after,
  });

  DateTime? get time => liquid?.time ?? adjustment?.time ?? dose?.time;

  bool get hasOtherStrength => switch ((dose?.strength, after.strength.value)) {
        (final typed?, final real?) => typed != real.stored,
        _ => false,
      };

  Rational? get drawnVolume => switch (dose) {
        VialDose(:final amount, :final strength?)
            when strength > Decimal.zero =>
          amount.toRational() / strength.toRational(),
        _ => null,
      };

  Decimal? get doseOfDrawnVolume =>
      switch ((drawnVolume, after.strength.value)) {
        (final volume?, final real?) => (volume * real).stored.round(scale: 12),
        _ => null,
      };

  Rational? get volumeOfDose => switch ((dose, after.strength.value)) {
        (final dose?, final real?) => dose.amount.toRational() / real,
        _ => null,
      };
}

/// @agent claude-opus-5-6
List<(CompoundPart, Rational)> partsOfDose(
  Iterable<(VialHistory, Decimal)> sources,
) {
  final shares = <String, (CompoundPart, Rational)>{};
  for (final (history, amount) in sources) {
    for (final (part, share) in history.vial?.partsIn(amount.toRational()) ??
        const <(CompoundPart, Rational)>[]) {
      final before = shares[part.normalizedCompound]?.$2 ?? Rational.zero;
      shares[part.normalizedCompound] = (part, before + share);
    }
  }
  return [...shares.values];
}

/// @agent claude-opus-5-6
class VialHistory {
  final MedicationSupplyItem item;
  final Vial? vial;
  final List<VialLiquid> liquids;
  final List<SupplyAdjustment> adjustments;
  final List<VialDose> doses;

  late final List<VialStep> steps;
  late final Decimal left;

  VialHistory(
    this.item, {
    this.vial,
    this.liquids = const [],
    this.adjustments = const [],
    this.doses = const [],
  }) {
    _run();
  }

  VialHistory copyWith({
    MedicationSupplyItem? item,
    Vial? vial,
    List<VialLiquid>? liquids,
    List<SupplyAdjustment>? adjustments,
    List<VialDose>? doses,
  }) =>
      VialHistory(
        item ?? this.item,
        vial: vial ?? this.vial,
        liquids: liquids ?? this.liquids,
        adjustments: adjustments ?? this.adjustments,
        doses: doses ?? this.doses,
      );

  VialHistory withDose(int intakeId, VialDose? dose) => copyWith(doses: [
        for (final it in doses)
          if (it.intakeId != intakeId) it,
        if (dose != null) dose,
      ]);

  VialHistory withStart({
    required Decimal totalDose,
    required Rational strength,
    Molecule? molecule,
    PenKind? pen,
    Rational? sprayVolume,
  }) {
    final changesUnit =
        molecule != null && molecule.massUnit != item.molecule.massUnit;
    return copyWith(
      item: item.copyWith(
        totalDose: totalDose,
        dosePerUnit: keepsStrengths ? item.dosePerUnit : strength.stored,
        molecule: molecule ?? item.molecule,
      ),
      vial: startedVial.withStartStrength(strength).withColumns({
        if (pen != null) 'pen': pen.name,
        if (sprayVolume != null) 'sprayVolume': '$sprayVolume',
      }),
      adjustments: changesUnit
          ? _adjustmentsAt(strength)
          : [
              ...adjustments,
              if (_correctionFor(strength) case final correction?) correction,
            ],
    );
  }

  List<SupplyAdjustment> _adjustmentsAt(Rational strength) => [
        for (final it in adjustments)
          if (startStrength case final before? when before > Rational.zero)
            SupplyAdjustment(
              id: it.id,
              supplyItemId: it.supplyItemId,
              change: (it.change.toRational() * strength / before).stored,
              reason: it.reason,
              dateTime: it.dateTime,
              note: it.note,
            ),
      ];

  PenKind? get pen => vial?.pen;

  Measure get measure => start.measure;

  bool get takesLiquid =>
      pen == null &&
      (measure == Measure.milliliters || measure == Measure.sprays);

  bool get isCounted => pen != null || measure != Measure.milliliters;

  SupplyAdjustment? _correctionFor(Rational strength) {
    final before = startStrength;
    if (before == null || before <= Rational.zero) return null;
    final withoutTime = adjustments
        .where((it) => it.time == null)
        .fold(Decimal.zero, (sum, it) => sum + it.change);
    final change =
        (withoutTime.toRational() * strength / before).stored - withoutTime;
    if (change == Decimal.zero) return null;
    return SupplyAdjustment(
      id: randomId(),
      supplyItemId: item.id,
      change: change,
      reason: 'edited',
      dateTime: clock.now(),
    );
  }

  VialStep? stepOf(int intakeId) =>
      steps.where((step) => step.dose?.intakeId == intakeId).firstOrNull;

  VialHistory withLiquids(List<VialLiquid> liquids) {
    VialHistory next({required bool keepsStrengths}) {
      final vial = startedVial;
      final isMixedAnew =
          copyWith(liquids: liquids)._mixedVolume != _mixedVolume;
      final next = copyWith(
        vial: vial.withStartStrength(
          isMixedAnew ? null : vial.startStrength,
          keepsStrengths: keepsStrengths,
        ),
        liquids: liquids,
      );
      return switch (next.enteredStrength) {
        final entered? when !next.hasAddedLiquid => next.copyWith(
            item: item.copyWith(dosePerUnit: entered.stored),
          ),
        _ => next,
      };
    }

    final after = next(keepsStrengths: true);
    if (after.hasAddedLiquid) return after;
    final plain = next(keepsStrengths: false);
    return !keepsStrengths || plain.drawn == drawn ? plain : after;
  }

  bool isAtMixing(VialLiquid liquid) => switch (vial?.mixedOn) {
        final mixedOn? => !liquid.time.isAfter(mixedOn),
        null => false,
      };

  late final bool hasAddedLiquid = !liquids.every(isAtMixing);

  bool get keepsStrengths => hasAddedLiquid || (vial?.keepsStrengths ?? false);

  late final Rational? enteredStrength = () {
    if (vial?.startStrength case final strength?) return strength;
    return _mixedVolume > Rational.zero
        ? item.totalDose.toRational() / _mixedVolume
        : null;
  }();

  late final Rational? startStrength =
      keepsStrengths || enteredStrength?.stored == item.dosePerUnit
          ? enteredStrength
          : item.dosePerUnit.toRational();

  Vial get startedVial {
    final vial = this.vial ??
        Vial(id: item.id, supplyItemId: item.id, stage: VialStage.inUse);
    return startStrength == enteredStrength
        ? vial
        : vial.withStartStrength(startStrength);
  }

  Vial get another => Vial(
        id: 0,
        stage:
            _mixedVolume > Rational.zero ? VialStage.powder : VialStage.inUse,
        name: item.name,
        molecule: item.molecule,
        administrationRoute: item.administrationRoute,
        ester: item.ester,
        amount: item.totalDose,
        parts: [
          for (final (part, share)
              in vial?.partsIn(item.totalDose.toRational()) ??
                  const <(CompoundPart, Rational)>[])
            CompoundPart(
              compound: part.compound,
              amount: share.stored,
              rawUnit: part.rawUnit,
              displayUnit: part.displayUnit,
            ),
        ],
        startStrength: startStrength,
        brand: vial?.brand,
        pharmacy: vial?.pharmacy,
        syringe: vial?.syringe,
        pen: pen,
        sprayVolume: vial?.sprayVolume,
      );

  Rational get _mixedVolume => liquids
      .where(isAtMixing)
      .fold(Rational.zero, (sum, liquid) => sum + liquid.volume);

  late final VialContents start = switch (startStrength) {
    final strength? => VialContents.ofStrength(item.totalDose, strength,
        count: item.countIn(vial)),
    null => VialContents.unknown(item.totalDose, VialProblem.noStrength,
        count: item.countIn(vial)),
  };

  VialContents get now => steps.lastOrNull?.after ?? start;

  VialContents at(DateTime time) => steps
      .lastWhere(
        (step) => !(step.time?.isAfter(time) ?? false),
        orElse: () => VialStep._(change: Decimal.zero, after: start),
      )
      .after;

  VialContents contentsBefore(DateTime time, int liquidId) => steps
      .lastWhere(
        (step) => switch (step.time) {
          null => true,
          final it when it.isAtSameMomentAs(time) =>
            step.liquid != null && step.liquid!.id < liquidId,
          final it => it.isBefore(time),
        },
        orElse: () => VialStep._(change: Decimal.zero, after: start),
      )
      .after;

  Decimal get drawn => steps
      .where((step) => step.dose != null)
      .fold(Decimal.zero, (sum, step) => sum - step.change);

  List<VialStep> get dosesWithOtherStrength => [
        for (final step in steps)
          if (step.hasOtherStrength) step
      ];

  void _run() {
    final events = <(DateTime?, int, int, Object)>[
      for (final liquid in liquids)
        if (!isAtMixing(liquid)) (liquid.time, 0, liquid.id, liquid),
      for (final change in adjustments) (change.time, 1, change.id, change),
      for (final dose in doses) (dose.time, 2, dose.id, dose),
    ]..sort((a, b) {
        final byTime = switch ((a.$1, b.$1)) {
          (null, null) => 0,
          (null, _) => -1,
          (_, null) => 1,
          (final a?, final b?) => a.compareTo(b),
        };
        if (byTime != 0) return byTime;
        final byKind = a.$2.compareTo(b.$2);
        return byKind != 0 ? byKind : a.$3.compareTo(b.$3);
      });

    var contents = start;
    var strength = contents.strength.value?.stored;
    final steps = <VialStep>[];
    for (final (_, _, _, event) in events) {
      var change = Decimal.zero;
      switch (event) {
        case final VialLiquid liquid:
          contents = contents
              .withAmount(contents.amount.clamp(Decimal.zero, item.totalDose))
              .withLiquid(liquid.volume)
              .withAmount(contents.amount);
          strength = contents.strength.value?.stored;
        case final SupplyAdjustment adjustment:
          change = adjustment.change;
        case final VialDose dose:
          final drawnAt = keepsStrengths ? dose.strength ?? strength : strength;
          change = -(dose.amount + dose.lost * (drawnAt ?? Decimal.zero));
      }
      contents = contents.withAmount(contents.amount + change);
      steps.add(VialStep._(
        liquid: event is VialLiquid ? event : null,
        adjustment: event is SupplyAdjustment ? event : null,
        dose: event is VialDose ? event : null,
        change: change,
        after: contents
            .withAmount(contents.amount.clamp(Decimal.zero, item.totalDose)),
      ));
    }
    this.steps = steps;
    left = contents.amount;
  }
}
