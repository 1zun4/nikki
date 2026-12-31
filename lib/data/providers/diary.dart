import 'package:flutter/widgets.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
extension Diary on BuildContext {
  Future<void> reloadDiary() async {
    final notes = readOrNull<ReminderNotesState>();
    await Future.wait([
      read<SupplyItemProvider>().fetchItems(),
      read<BloodTestProvider>().fetchBloodTests(),
      read<MedicationScheduleProvider>().fetchSchedules(),
      if (readOrNull<ScheduleStateProvider>() case final states?)
        states.fetchStates(),
      read<MedicationIntakeProvider>().fetchIntakes(),
    ]);
    await notes?.notifyDiaryReloaded();
  }

  T? watchOrNull<T>() {
    try {
      return Provider.of<T>(this);
    } on ProviderNotFoundException {
      return null;
    }
  }

  T? readOrNull<T>() {
    try {
      return Provider.of<T>(this, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }
}
