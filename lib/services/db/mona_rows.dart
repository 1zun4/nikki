import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Map<String, Object?> asMonaWrites(String table, Map<String, Object?> row) =>
    switch (table) {
      'medication_schedules' => MedicationScheduleMapper.fromMap(row).toMap(),
      'supply_items' => SupplyItemMapper.fromMap(row).toMap(),
      'medication_intakes' => MedicationIntakeMapper.fromMap(row).toMap(),
      'blood_tests' => BloodTestMapper.fromMap(row).toMap(),
      'nikki_measurements' => Measurement.checked(row),
      'nikki_site_groups' => SiteGroup.fromMap(row).toMap(),
      'nikki_symptoms' => Symptom.fromMap(row).toMap(),
      'nikki_symptom_checks' => SymptomCheck.fromMap(row).toMap(),
      'nikki_lab_results' => LabResult.checked(row),
      _ => row,
    };
