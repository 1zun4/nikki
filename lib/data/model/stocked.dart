import 'package:decimal/decimal.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
sealed class Stocked {
  final VialStage stage;
  final bool isUntouched;
  final int? owner;

  const Stocked({required this.stage, required this.isUntouched, this.owner});

  bool isFor(int person) => owner == null || owner == person;

  bool get isUnopened =>
      isUntouched && (stage == VialStage.reserve || stage == VialStage.powder);

  int get id;

  String? get name;

  FileHolder get holder;

  int? get batchId;

  Molecule? get molecule => null;

  List<CompoundPart> get parts => const [];

  Date? get expiresOn;

  Date? get discardOn;

  bool get isToDiscard =>
      discardOn != null && !(expiresOn?.isBefore(discardOn!) ?? false);

  Date? get dueOn => isToDiscard ? discardOn : expiresOn;

  bool get canComeBack => stage == VialStage.discarded;

  bool get isUsable => stage != VialStage.empty && stage != VialStage.discarded;

  bool get hasSomethingLeft => isUsable;
}

/// @agent claude-opus-5-6
class StockedItem extends Stocked {
  final SupplyItem item;
  final Vial? vial;

  const StockedItem(
    this.item, {
    this.vial,
    super.stage = VialStage.inUse,
    super.isUntouched = false,
    super.owner,
  });

  @override
  bool get hasSomethingLeft =>
      super.hasSomethingLeft &&
      switch (item) {
        MedicationSupplyItem(:final remainingDose) =>
          remainingDose > Decimal.zero,
        _ => true,
      };

  @override
  int get id => item.id;

  @override
  String get name => item.name;

  @override
  FileHolder get holder => FileHolder.supplyItem;

  @override
  Molecule? get molecule => switch (item) {
        MedicationSupplyItem(:final molecule) => molecule,
        _ => null,
      };

  @override
  List<CompoundPart> get parts => vial?.parts ?? const [];

  @override
  int? get batchId => vial?.batchId;

  @override
  Date? get expiresOn => vial?.expiresOn;

  @override
  Date? get discardOn => vial?.discardOn;
}

/// @agent claude-opus-5-6
class StockedPowder extends Stocked {
  final Vial vial;

  StockedPowder(this.vial, {super.owner})
      : super(
          stage: vial.stage,
          isUntouched: true,
        );

  @override
  int get id => vial.id;

  @override
  String? get name => vial.name;

  @override
  FileHolder get holder => FileHolder.vial;

  @override
  Molecule? get molecule => vial.molecule;

  @override
  List<CompoundPart> get parts => vial.parts;

  @override
  int? get batchId => vial.batchId;

  @override
  Date? get expiresOn => vial.expiresOn;

  @override
  Date? get discardOn => vial.discardOn;
}

/// @agent claude-opus-5-6
class StockedBottle extends Stocked {
  final MixingLiquid bottle;
  final Rational left;

  StockedBottle(this.bottle, this.left, {super.owner})
      : super(
          stage: bottle.stage != VialStage.discarded && left <= Rational.zero
              ? VialStage.empty
              : bottle.stage,
          isUntouched:
              bottle.openedOn == null && left == bottle.volume.toRational(),
        );

  @override
  bool get canComeBack =>
      super.canComeBack || stage == VialStage.empty && left > Rational.zero;

  @override
  int get id => bottle.id;

  @override
  String? get name => bottle.brand;

  @override
  FileHolder get holder => FileHolder.bottle;

  @override
  int? get batchId => bottle.batchId;

  @override
  Date? get expiresOn => bottle.expiresOn;

  @override
  Date? get discardOn => bottle.discardOn;
}
