import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/repository.dart';
import 'package:sqflite/sqflite.dart';

int selectedPerson = yourself;

/// @agent claude-opus-5-6
extension SelectedPreferences on PreferencesService {
  PreferencesService select(int person) {
    selectedPerson = person;
    return of(person)..applyDayStart();
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
extension Diary on Database {
  Future<Map<int, MedicationSchedule>> schedules() async => {
        for (final row in await query('medication_schedules'))
          row['id'] as int: MedicationScheduleMapper.fromMap(row),
      };

  Future<Map<int, MedicationIntake>> intakes() async => {
        for (final row in await query('medication_intakes'))
          row['id'] as int: MedicationIntakeMapper.fromMap(row),
      };

  Future<Map<int, SupplyItem>> supplies() async => {
        for (final row in await query('supply_items'))
          row['id'] as int: SupplyItemMapper.fromMap(row),
      };

  Future<Map<int, BloodTest>> bloodTests() async => {
        for (final row in await query('blood_tests'))
          row['id'] as int: BloodTestMapper.fromMap(row),
      };

  Future<Map<int, Measurement>> measurements() async => {
        for (final row in await query('nikki_measurements'))
          row['id'] as int: Measurement.fromMap(row),
      };

  Future<Map<String, List<Map<String, Object?>>>> dump() async => {
        for (final table in await diaryTables(this))
          table: await query(table, orderBy: 'id'),
      };

  Repository<MedicationSchedule> get scheduleRepository => Repository(
        db: this,
        tableName: 'medication_schedules',
        toMap: (it) => it.toMap(),
        fromMap: MedicationScheduleMapper.fromMap,
        person: selectedPerson,
      );

  Repository<MedicationIntake> get intakeRepository => Repository(
        db: this,
        tableName: 'medication_intakes',
        toMap: (it) => it.toMap(),
        fromMap: MedicationIntakeMapper.fromMap,
        person: selectedPerson,
      );

  Repository<SupplyItem> get supplyRepository => Repository(
        db: this,
        tableName: 'supply_items',
        toMap: (it) => it.toMap(),
        fromMap: SupplyItemMapper.fromMap,
        person: selectedPerson,
      );

  Repository<BloodTest> get bloodTestRepository => Repository(
        db: this,
        tableName: 'blood_tests',
        toMap: (it) => it.toMap(),
        fromMap: BloodTestMapper.fromMap,
        person: selectedPerson,
      );

  Repository<Measurement> get measurementRepository => Repository(
        db: this,
        tableName: 'nikki_measurements',
        toMap: (it) => it.toMap(),
        fromMap: Measurement.fromMap,
        person: selectedPerson,
      );

  Repository<Meal> get mealRepository => Repository(
        db: this,
        tableName: 'nikki_meals',
        toMap: (it) => it.toMap(),
        fromMap: Meal.fromMap,
        person: selectedPerson,
      );

  Future<
      ({
        MedicationScheduleProvider schedules,
        MedicationIntakeProvider intakes,
        SupplyItemProvider supplies,
        BloodTestProvider bloodTests,
        MeasurementProvider measurements,
        MealProvider meals,
      })> providers(PreferencesService preferences) async {
    final lists = (
      schedules: MedicationScheduleProvider(
          preferences: preferences, repository: scheduleRepository),
      intakes: MedicationIntakeProvider(repository: intakeRepository),
      supplies: SupplyItemProvider(repository: supplyRepository),
      bloodTests: BloodTestProvider(repository: bloodTestRepository),
      measurements: MeasurementProvider(repository: measurementRepository),
      meals: MealProvider(repository: mealRepository),
    );
    await lists.schedules.fetchSchedules();
    await lists.intakes.fetchIntakes();
    await lists.supplies.fetchItems();
    await lists.bloodTests.fetchBloodTests();
    await lists.measurements.fetchMeasurements();
    await lists.meals.fetchMeals();
    return lists;
  }
}
