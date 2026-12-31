import 'package:flutter/widgets.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
extension Diary on BuildContext {
  Future<void> reloadDiary() {
    MeasurementProvider? measurements;
    try {
      measurements = read<MeasurementProvider>();
    } on ProviderNotFoundException {
      measurements = null;
    }
    return Future.wait([
      read<SupplyItemProvider>().fetchItems(),
      read<BloodTestProvider>().fetchBloodTests(),
      read<MedicationScheduleProvider>().fetchSchedules(),
      read<MedicationIntakeProvider>().fetchIntakes(),
      if (measurements != null) measurements.fetchMeasurements(),
    ]);
  }
}
