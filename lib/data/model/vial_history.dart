import 'package:decimal/decimal.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/util/fractions.dart';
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
        (final volume?, final real?) => (volume * real).stored,
        _ => null,
      };

  Rational? get volumeOfDose => switch ((dose, after.strength.value)) {
        (final dose?, final real?) => dose.amount.toRational() / real,
        _ => null,
      };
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

  bool isAtMixing(VialLiquid liquid) => switch (vial?.mixedOn) {
        final mixedOn? => !liquid.time.isAfter(mixedOn),
        null => false,
      };

  late final bool hasAddedLiquid = !liquids.every(isAtMixing);

  late final Rational? enteredStrength = () {
    if (vial?.startStrength case final strength?) return strength;
    final mixed = liquids
        .where(isAtMixing)
        .fold(Rational.zero, (sum, liquid) => sum + liquid.volume);
    return mixed > Rational.zero ? item.totalDose.toRational() / mixed : null;
  }();

  late final Rational? startStrength =
      hasAddedLiquid || enteredStrength?.stored == item.dosePerUnit
          ? enteredStrength
          : item.dosePerUnit.toRational();

  late final VialContents start = switch (startStrength) {
    final strength? => VialContents.ofStrength(item.totalDose, strength),
    null => VialContents.unknown(item.totalDose, VialProblem.noStrength),
  };

  VialContents get now => steps.lastOrNull?.after ?? start;

  VialContents at(DateTime time) => steps
      .lastWhere(
        (step) => !(step.time?.isAfter(time) ?? false),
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
          contents = contents.withLiquid(liquid.volume);
          strength = contents.strength.value?.stored;
        case final SupplyAdjustment adjustment:
          change = adjustment.change;
        case final VialDose dose:
          final drawnAt = hasAddedLiquid ? dose.strength ?? strength : strength;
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
