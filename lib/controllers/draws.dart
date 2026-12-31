import 'package:decimal/decimal.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/supply_item.dart';

/// @agent claude-opus-5-6
Map<int, Decimal> drawnFrom(
  Iterable<SupplyItem> supplies,
  Iterable<MedicationIntake> intakes,
) {
  final medication = {
    for (final item in supplies.whereType<MedicationSupplyItem>())
      item.id: item,
  };
  final drawn = <int, Decimal>{};
  void draw(int id, Decimal amount) =>
      drawn[id] = (drawn[id] ?? Decimal.zero) + amount;

  for (final intake in intakes) {
    if (medication[intake.medicationSupplyItemId] case final item?) {
      final lost = (intake.wastedAmount ?? Decimal.zero) +
          (intake.deadSpace?.value ?? Decimal.zero) * microlitersToMilliliters;
      draw(item.id, intake.takenDose + item.getDose(lost));
    }
    for (final id in intake.consumableSupplyItemIds) {
      draw(id, Decimal.one);
    }
  }
  return drawn;
}

/// @agent claude-opus-5-6
extension Stock on SupplyItem {
  Decimal get left => switch (this) {
        MedicationSupplyItem(:final remainingDose) => remainingDose,
        ConsumableSupplyItem(:final amount) => Decimal.fromInt(amount),
        _ => Decimal.zero,
      };

  Decimal get startedWith => switch (this) {
        MedicationSupplyItem(:final totalDose) => totalDose,
        _ => Decimal.zero,
      };

  SupplyItem withLeft(Decimal left) => switch (this) {
        final MedicationSupplyItem item => item.copyWith(
            usedDose: startedWith - left.clamp(Decimal.zero, startedWith),
          ),
        final ConsumableSupplyItem item => item.copyWith(
            amount: left < Decimal.zero ? 0 : left.toBigInt().toInt(),
          ),
        _ => this,
      };
}
