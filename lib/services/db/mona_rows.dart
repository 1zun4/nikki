import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/supply_item.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Map<String, Object?> asMonaWrites(String table, Map<String, Object?> row) =>
    switch (table) {
      'medication_schedules' => MedicationScheduleMapper.fromMap(row).toMap(),
      'supply_items' => switch (SupplyItemMapper.fromMap(row)) {
          final MedicationSupplyItem item when !item.isValid() =>
            throw FormatException('supply_items: ${item.id}'),
          final ConsumableSupplyItem item when item.amount < 0 =>
            throw FormatException('supply_items: ${item.id}'),
          final item => item.toMap(),
        },
      'medication_intakes' => MedicationIntakeMapper.fromMap(row).toMap(),
      'blood_tests' => BloodTestMapper.fromMap(row).toMap(),
      _ => row,
    };
