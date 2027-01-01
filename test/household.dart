import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/supply_item.dart';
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
import 'package:mona/services/repository.dart';
import 'package:sqflite/sqlite_api.dart';

import 'diary.dart';

/// @agent claude-opus-5-6
class _SlowRepository extends Repository<SupplyItem> {
  final Duration _delay;

  _SlowRepository(Repository<SupplyItem> of, Database db, this._delay)
      : super(
          db: db,
          tableName: of.tableName,
          toMap: of.toMap,
          fromMap: of.fromMap,
          person: of.person,
        );

  @override
  Future<List<SupplyItem>> getAll() async {
    if (_delay > Duration.zero) await Future<void>.delayed(_delay);
    return super.getAll();
  }
}

/// @agent claude-opus-5-6
PersonalDiary diaryIn(
  Database db,
  PreferencesService preferences, {
  Duration supplyDelay = Duration.zero,
}) {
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
      supplies: SupplyItemProvider(
        repository: _SlowRepository(db.supplyRepository, db, supplyDelay),
      ),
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
  Duration supplyDelay = Duration.zero,
}) =>
    Household.open(
      yours,
      db: db,
      diaryWith: (preferences) =>
          diary != null && preferences.person == yourself
              ? diary
              : diaryIn(db, preferences, supplyDelay: supplyDelay),
    );
