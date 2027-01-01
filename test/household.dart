import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:sqflite/sqlite_api.dart';

import 'diary.dart';

/// @agent claude-opus-5-6
PersonalDiary diaryIn(Database db, PreferencesService preferences) {
  final before = selectedPerson;
  selectedPerson = preferences.person;
  try {
    return PersonalDiary(
      preferences,
      schedules: MedicationScheduleProvider(
        preferences: preferences,
        repository: db.scheduleRepository,
      ),
      states: ScheduleStateProvider(db: db, person: preferences.person),
      intakes: MedicationIntakeProvider(repository: db.intakeRepository),
      supplies: SupplyItemProvider(repository: db.supplyRepository),
      bloodTests: BloodTestProvider(repository: db.bloodTestRepository),
      symptoms: SymptomProvider(db: db, person: preferences.person),
      measurements: MeasurementProvider(repository: db.measurementRepository),
      meals: MealProvider(repository: db.mealRepository),
      photos: PhotoProvider(db: db, person: preferences.person),
    );
  } finally {
    selectedPerson = before;
  }
}

/// @agent claude-opus-5-6
Future<Household> openHousehold(
  Database db,
  PreferencesService yours, {
  PersonalDiary? diary,
}) =>
    Household.open(
      yours,
      db: db,
      diaryWith: (preferences) =>
          diary != null && preferences.person == yourself
              ? diary
              : diaryIn(db, preferences),
    );
